-- ============================================================================
-- Migration: 20261224_m2_3_quote_cancel_delete_history.sql
-- Target: STAGING (ogzmrnphabkmrwoecgxt) first; idempotent and safe to re-run
-- Adds quote/bid cancel & soft-delete audit fields, RLS-safe RPCs for both
-- customers and technicians, and a read-only quote history RPC.
-- ============================================================================

-- 1. Audit & soft-delete columns on quotations and job_bids
ALTER TABLE public.quotations
  ADD COLUMN IF NOT EXISTS cancelled_at timestamptz,
  ADD COLUMN IF NOT EXISTS cancelled_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS cancelled_by_role text,
  ADD COLUMN IF NOT EXISTS cancel_reason text,
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz;

ALTER TABLE public.job_bids
  ADD COLUMN IF NOT EXISTS cancelled_at timestamptz,
  ADD COLUMN IF NOT EXISTS cancelled_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS cancelled_by_role text,
  ADD COLUMN IF NOT EXISTS cancel_reason text,
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'quotations_cancelled_by_role_check'
  ) THEN
    ALTER TABLE public.quotations
      ADD CONSTRAINT quotations_cancelled_by_role_check
      CHECK (cancelled_by_role IS NULL OR cancelled_by_role IN ('customer', 'technician', 'admin'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'job_bids_cancelled_by_role_check'
  ) THEN
    ALTER TABLE public.job_bids
      ADD CONSTRAINT job_bids_cancelled_by_role_check
      CHECK (cancelled_by_role IS NULL OR cancelled_by_role IN ('customer', 'technician', 'admin'));
  END IF;
END $$;

-- 2. Extend status CHECK constraints on quotations and job_bids
ALTER TABLE public.quotations DROP CONSTRAINT IF EXISTS quotations_status_check;
ALTER TABLE public.quotations
  ADD CONSTRAINT quotations_status_check
  CHECK (status IN ('pending', 'accepted', 'rejected', 'closed', 'withdrawn', 'cancelled', 'deleted'));

ALTER TABLE public.job_bids DROP CONSTRAINT IF EXISTS job_bids_status_check;
ALTER TABLE public.job_bids
  ADD CONSTRAINT job_bids_status_check
  CHECK (status IN ('pending', 'accepted', 'rejected', 'withdrawn', 'cancelled', 'deleted'));

CREATE INDEX IF NOT EXISTS idx_quotations_job_status ON public.quotations(job_id, status);
CREATE INDEX IF NOT EXISTS idx_quotations_tech_status ON public.quotations(technician_id, status);
CREATE INDEX IF NOT EXISTS idx_job_bids_job_status ON public.job_bids(job_id, status);
CREATE INDEX IF NOT EXISTS idx_job_bids_worker_status ON public.job_bids(worker_id, status);

-- 3. RLS-safe RPC: cancel, withdraw, or soft-delete a quotation (syncs job_bids)
--    Records are NEVER physically deleted — preserved for read-only Job History.
CREATE OR REPLACE FUNCTION public.cancel_or_delete_quotation(
  p_quotation_id uuid,
  p_action text DEFAULT 'cancel',
  p_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_is_admin boolean := (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');
  v_q public.quotations%ROWTYPE;
  v_customer_id uuid;
  v_role text;
  v_action text := lower(COALESCE(NULLIF(trim(p_action), ''), 'cancel'));
  v_next_status text;
  v_now timestamptz := NOW();
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF v_action NOT IN ('cancel', 'withdraw', 'delete') THEN
    RAISE EXCEPTION 'Invalid action: %', v_action;
  END IF;

  SELECT * INTO v_q
  FROM public.quotations
  WHERE id = p_quotation_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Quotation not found';
  END IF;

  SELECT jr.customer_id INTO v_customer_id
  FROM public.job_requests jr
  WHERE jr.id = v_q.job_id;

  IF v_is_admin THEN
    v_role := 'admin';
  ELSIF v_uid = v_q.technician_id THEN
    v_role := 'technician';
  ELSIF v_uid = v_customer_id THEN
    v_role := 'customer';
  ELSE
    RAISE EXCEPTION 'Not authorized to modify this quotation';
  END IF;

  IF v_q.status = 'accepted' AND NOT v_is_admin THEN
    RAISE EXCEPTION 'Cannot cancel or delete an accepted quotation';
  END IF;

  IF v_action = 'delete' THEN
    v_next_status := 'deleted';
  ELSIF v_role = 'technician' THEN
    v_next_status := 'withdrawn';
  ELSE
    v_next_status := 'cancelled';
  END IF;

  UPDATE public.quotations
  SET
    status = v_next_status,
    cancelled_at = COALESCE(cancelled_at, v_now),
    cancelled_by = COALESCE(cancelled_by, v_uid),
    cancelled_by_role = COALESCE(cancelled_by_role, v_role),
    cancel_reason = COALESCE(NULLIF(trim(p_reason), ''), cancel_reason),
    deleted_at = CASE WHEN v_action = 'delete' THEN v_now ELSE deleted_at END,
    updated_at = v_now
  WHERE id = v_q.id;

  UPDATE public.job_bids
  SET
    status = v_next_status,
    cancelled_at = COALESCE(cancelled_at, v_now),
    cancelled_by = COALESCE(cancelled_by, v_uid),
    cancelled_by_role = COALESCE(cancelled_by_role, v_role),
    cancel_reason = COALESCE(NULLIF(trim(p_reason), ''), cancel_reason),
    deleted_at = CASE WHEN v_action = 'delete' THEN v_now ELSE deleted_at END
  WHERE job_id = v_q.job_id
    AND worker_id = v_q.technician_id
    AND status <> 'accepted';

  RETURN jsonb_build_object(
    'ok', true,
    'quotation_id', v_q.id,
    'job_id', v_q.job_id,
    'status', v_next_status,
    'cancelled_by_role', v_role
  );
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_or_delete_quotation(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_or_delete_quotation(uuid, text, text) TO authenticated;

-- 4. RLS-safe RPC: cancel, withdraw, or soft-delete a legacy job_bid (syncs quotations)
CREATE OR REPLACE FUNCTION public.cancel_or_delete_job_bid(
  p_bid_id uuid,
  p_action text DEFAULT 'cancel',
  p_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_is_admin boolean := (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');
  v_b public.job_bids%ROWTYPE;
  v_customer_id uuid;
  v_role text;
  v_action text := lower(COALESCE(NULLIF(trim(p_action), ''), 'cancel'));
  v_next_status text;
  v_now timestamptz := NOW();
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF v_action NOT IN ('cancel', 'withdraw', 'delete') THEN
    RAISE EXCEPTION 'Invalid action: %', v_action;
  END IF;

  SELECT * INTO v_b
  FROM public.job_bids
  WHERE id = p_bid_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Bid not found';
  END IF;

  SELECT jr.customer_id INTO v_customer_id
  FROM public.job_requests jr
  WHERE jr.id = v_b.job_id;

  IF v_is_admin THEN
    v_role := 'admin';
  ELSIF v_uid = v_b.worker_id THEN
    v_role := 'technician';
  ELSIF v_uid = v_customer_id THEN
    v_role := 'customer';
  ELSE
    RAISE EXCEPTION 'Not authorized to modify this bid';
  END IF;

  IF v_b.status = 'accepted' AND NOT v_is_admin THEN
    RAISE EXCEPTION 'Cannot cancel or delete an accepted bid';
  END IF;

  IF v_action = 'delete' THEN
    v_next_status := 'deleted';
  ELSIF v_role = 'technician' THEN
    v_next_status := 'withdrawn';
  ELSE
    v_next_status := 'cancelled';
  END IF;

  UPDATE public.job_bids
  SET
    status = v_next_status,
    cancelled_at = COALESCE(cancelled_at, v_now),
    cancelled_by = COALESCE(cancelled_by, v_uid),
    cancelled_by_role = COALESCE(cancelled_by_role, v_role),
    cancel_reason = COALESCE(NULLIF(trim(p_reason), ''), cancel_reason),
    deleted_at = CASE WHEN v_action = 'delete' THEN v_now ELSE deleted_at END
  WHERE id = v_b.id;

  UPDATE public.quotations
  SET
    status = v_next_status,
    cancelled_at = COALESCE(cancelled_at, v_now),
    cancelled_by = COALESCE(cancelled_by, v_uid),
    cancelled_by_role = COALESCE(cancelled_by_role, v_role),
    cancel_reason = COALESCE(NULLIF(trim(p_reason), ''), cancel_reason),
    deleted_at = CASE WHEN v_action = 'delete' THEN v_now ELSE deleted_at END,
    updated_at = v_now
  WHERE job_id = v_b.job_id
    AND technician_id = v_b.worker_id
    AND status <> 'accepted';

  RETURN jsonb_build_object(
    'ok', true,
    'bid_id', v_b.id,
    'job_id', v_b.job_id,
    'status', v_next_status,
    'cancelled_by_role', v_role
  );
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_or_delete_job_bid(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_or_delete_job_bid(uuid, text, text) TO authenticated;

-- 5. Read-only Job & Quote History RPC (both customer & technician see their own records)
CREATE OR REPLACE FUNCTION public.get_quote_history()
RETURNS TABLE (
  quotation_id uuid,
  job_id uuid,
  job_title text,
  job_trade text,
  neighborhood_id text,
  technician_id uuid,
  technician_name text,
  customer_id uuid,
  customer_name text,
  total_pkr integer,
  work_scope text,
  status text,
  cancelled_at timestamptz,
  cancelled_by_role text,
  cancel_reason text,
  deleted_at timestamptz,
  created_at timestamptz,
  updated_at timestamptz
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

  RETURN QUERY
  SELECT
    q.id AS quotation_id,
    q.job_id,
    jr.title_en AS job_title,
    jr.trade AS job_trade,
    jr.neighborhood_id,
    q.technician_id,
    COALESCE(tp.full_name, 'Technician') AS technician_name,
    jr.customer_id,
    COALESCE(NULLIF(trim(jr.customer_name), ''), cp.full_name, 'Customer') AS customer_name,
    COALESCE(q.total_pkr, q.labor_pkr + q.parts_pkr + q.additional_pkr) AS total_pkr,
    q.work_scope,
    q.status,
    q.cancelled_at,
    q.cancelled_by_role,
    q.cancel_reason,
    q.deleted_at,
    q.created_at,
    q.updated_at
  FROM public.quotations q
  JOIN public.job_requests jr ON jr.id = q.job_id
  LEFT JOIN public.profiles tp ON tp.id = q.technician_id
  LEFT JOIN public.profiles cp ON cp.id = jr.customer_id
  WHERE v_is_admin
     OR q.technician_id = v_uid
     OR jr.customer_id = v_uid
  ORDER BY COALESCE(q.deleted_at, q.cancelled_at, q.updated_at, q.created_at) DESC;
END;
$$;

REVOKE ALL ON FUNCTION public.get_quote_history() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_quote_history() TO authenticated;
