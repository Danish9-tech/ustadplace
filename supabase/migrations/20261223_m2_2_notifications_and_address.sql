-- ============================================================================
-- Migration: 20261223_m2_2_notifications_and_address.sql
-- Target: STAGING (ogzmrnphabkmrwoecgxt) first; idempotent and safe to re-run
-- ============================================================================

-- 1. Notifications table for live bell + direct request alerts
CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  technician_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  notification_type text NOT NULL DEFAULT 'ring'
    CHECK (notification_type IN ('ring', 'direct_ring', 'duty_toggle', 'system')),
  title text NOT NULL,
  body text,
  offer_pkr integer,
  is_direct boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT NOW(),
  viewed_at timestamptz,
  UNIQUE (job_id, technician_id, notification_type)
);

ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS body text;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS is_direct boolean NOT NULL DEFAULT false;

DO $$
DECLARE
  v_con text;
BEGIN
  SELECT conname INTO v_con
  FROM pg_constraint
  WHERE conrelid = 'public.notifications'::regclass
    AND contype = 'c'
    AND pg_get_constraintdef(oid) ILIKE '%notification_type%'
  LIMIT 1;
  IF v_con IS NOT NULL THEN
    EXECUTE format('ALTER TABLE public.notifications DROP CONSTRAINT %I', v_con);
  END IF;
  ALTER TABLE public.notifications
    ADD CONSTRAINT notifications_notification_type_check
    CHECK (notification_type IN ('ring', 'direct_ring', 'duty_toggle', 'system'));
END $$;

CREATE INDEX IF NOT EXISTS idx_notifications_job_id ON public.notifications(job_id);
CREATE INDEX IF NOT EXISTS idx_notifications_technician_created
  ON public.notifications(technician_id, created_at DESC);

