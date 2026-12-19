-- ============================================================================
-- Migration: 20261219_m2_1_security_and_pilot_core.sql
-- Task: M2.1 — Database, Security & Free-Pilot Unblock
-- Decisions: D-001, D-002, D-003, D-005, D-006, D-007, PRO-03
-- Rules:
--   * Idempotent (safe to re-run).
--   * Apply to STAGING (ogzmrnphabkmrwoecgxt) ONLY first.
--   * Does NOT delete existing tables, admin RPCs, or existing user data.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. ADD MISSING PILOT COLUMNS & STALE-ONLINE CLEANUP (D-002, D-003, D-006, PRO-03)
-- ----------------------------------------------------------------------------
ALTER TABLE public.worker_profiles
  ADD COLUMN IF NOT EXISTS last_heartbeat_at timestamptz,
  ADD COLUMN IF NOT EXISTS operating_blocks text[] NOT NULL DEFAULT '{}'::text[],
  ADD COLUMN IF NOT EXISTS onboarded_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL;

ALTER TABLE public.job_requests
  ADD COLUMN IF NOT EXISTS zero_online_flagged boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS payment_method_expected text NOT NULL DEFAULT 'cash',
  ADD COLUMN IF NOT EXISTS payment_status text NOT NULL DEFAULT 'unpaid',
  ADD COLUMN IF NOT EXISTS voice_note_url text,
  ADD COLUMN IF NOT EXISTS photo_urls text[] DEFAULT '{}'::text[];

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'job_requests_payment_method_expected_check'
      AND conrelid = 'public.job_requests'::regclass
  ) THEN
    ALTER TABLE public.job_requests
      ADD CONSTRAINT job_requests_payment_method_expected_check
      CHECK (payment_method_expected IN ('cash', 'jazzcash', 'easypaisa', 'other'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'job_requests_payment_status_check'
      AND conrelid = 'public.job_requests'::regclass
  ) THEN
    ALTER TABLE public.job_requests
      ADD CONSTRAINT job_requests_payment_status_check
      CHECK (payment_status IN ('unpaid', 'paid', 'partially_paid', 'disputed', 'not_confirmed'));
  END IF;
END $$;

CREATE OR REPLACE FUNCTION public.cleanup_stale_online_technicians()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_count integer;
BEGIN
  UPDATE public.worker_profiles
  SET is_online = false,
      updated_at = NOW()
  WHERE is_online = true
    AND (last_heartbeat_at IS NULL OR last_heartbeat_at < NOW() - INTERVAL '15 minutes');

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

REVOKE ALL ON FUNCTION public.cleanup_stale_online_technicians() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cleanup_stale_online_technicians() TO service_role;

-- ----------------------------------------------------------------------------
-- 2. CREATE NEW PILOT TABLES (D-002, D-003)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.chat_threads (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  customer_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  technician_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT NOW(),
  UNIQUE (job_id, technician_id)
);

CREATE INDEX IF NOT EXISTS idx_chat_threads_job_id ON public.chat_threads(job_id);
CREATE INDEX IF NOT EXISTS idx_chat_threads_customer_id ON public.chat_threads(customer_id);
CREATE INDEX IF NOT EXISTS idx_chat_threads_technician_id ON public.chat_threads(technician_id);

CREATE TABLE IF NOT EXISTS public.chat_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  thread_id uuid NOT NULL REFERENCES public.chat_threads(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  message_type text NOT NULL DEFAULT 'text'
    CHECK (message_type IN ('text', 'voice', 'image', 'system')),
  body text,
  voice_note_url text,
  media_url text,
  duration_sec integer CHECK (duration_sec IS NULL OR duration_sec >= 0),
  created_at timestamptz NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_chat_messages_thread_id ON public.chat_messages(thread_id, created_at);

CREATE TABLE IF NOT EXISTS public.quotations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  technician_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  labor_pkr integer NOT NULL DEFAULT 0 CHECK (labor_pkr >= 0),
  parts_pkr integer NOT NULL DEFAULT 0 CHECK (parts_pkr >= 0),
  additional_pkr integer NOT NULL DEFAULT 0 CHECK (additional_pkr >= 0),
  total_pkr integer GENERATED ALWAYS AS (labor_pkr + parts_pkr + additional_pkr) STORED,
  work_scope text NOT NULL DEFAULT '',
  warranty_terms text,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'accepted', 'rejected', 'closed', 'withdrawn')),
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW(),
  UNIQUE (job_id, technician_id)
);

CREATE INDEX IF NOT EXISTS idx_quotations_job_id ON public.quotations(job_id);
CREATE INDEX IF NOT EXISTS idx_quotations_technician_id ON public.quotations(technician_id);