GRANT SELECT, INSERT, UPDATE ON public.notifications TO authenticated;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Technicians view own notifications" ON public.notifications;
CREATE POLICY "Technicians view own notifications"
  ON public.notifications FOR SELECT TO authenticated
  USING (technician_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Admins view all notifications" ON public.notifications;
CREATE POLICY "Admins view all notifications"
  ON public.notifications FOR SELECT TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Technicians insert own notifications" ON public.notifications;
CREATE POLICY "Technicians insert own notifications"
  ON public.notifications FOR INSERT TO authenticated
  WITH CHECK (technician_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Admins insert notifications" ON public.notifications;
CREATE POLICY "Admins insert notifications"
  ON public.notifications FOR INSERT TO authenticated
  WITH CHECK (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Technicians update own notifications" ON public.notifications;
CREATE POLICY "Technicians update own notifications"
  ON public.notifications FOR UPDATE TO authenticated
  USING (technician_id = (SELECT auth.uid()))
  WITH CHECK (technician_id = (SELECT auth.uid()));

-- 2. Trigger: fan out new open job_requests (broadcast + direct_worker_id) to notifications
CREATE OR REPLACE FUNCTION public.dispatch_job_request_notifications()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_title text := COALESCE(NULLIF(trim(NEW.title_en), ''), 'New Repair Request');
  v_area text := COALESCE(NULLIF(trim(NEW.neighborhood_id), ''), 'Nearby');
BEGIN
  IF NEW.status <> 'open' THEN
    RETURN NEW;
  END IF;

  IF NEW.direct_worker_id IS NOT NULL THEN
    INSERT INTO public.notifications (
      job_id, technician_id, notification_type, title, body, offer_pkr, is_direct
    )
    SELECT
      NEW.id,
      wp.id,
      'direct_ring',
      'Direct Request: ' || v_title,
      COALESCE(NULLIF(trim(NEW.customer_name), ''), 'A customer') || ' requested a quote directly (' || v_area || ').',
      NEW.offer_price_pkr,
      true
    FROM public.worker_profiles wp
    WHERE wp.id = NEW.direct_worker_id
      AND wp.kyc_status = 'verified'
      AND wp.is_suspended = false
      AND wp.id <> NEW.customer_id
    ON CONFLICT (job_id, technician_id, notification_type) DO NOTHING;
  ELSE
    INSERT INTO public.notifications (
      job_id, technician_id, notification_type, title, body, offer_pkr, is_direct
    )
    SELECT
      NEW.id,
      wp.id,
      'ring',
      'New ' || initcap(replace(NEW.trade, '_', ' ')) || ' Job: ' || v_title,
      COALESCE(NULLIF(trim(NEW.customer_name), ''), 'Nearby customer') || ' in ' || v_area || ' needs help.',
      NEW.offer_price_pkr,
      false
    FROM public.worker_profiles wp
    WHERE wp.trade = NEW.trade
      AND wp.kyc_status = 'verified'
      AND wp.is_suspended = false
      AND wp.is_online = true
      AND wp.id <> NEW.customer_id
    ON CONFLICT (job_id, technician_id, notification_type) DO NOTHING;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_job_request_notifications ON public.job_requests;
CREATE TRIGGER trg_dispatch_job_request_notifications
  AFTER INSERT ON public.job_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.dispatch_job_request_notifications();

-- 3. Enable Realtime on live messaging, quotations, extra work, and notifications
DO $$
DECLARE
  v_tbl text;
BEGIN
  FOREACH v_tbl IN ARRAY ARRAY[
    'notifications',
    'chat_messages',
    'chat_threads',
    'quotations',
    'extra_work_requests'
  ]
  LOOP
    IF NOT EXISTS (
      SELECT 1
      FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = v_tbl
    ) THEN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', v_tbl);
    END IF;
  END LOOP;
END $$;

-- 4. Persist customer home_address on profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS home_address text;

-- 5. Safe RPC for verified technicians to fetch open broadcast + direct jobs
DROP FUNCTION IF EXISTS public.get_open_jobs_summary(text);
CREATE OR REPLACE FUNCTION public.get_open_jobs_summary(
  p_trade text DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  customer_id uuid,
  customer_name text,
  trade text,
  title_en text,
  title_ur text,
  description text,
  urgency text,
  neighborhood_id text,
  address_note text,
  offer_price_pkr integer,
  direct_worker_id uuid,
  voice_note_url text,
  photo_urls text[],
  zero_online_flagged boolean,
  status text,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_is_admin boolean := (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');
BEGIN
  IF v_uid IS NULL THEN
    RETURN;
  END IF;

  IF NOT v_is_admin AND NOT EXISTS (
    SELECT 1 FROM public.worker_profiles wp
    WHERE wp.id = v_uid
      AND wp.kyc_status = 'verified'
      AND wp.is_suspended = false
  ) THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    jr.id,
    jr.customer_id,
    COALESCE(NULLIF(trim(jr.customer_name), ''), p.full_name, 'Homeowner') AS customer_name,
    jr.trade,
    jr.title_en,
    jr.title_ur,
    jr.description,
    jr.urgency,
    jr.neighborhood_id,
    COALESCE(NULLIF(trim(jr.address_note), ''), NULLIF(trim(p.home_address), ''), 'Near main road') AS address_note,
    jr.offer_price_pkr,
    jr.direct_worker_id,
    jr.voice_note_url,
    jr.photo_urls,
    jr.zero_online_flagged,
    jr.status,
    jr.created_at
  FROM public.job_requests jr
  LEFT JOIN public.profiles p ON p.id = jr.customer_id
  WHERE jr.status = 'open'
    AND (
      v_is_admin
      OR jr.direct_worker_id = v_uid
      OR (
        jr.direct_worker_id IS NULL
        AND (p_trade IS NULL OR jr.trade = p_trade)
      )
    )
  ORDER BY (jr.direct_worker_id = v_uid) DESC NULLS LAST, jr.created_at DESC;
END;
$$;

REVOKE ALL ON FUNCTION public.get_open_jobs_summary(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_open_jobs_summary(text) TO authenticated;

-- 6. Safe RPC for verified technicians to inspect full customer profile
--    (includes saved home address & job counts; keeps phone hidden until quote accepted)
DROP FUNCTION IF EXISTS public.get_customer_profile_for_worker(uuid, uuid);
CREATE OR REPLACE FUNCTION public.get_customer_profile_for_worker(
  p_customer_id uuid,
  p_job_id uuid DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  full_name text,
  home_address text,
  neighborhood_id text,
  phone_display text,
  phone_unlocked boolean,
  total_jobs bigint,
  completed_jobs bigint,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_is_admin boolean := (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');
  v_phone_unlocked boolean := false;
BEGIN
  IF v_uid IS NULL THEN
    RETURN;
  END IF;

  IF NOT v_is_admin AND NOT EXISTS (
    SELECT 1 FROM public.worker_profiles wp
    WHERE wp.id = v_uid
      AND wp.kyc_status = 'verified'
      AND wp.is_suspended = false
  ) THEN
    RETURN;
  END IF;

  IF NOT v_is_admin AND NOT EXISTS (
    SELECT 1 FROM public.job_requests jr
    WHERE jr.customer_id = p_customer_id
      AND (
        jr.status = 'open'
        OR jr.assigned_worker_id = v_uid
        OR jr.direct_worker_id = v_uid
      )
  ) THEN
    RETURN;
  END IF;

  v_phone_unlocked := v_is_admin OR EXISTS (
    SELECT 1 FROM public.job_requests jr
    WHERE jr.customer_id = p_customer_id
      AND jr.assigned_worker_id = v_uid
      AND jr.status IN ('assigned', 'arriving', 'completed')
      AND (p_job_id IS NULL OR jr.id = p_job_id)
  );

  RETURN QUERY
  SELECT
    p.id,
    p.full_name,
    COALESCE(
      NULLIF(trim(p.home_address), ''),
      (
        SELECT NULLIF(trim(jr.address_note), '')
        FROM public.job_requests jr
        WHERE jr.customer_id = p.id
          AND (p_job_id IS NULL OR jr.id = p_job_id)
        ORDER BY jr.created_at DESC
        LIMIT 1
      ),
      'Not provided yet'
    ) AS home_address,
    COALESCE(
      (
        SELECT jr.neighborhood_id
        FROM public.job_requests jr
        WHERE jr.customer_id = p.id
          AND (p_job_id IS NULL OR jr.id = p_job_id)
        ORDER BY jr.created_at DESC
        LIMIT 1
      ),
      'johar-7'
    ) AS neighborhood_id,
    CASE
      WHEN v_phone_unlocked THEN p.phone
      ELSE 'Hidden until quote accepted'
    END AS phone_display,
    v_phone_unlocked AS phone_unlocked,
    (
      SELECT count(*)
      FROM public.job_requests jr
      WHERE jr.customer_id = p.id
        AND jr.status <> 'cancelled'
    ) AS total_jobs,
    (
      SELECT count(*)
      FROM public.job_requests jr
      WHERE jr.customer_id = p.id
        AND jr.status = 'completed'
    ) AS completed_jobs,
    p.created_at
  FROM public.profiles p
  WHERE p.id = p_customer_id;
END;
$$;

REVOKE ALL ON FUNCTION public.get_customer_profile_for_worker(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_customer_profile_for_worker(uuid, uuid) TO authenticated;