CREATE TABLE IF NOT EXISTS public.extra_work_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  technician_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  description text NOT NULL,
  additional_pkr integer NOT NULL CHECK (additional_pkr > 0),
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'approved', 'rejected')),
  created_at timestamptz NOT NULL DEFAULT NOW(),
  responded_at timestamptz
);

CREATE INDEX IF NOT EXISTS idx_extra_work_job_id ON public.extra_work_requests(job_id);

-- Table privileges (RLS enforces row-level isolation)
GRANT SELECT, INSERT, UPDATE ON public.chat_threads TO authenticated;
GRANT SELECT, INSERT ON public.chat_messages TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.quotations TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.extra_work_requests TO authenticated;

ALTER TABLE public.chat_threads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quotations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.extra_work_requests ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- 3. RLS HELPER FUNCTIONS & POLICIES FOR NEW TABLES (Strict participant + Admin isolation)
-- ----------------------------------------------------------------------------
-- SECURITY DEFINER boolean helpers avoid RLS blind spots when verifying open-job
-- ownership without exposing job_requests PII columns.
CREATE OR REPLACE FUNCTION public.is_job_owner(p_job_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.job_requests jr
    WHERE jr.id = p_job_id AND jr.customer_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_open_job_for_customer(p_job_id uuid, p_customer_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.job_requests jr
    WHERE jr.id = p_job_id
      AND jr.customer_id = p_customer_id
      AND jr.status = 'open'
  );
$$;

REVOKE ALL ON FUNCTION public.is_job_owner(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_job_owner(uuid, uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.is_open_job_for_customer(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_open_job_for_customer(uuid, uuid) TO authenticated;

-- chat_threads
DROP POLICY IF EXISTS "Chat thread participants or admin read" ON public.chat_threads;
CREATE POLICY "Chat thread participants or admin read"
  ON public.chat_threads FOR SELECT TO authenticated
  USING (
    customer_id = (SELECT auth.uid())
    OR technician_id = (SELECT auth.uid())
    OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  );

DROP POLICY IF EXISTS "Chat thread participants insert" ON public.chat_threads;
CREATE POLICY "Chat thread participants insert"
  ON public.chat_threads FOR INSERT TO authenticated
  WITH CHECK (
    (
      (customer_id = (SELECT auth.uid()) AND public.is_job_owner(chat_threads.job_id, (SELECT auth.uid())))
      OR
      (technician_id = (SELECT auth.uid()) AND EXISTS (
        SELECT 1 FROM public.worker_profiles wp
        WHERE wp.id = (SELECT auth.uid())
          AND wp.kyc_status = 'verified'
          AND wp.is_suspended = false
      ) AND public.is_open_job_for_customer(chat_threads.job_id, chat_threads.customer_id))
      OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
    )
  );

-- chat_messages
DROP POLICY IF EXISTS "Chat messages readable by thread participants or admin" ON public.chat_messages;
CREATE POLICY "Chat messages readable by thread participants or admin"
  ON public.chat_messages FOR SELECT TO authenticated
  USING (
    (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
    OR EXISTS (
      SELECT 1 FROM public.chat_threads ct
      WHERE ct.id = chat_messages.thread_id
        AND (ct.customer_id = (SELECT auth.uid()) OR ct.technician_id = (SELECT auth.uid()))
    )
  );

DROP POLICY IF EXISTS "Chat messages insertable by thread participants or admin" ON public.chat_messages;
CREATE POLICY "Chat messages insertable by thread participants or admin"
  ON public.chat_messages FOR INSERT TO authenticated
  WITH CHECK (
    sender_id = (SELECT auth.uid())
    AND (
      (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
      OR EXISTS (
        SELECT 1 FROM public.chat_threads ct
        WHERE ct.id = chat_messages.thread_id
          AND (ct.customer_id = (SELECT auth.uid()) OR ct.technician_id = (SELECT auth.uid()))
      )
    )
  );

-- quotations
DROP POLICY IF EXISTS "Quotations readable by job customer, quoting pro, or admin" ON public.quotations;
CREATE POLICY "Quotations readable by job customer, quoting pro, or admin"
  ON public.quotations FOR SELECT TO authenticated
  USING (
    technician_id = (SELECT auth.uid())
    OR EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = quotations.job_id AND jr.customer_id = (SELECT auth.uid())
    )
    OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  );

DROP POLICY IF EXISTS "Verified online technicians submit quotations" ON public.quotations;
CREATE POLICY "Verified online technicians submit quotations"
  ON public.quotations FOR INSERT TO authenticated
  WITH CHECK (
    technician_id = (SELECT auth.uid())
    AND NOT EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = quotations.job_id AND jr.customer_id = (SELECT auth.uid())
    )
    AND EXISTS (
      SELECT 1 FROM public.worker_profiles wp
      WHERE wp.id = (SELECT auth.uid())
        AND wp.kyc_status = 'verified'
        AND wp.is_suspended = false
        AND wp.is_online = true
        AND (
          COALESCE((SELECT ps.require_pass_for_bidding FROM public.platform_settings ps LIMIT 1), false) = false
          OR wp.pass_expires_at > NOW()
        )
    )
  );

DROP POLICY IF EXISTS "Technicians update own pending quotations" ON public.quotations;
CREATE POLICY "Technicians update own pending quotations"
  ON public.quotations FOR UPDATE TO authenticated
  USING (
    (technician_id = (SELECT auth.uid()) AND status = 'pending')
    OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  )
  WITH CHECK (
    (technician_id = (SELECT auth.uid()) AND status IN ('pending', 'withdrawn'))
    OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  );

-- extra_work_requests
DROP POLICY IF EXISTS "Extra work readable by job participants or admin" ON public.extra_work_requests;
CREATE POLICY "Extra work readable by job participants or admin"
  ON public.extra_work_requests FOR SELECT TO authenticated
  USING (
    technician_id = (SELECT auth.uid())
    OR EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = extra_work_requests.job_id
        AND (jr.customer_id = (SELECT auth.uid()) OR jr.assigned_worker_id = (SELECT auth.uid()))
    )
    OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  );

DROP POLICY IF EXISTS "Assigned technician submits extra work request" ON public.extra_work_requests;
CREATE POLICY "Assigned technician submits extra work request"
  ON public.extra_work_requests FOR INSERT TO authenticated
  WITH CHECK (
    technician_id = (SELECT auth.uid())
    AND status = 'pending'
    AND EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = extra_work_requests.job_id
        AND jr.assigned_worker_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "Customer approves or rejects extra work request" ON public.extra_work_requests;
CREATE POLICY "Customer approves or rejects extra work request"
  ON public.extra_work_requests FOR UPDATE TO authenticated
  USING (
    (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
    OR EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = extra_work_requests.job_id
        AND jr.customer_id = (SELECT auth.uid())
    )
  )
  WITH CHECK (
    (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
    OR (
      status IN ('approved', 'rejected')
      AND EXISTS (
        SELECT 1 FROM public.job_requests jr
        WHERE jr.id = extra_work_requests.job_id
          AND jr.customer_id = (SELECT auth.uid())
      )
    )
  );

-- ----------------------------------------------------------------------------
-- 4. FIX CRITICAL PRIVACY & VISIBILITY LEAKS (D-007, Doc 10)
-- ----------------------------------------------------------------------------
-- 4a. worker_profiles: block anon & customer direct SELECT (prevents CNIC & offline GPS leaks)
REVOKE SELECT ON public.worker_profiles FROM anon;

DROP POLICY IF EXISTS "Public verified workers readable" ON public.worker_profiles;
DROP POLICY IF EXISTS "Workers read own profile or admin" ON public.worker_profiles;
CREATE POLICY "Workers read own profile or admin"
  ON public.worker_profiles FOR SELECT TO authenticated
  USING (
    (SELECT auth.uid()) = id
    OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  );

-- Safe public RPC returning ONLY non-sensitive fields for verified, non-suspended, ONLINE pros
CREATE OR REPLACE FUNCTION public.get_online_public_workers(
  p_trade text DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  full_name text,
  trade text,
  rating numeric,
  completed_jobs integer,
  lat double precision,
  lng double precision,
  is_online boolean,
  last_heartbeat_at timestamptz
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    wp.id,
    p.full_name,
    wp.trade,
    wp.rating,
    wp.completed_jobs,
    wp.lat,
    wp.lng,
    wp.is_online,
    wp.last_heartbeat_at
  FROM public.worker_profiles wp
  INNER JOIN public.profiles p ON p.id = wp.id
  WHERE wp.kyc_status = 'verified'
    AND wp.is_suspended = false
    AND wp.is_online = true
    AND (p_trade IS NULL OR wp.trade = p_trade)
  ORDER BY wp.rating DESC, wp.completed_jobs DESC;
$$;

REVOKE ALL ON FUNCTION public.get_online_public_workers(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_online_public_workers(text) TO anon, authenticated;

-- 4b. job_requests: block non-assigned users from reading exact address_note / phone / lat-lng on open jobs
DROP POLICY IF EXISTS "Users read open jobs or own jobs" ON public.job_requests;
DROP POLICY IF EXISTS "Participants or admin read full job_requests" ON public.job_requests;
CREATE POLICY "Participants or admin read full job_requests"
  ON public.job_requests FOR SELECT TO authenticated
  USING (
    customer_id = (SELECT auth.uid())
    OR assigned_worker_id = (SELECT auth.uid())
    OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  );

-- Safe RPC for verified, non-suspended technicians to browse open jobs WITHOUT exact address/phone/coords
CREATE OR REPLACE FUNCTION public.get_open_jobs_summary(
  p_trade text DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  trade text,
  title_en text,
  title_ur text,
  description text,
  urgency text,
  neighborhood_id text,
  offer_price_pkr integer,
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
    jr.trade,
    jr.title_en,
    jr.title_ur,
    jr.description,
    jr.urgency,
    jr.neighborhood_id,
    jr.offer_price_pkr,
    jr.voice_note_url,
    jr.photo_urls,
    jr.zero_online_flagged,
    jr.status,
    jr.created_at
  FROM public.job_requests jr
  WHERE jr.status = 'open'
    AND (p_trade IS NULL OR jr.trade = p_trade)
  ORDER BY jr.created_at DESC;
END;
$$;

REVOKE ALL ON FUNCTION public.get_open_jobs_summary(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_open_jobs_summary(text) TO authenticated;

-- 4c. job-media storage RLS: owner, bidding/assigned participant, thread participant, or admin only
DROP POLICY IF EXISTS "Job media readable by authenticated users" ON storage.objects;
DROP POLICY IF EXISTS "Job media readable by owner, participant, or admin" ON storage.objects;
CREATE POLICY "Job media readable by owner, participant, or admin"
  ON storage.objects FOR SELECT TO authenticated
  USING (
    bucket_id = 'job-media'
    AND (
      (storage.foldername(name))[1] = (SELECT auth.uid())::text
      OR (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
      OR EXISTS (
        SELECT 1 FROM public.job_requests jr
        WHERE (
          jr.voice_note_url = ('storage://job-media/' || name)
          OR jr.voice_note_url = name
          OR ('storage://job-media/' || name) = ANY(COALESCE(jr.photo_urls, '{}'::text[]))
          OR name = ANY(COALESCE(jr.photo_urls, '{}'::text[]))
        )
        AND (
          jr.customer_id = (SELECT auth.uid())
          OR jr.assigned_worker_id = (SELECT auth.uid())
          OR EXISTS (
            SELECT 1 FROM public.job_bids jb
            WHERE jb.job_id = jr.id AND jb.worker_id = (SELECT auth.uid())
          )
          OR EXISTS (
            SELECT 1 FROM public.quotations q
            WHERE q.job_id = jr.id AND q.technician_id = (SELECT auth.uid())
          )
        )
      )
      OR EXISTS (
        SELECT 1 FROM public.chat_messages cm
        INNER JOIN public.chat_threads ct ON ct.id = cm.thread_id
        WHERE (
          cm.voice_note_url = ('storage://job-media/' || name)
          OR cm.voice_note_url = name
          OR cm.media_url = ('storage://job-media/' || name)
          OR cm.media_url = name
        )
        AND (ct.customer_id = (SELECT auth.uid()) OR ct.technician_id = (SELECT auth.uid()))
      )
    )
  );

-- ----------------------------------------------------------------------------
-- 5. UNBLOCK FREE PILOT ONBOARDING (D-005)
-- ----------------------------------------------------------------------------
UPDATE public.platform_settings
SET require_pass_for_bidding = false,
    updated_at = NOW();

DROP POLICY IF EXISTS "Verified workers with active pass can bid" ON public.job_bids;
DROP POLICY IF EXISTS "Verified online workers can bid for free pilot" ON public.job_bids;
CREATE POLICY "Verified online workers can bid for free pilot"
  ON public.job_bids FOR INSERT TO authenticated
  WITH CHECK (
    worker_id = (SELECT auth.uid())
    AND NOT EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = job_bids.job_id
        AND jr.customer_id = (SELECT auth.uid())
    )
    AND EXISTS (
      SELECT 1 FROM public.worker_profiles wp
      WHERE wp.id = (SELECT auth.uid())
        AND wp.kyc_status = 'verified'
        AND wp.is_suspended = false
        AND wp.is_online = true
        AND (
          COALESCE((SELECT ps.require_pass_for_bidding FROM public.platform_settings ps LIMIT 1), false) = false
          OR wp.pass_expires_at > NOW()
        )
    )
  );
