-- UstadPlace PRD v1.1 Core Workflow Migration (Additive & Idempotent)
-- Workflow: Discover -> Connect -> Visit -> Inspect -> Negotiate -> Agree -> Repair -> Final Bill -> Receipt -> Customer Confirms
-- Enforces:
--   1. No advance price required to request or accept a job.
--   2. Technician cannot start work (work_in_progress) until customer explicitly accepts a price_agreements row.
--   3. Receipt is generated atomically when the technician submits the final bill.
--   4. Customer confirmation and cash payment confirmation remain separate records.

BEGIN;

-- 1) Expand job_requests status check to support both legacy & PRD v1.1 statuses safely
ALTER TABLE public.job_requests
  DROP CONSTRAINT IF EXISTS job_requests_status_check;

ALTER TABLE public.job_requests
  ADD CONSTRAINT job_requests_status_check CHECK (
    status = ANY (ARRAY[
      -- Legacy statuses kept for backward compatibility
      'open'::text,
      'assigned'::text,
      'arriving'::text,
      -- PRD v1.1 statuses
      'requested'::text,
      'broadcasting'::text,
      'technician_selected'::text,
      'on_the_way'::text,
      'arrived'::text,
      'inspecting'::text,
      'awaiting_price_agreement'::text,
      'work_in_progress'::text,
      'awaiting_customer_confirmation'::text,
      'completed'::text,
      'cancelled'::text,
      'disputed'::text
    ])
  );

-- Optional tracking metadata on job_requests
ALTER TABLE public.job_requests
  ADD COLUMN IF NOT EXISTS price_agreement_status text NOT NULL DEFAULT 'none'
    CHECK (price_agreement_status = ANY (ARRAY['none'::text, 'pending'::text, 'accepted'::text, 'rejected'::text, 'revised'::text])),
  ADD COLUMN IF NOT EXISTS receipt_status text NOT NULL DEFAULT 'none'
    CHECK (receipt_status = ANY (ARRAY['none'::text, 'generated'::text, 'disputed'::text, 'finalized'::text]));

-- Sequence for human-readable unique receipt numbers
CREATE SEQUENCE IF NOT EXISTS public.receipt_number_seq START 1 INCREMENT 1;

-- 2) technician_responses (no price required)
CREATE TABLE IF NOT EXISTS public.technician_responses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  technician_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  response text NOT NULL CHECK (response = ANY (ARRAY['accepted'::text, 'declined'::text])),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (job_id, technician_id)
);

CREATE INDEX IF NOT EXISTS idx_technician_responses_job ON public.technician_responses(job_id);
CREATE INDEX IF NOT EXISTS idx_technician_responses_tech ON public.technician_responses(technician_id);

-- 3) price_agreements (at most ONE current 'accepted' row per job)
CREATE TABLE IF NOT EXISTS public.price_agreements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  technician_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  revision_number integer NOT NULL DEFAULT 1 CHECK (revision_number >= 1),
  labor_pkr integer NOT NULL DEFAULT 0 CHECK (labor_pkr >= 0),
  materials_pkr integer NOT NULL DEFAULT 0 CHECK (materials_pkr >= 0),
  other_pkr integer NOT NULL DEFAULT 0 CHECK (other_pkr >= 0),
  total_pkr integer NOT NULL CHECK (total_pkr >= 0),
  scope text NOT NULL CHECK (length(trim(scope)) > 0),
  explanation text,
  status text NOT NULL DEFAULT 'pending' CHECK (status = ANY (ARRAY['pending'::text, 'accepted'::text, 'rejected'::text, 'revised'::text])),
  responded_by uuid REFERENCES public.profiles(id),
  responded_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_price_agreements_one_accepted
  ON public.price_agreements(job_id)
  WHERE status = 'accepted';

CREATE INDEX IF NOT EXISTS idx_price_agreements_job ON public.price_agreements(job_id, created_at DESC);

-- 4) price_agreement_history (audit trail for every revision & response)
CREATE TABLE IF NOT EXISTS public.price_agreement_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agreement_id uuid NOT NULL REFERENCES public.price_agreements(id) ON DELETE CASCADE,
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  previous_amount integer,
  revised_amount integer NOT NULL,
  previous_scope text,
  revised_scope text NOT NULL,
  changed_by uuid REFERENCES public.profiles(id),
  changed_by_role text NOT NULL CHECK (changed_by_role = ANY (ARRAY['customer'::text, 'technician'::text, 'admin'::text])),
  reason text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_price_agreement_history_job ON public.price_agreement_history(job_id, created_at DESC);

-- 5) job_work_items & job_charges (itemized final bill)
CREATE TABLE IF NOT EXISTS public.job_work_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  description text NOT NULL CHECK (length(trim(description)) > 0),
  quantity integer NOT NULL DEFAULT 1 CHECK (quantity >= 1),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.job_charges (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  work_item_id uuid REFERENCES public.job_work_items(id) ON DELETE SET NULL,
  charge_type text NOT NULL CHECK (charge_type = ANY (ARRAY['labor'::text, 'material'::text, 'other'::text])),
  label text NOT NULL CHECK (length(trim(label)) > 0),
  amount_pkr integer NOT NULL CHECK (amount_pkr >= 0),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_job_work_items_job ON public.job_work_items(job_id);
CREATE INDEX IF NOT EXISTS idx_job_charges_job ON public.job_charges(job_id);

-- 6) receipts (immutable financial record generated on final bill submission)
CREATE TABLE IF NOT EXISTS public.receipts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL UNIQUE REFERENCES public.job_requests(id) ON DELETE RESTRICT,
  receipt_number text NOT NULL UNIQUE,
  customer_id uuid NOT NULL REFERENCES public.profiles(id),
  technician_id uuid NOT NULL REFERENCES public.profiles(id),
  category text NOT NULL,
  original_problem text NOT NULL,
  work_performed text NOT NULL,
  labor_total_pkr integer NOT NULL DEFAULT 0 CHECK (labor_total_pkr >= 0),
  materials_total_pkr integer NOT NULL DEFAULT 0 CHECK (materials_total_pkr >= 0),
  other_total_pkr integer NOT NULL DEFAULT 0 CHECK (other_total_pkr >= 0),
  total_pkr integer NOT NULL CHECK (total_pkr >= 0),
  payment_method text NOT NULL DEFAULT 'cash' CHECK (payment_method = 'cash'),
  receipt_status text NOT NULL DEFAULT 'generated' CHECK (receipt_status = ANY (ARRAY['generated'::text, 'disputed'::text, 'finalized'::text])),
  issued_at timestamptz NOT NULL DEFAULT now(),
  confirmed_at timestamptz,
  confirmed_by uuid REFERENCES public.profiles(id)
);

CREATE INDEX IF NOT EXISTS idx_receipts_customer ON public.receipts(customer_id, issued_at DESC);
CREATE INDEX IF NOT EXISTS idx_receipts_technician ON public.receipts(technician_id, issued_at DESC);

-- Enforce immutability of financial columns on receipts
CREATE OR REPLACE FUNCTION public.prevent_receipt_tampering()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Receipts are immutable and cannot be deleted.';
  END IF;
  IF (
    NEW.receipt_number IS DISTINCT FROM OLD.receipt_number OR
    NEW.job_id IS DISTINCT FROM OLD.job_id OR
    NEW.customer_id IS DISTINCT FROM OLD.customer_id OR
    NEW.technician_id IS DISTINCT FROM OLD.technician_id OR
    NEW.labor_total_pkr IS DISTINCT FROM OLD.labor_total_pkr OR
    NEW.materials_total_pkr IS DISTINCT FROM OLD.materials_total_pkr OR
    NEW.other_total_pkr IS DISTINCT FROM OLD.other_total_pkr OR
    NEW.total_pkr IS DISTINCT FROM OLD.total_pkr OR
    NEW.payment_method IS DISTINCT FROM OLD.payment_method OR
    NEW.issued_at IS DISTINCT FROM OLD.issued_at
  ) THEN
    RAISE EXCEPTION 'Financial fields of a submitted receipt cannot be modified.';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_receipt_tampering ON public.receipts;
CREATE TRIGGER trg_prevent_receipt_tampering
  BEFORE UPDATE OR DELETE ON public.receipts
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_receipt_tampering();

-- 7) payments (fixed cash only, independent 4-state status)
CREATE TABLE IF NOT EXISTS public.payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL UNIQUE REFERENCES public.job_requests(id) ON DELETE RESTRICT,
  receipt_id uuid REFERENCES public.receipts(id) ON DELETE RESTRICT,
  method text NOT NULL DEFAULT 'cash' CHECK (method = 'cash'),
  amount_pkr integer NOT NULL CHECK (amount_pkr >= 0),
  payment_status text NOT NULL DEFAULT 'awaiting_payment'
    CHECK (payment_status = ANY (ARRAY['awaiting_payment'::text, 'reported_paid'::text, 'customer_confirmed'::text, 'disputed'::text])),
  reported_by_tech_at timestamptz,
  confirmed_by_customer_at timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- 8) job_status_history
CREATE TABLE IF NOT EXISTS public.job_status_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  previous_status text,
  new_status text NOT NULL,
  changed_by uuid REFERENCES public.profiles(id),
  changed_by_role text NOT NULL CHECK (changed_by_role = ANY (ARRAY['customer'::text, 'technician'::text, 'admin'::text, 'system'::text])),
  note text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_job_status_history_job ON public.job_status_history(job_id, created_at DESC);

-- 9) complaints
CREATE TABLE IF NOT EXISTS public.complaints (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  receipt_id uuid REFERENCES public.receipts(id) ON DELETE SET NULL,
  submitted_by uuid NOT NULL REFERENCES public.profiles(id),
  category text NOT NULL DEFAULT 'work_quality',
  description text NOT NULL CHECK (length(trim(description)) > 0),
  status text NOT NULL DEFAULT 'open' CHECK (status = ANY (ARRAY['open'::text, 'reviewing'::text, 'resolved'::text])),
  admin_resolution text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_complaints_job ON public.complaints(job_id);

-- 10) RLS (Enable on all new tables; writes go through SECURITY DEFINER RPCs)
ALTER TABLE public.technician_responses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.price_agreements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.price_agreement_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_work_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_charges ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_status_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.complaints ENABLE ROW LEVEL SECURITY;

-- Helper read policies (participant or admin)
DO $$
BEGIN
  DROP POLICY IF EXISTS tr_select_participants ON public.technician_responses;
  CREATE POLICY tr_select_participants ON public.technician_responses FOR SELECT TO authenticated
    USING (
      technician_id = auth.uid()
      OR EXISTS (SELECT 1 FROM public.job_requests j WHERE j.id = job_id AND j.customer_id = auth.uid())
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );

  DROP POLICY IF EXISTS pa_select_participants ON public.price_agreements;
  CREATE POLICY pa_select_participants ON public.price_agreements FOR SELECT TO authenticated
    USING (
      technician_id = auth.uid()
      OR EXISTS (SELECT 1 FROM public.job_requests j WHERE j.id = job_id AND j.customer_id = auth.uid())
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );

  DROP POLICY IF EXISTS pah_select_participants ON public.price_agreement_history;
  CREATE POLICY pah_select_participants ON public.price_agreement_history FOR SELECT TO authenticated
    USING (
      EXISTS (SELECT 1 FROM public.job_requests j WHERE j.id = job_id AND (j.customer_id = auth.uid() OR j.assigned_worker_id = auth.uid()))
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );

  DROP POLICY IF EXISTS jwi_select_participants ON public.job_work_items;
  CREATE POLICY jwi_select_participants ON public.job_work_items FOR SELECT TO authenticated
    USING (
      EXISTS (SELECT 1 FROM public.job_requests j WHERE j.id = job_id AND (j.customer_id = auth.uid() OR j.assigned_worker_id = auth.uid()))
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );

  DROP POLICY IF EXISTS jc_select_participants ON public.job_charges;
  CREATE POLICY jc_select_participants ON public.job_charges FOR SELECT TO authenticated
    USING (
      EXISTS (SELECT 1 FROM public.job_requests j WHERE j.id = job_id AND (j.customer_id = auth.uid() OR j.assigned_worker_id = auth.uid()))
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );

  DROP POLICY IF EXISTS r_select_participants ON public.receipts;
  CREATE POLICY r_select_participants ON public.receipts FOR SELECT TO authenticated
    USING (
      customer_id = auth.uid()
      OR technician_id = auth.uid()
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );

  DROP POLICY IF EXISTS pay_select_participants ON public.payments;
  CREATE POLICY pay_select_participants ON public.payments FOR SELECT TO authenticated
    USING (
      EXISTS (SELECT 1 FROM public.job_requests j WHERE j.id = job_id AND (j.customer_id = auth.uid() OR j.assigned_worker_id = auth.uid()))
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );

  DROP POLICY IF EXISTS jsh_select_participants ON public.job_status_history;
  CREATE POLICY jsh_select_participants ON public.job_status_history FOR SELECT TO authenticated
    USING (
      EXISTS (SELECT 1 FROM public.job_requests j WHERE j.id = job_id AND (j.customer_id = auth.uid() OR j.assigned_worker_id = auth.uid()))
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );

  DROP POLICY IF EXISTS comp_select_participants ON public.complaints;
  CREATE POLICY comp_select_participants ON public.complaints FOR SELECT TO authenticated
    USING (
      submitted_by = auth.uid()
      OR EXISTS (SELECT 1 FROM public.job_requests j WHERE j.id = job_id AND (j.customer_id = auth.uid() OR j.assigned_worker_id = auth.uid()))
      OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
    );
END $$;

-- 11) Transactional SECURITY DEFINER RPCs
CREATE OR REPLACE FUNCTION public.respond_to_request(
  p_job_id uuid,
  p_response text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_job public.job_requests%ROWTYPE;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF p_response NOT IN ('accepted', 'declined') THEN
    RAISE EXCEPTION 'Response must be accepted or declined.';
  END IF;

  SELECT * INTO v_job FROM public.job_requests WHERE id = p_job_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Service request not found.';
  END IF;
  IF v_job.status NOT IN ('open', 'requested', 'broadcasting') THEN
    RAISE EXCEPTION 'This request is no longer accepting technician responses.';
  END IF;

  INSERT INTO public.technician_responses (job_id, technician_id, response, updated_at)
  VALUES (p_job_id, v_uid, p_response, now())
  ON CONFLICT (job_id, technician_id)
  DO UPDATE SET response = EXCLUDED.response, updated_at = now();

  RETURN jsonb_build_object('job_id', p_job_id, 'technician_id', v_uid, 'response', p_response);
END;
$$;

CREATE OR REPLACE FUNCTION public.select_technician_for_job(
  p_job_id uuid,
  p_technician_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_job public.job_requests%ROWTYPE;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;

  SELECT * INTO v_job FROM public.job_requests WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Service request not found.';
  END IF;
  IF v_job.customer_id <> v_uid THEN
    RAISE EXCEPTION 'Only the customer can select a technician.';
  END IF;
  IF v_job.status NOT IN ('open', 'requested', 'broadcasting') THEN
    RAISE EXCEPTION 'Technician already selected or request closed.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.technician_responses
    WHERE job_id = p_job_id AND technician_id = p_technician_id AND response = 'accepted'
  ) THEN
    RAISE EXCEPTION 'Selected technician has not accepted this request.';
  END IF;

  UPDATE public.job_requests
  SET assigned_worker_id = p_technician_id,
      status = 'technician_selected',
      worker_progress_pct = 10
  WHERE id = p_job_id;

  INSERT INTO public.job_status_history (job_id, previous_status, new_status, changed_by, changed_by_role, note)
  VALUES (p_job_id, v_job.status, 'technician_selected', v_uid, 'customer', 'Customer selected technician.');

  RETURN jsonb_build_object('job_id', p_job_id, 'technician_id', p_technician_id, 'status', 'technician_selected');
END;
$$;

CREATE OR REPLACE FUNCTION public.advance_job_visit_status(
  p_job_id uuid,
  p_next_status text,
  p_note text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_job public.job_requests%ROWTYPE;
  v_has_accepted boolean;
  v_pct integer := 0;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF p_next_status NOT IN ('on_the_way', 'arrived', 'inspecting', 'work_in_progress') THEN
    RAISE EXCEPTION 'Unsupported visit transition status: %', p_next_status;
  END IF;

  SELECT * INTO v_job FROM public.job_requests WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found.';
  END IF;
  IF v_job.assigned_worker_id <> v_uid THEN
    RAISE EXCEPTION 'Only the selected technician can update visit progress.';
  END IF;

  IF p_next_status = 'on_the_way' THEN
    IF v_job.status NOT IN ('technician_selected', 'assigned') THEN
      RAISE EXCEPTION 'Job must be in technician_selected before moving to on_the_way.';
    END IF;
    v_pct := 25;
  ELSIF p_next_status = 'arrived' THEN
    IF v_job.status NOT IN ('technician_selected', 'assigned', 'on_the_way', 'arriving') THEN
      RAISE EXCEPTION 'Cannot mark arrived from status %.', v_job.status;
    END IF;
    v_pct := 40;
  ELSIF p_next_status = 'inspecting' THEN
    IF v_job.status NOT IN ('arrived', 'awaiting_price_agreement') THEN
      RAISE EXCEPTION 'Cannot mark inspecting from status %.', v_job.status;
    END IF;
    v_pct := 50;
  ELSIF p_next_status = 'work_in_progress' THEN
    SELECT EXISTS (
      SELECT 1 FROM public.price_agreements
      WHERE job_id = p_job_id AND status = 'accepted'
    ) INTO v_has_accepted;

    IF NOT v_has_accepted THEN
      RAISE EXCEPTION 'Customer must explicitly accept the agreed price before work can start.';
    END IF;
    v_pct := 70;
  END IF;

  UPDATE public.job_requests
  SET status = p_next_status,
      worker_progress_pct = v_pct
  WHERE id = p_job_id;

  INSERT INTO public.job_status_history (job_id, previous_status, new_status, changed_by, changed_by_role, note)
  VALUES (p_job_id, v_job.status, p_next_status, v_uid, 'technician', p_note);

  RETURN jsonb_build_object('job_id', p_job_id, 'status', p_next_status, 'worker_progress_pct', v_pct);
END;
$$;

CREATE OR REPLACE FUNCTION public.send_price_agreement(
  p_job_id uuid,
  p_labor_pkr integer,
  p_materials_pkr integer,
  p_other_pkr integer,
  p_scope text,
  p_explanation text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_job public.job_requests%ROWTYPE;
  v_prev public.price_agreements%ROWTYPE;
  v_new_id uuid;
  v_rev integer;
  v_total integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF p_labor_pkr < 0 OR p_materials_pkr < 0 OR p_other_pkr < 0 THEN
    RAISE EXCEPTION 'Charge amounts cannot be negative.';
  END IF;
  IF length(trim(coalesce(p_scope, ''))) = 0 THEN
    RAISE EXCEPTION 'Work scope description is required.';
  END IF;

  v_total := p_labor_pkr + p_materials_pkr + p_other_pkr;
  IF v_total <= 0 THEN
    RAISE EXCEPTION 'Agreed total must be greater than zero.';
  END IF;

  SELECT * INTO v_job FROM public.job_requests WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found.';
  END IF;
  IF v_job.assigned_worker_id <> v_uid THEN
    RAISE EXCEPTION 'Only the selected technician can send an agreed-price message.';
  END IF;
  IF v_job.status NOT IN ('arrived', 'inspecting', 'awaiting_price_agreement', 'work_in_progress') THEN
    RAISE EXCEPTION 'You must arrive and inspect before sending a price agreement.';
  END IF;

  SELECT * INTO v_prev
  FROM public.price_agreements
  WHERE job_id = p_job_id
  ORDER BY revision_number DESC, created_at DESC
  LIMIT 1;

  v_rev := COALESCE(v_prev.revision_number, 0) + 1;

  INSERT INTO public.price_agreements (
    job_id, technician_id, revision_number, labor_pkr, materials_pkr, other_pkr,
    total_pkr, scope, explanation, status
  )
  VALUES (
    p_job_id, v_uid, v_rev, p_labor_pkr, p_materials_pkr, p_other_pkr,
    v_total, trim(p_scope), nullif(trim(coalesce(p_explanation, '')), ''), 'pending'
  )
  RETURNING id INTO v_new_id;

  INSERT INTO public.price_agreement_history (
    agreement_id, job_id, previous_amount, revised_amount, previous_scope, revised_scope,
    changed_by, changed_by_role, reason
  )
  VALUES (
    v_new_id, p_job_id, v_prev.total_pkr, v_total, v_prev.scope, trim(p_scope),
    v_uid, 'technician', COALESCE(nullif(trim(coalesce(p_explanation, '')), ''), 'Technician sent agreed price for approval.')
  );

  UPDATE public.job_requests
  SET status = 'awaiting_price_agreement',
      price_agreement_status = 'pending'
  WHERE id = p_job_id;

  INSERT INTO public.job_status_history (job_id, previous_status, new_status, changed_by, changed_by_role, note)
  VALUES (p_job_id, v_job.status, 'awaiting_price_agreement', v_uid, 'technician', 'Agreed price PKR ' || v_total || ' sent for customer approval.');

  RETURN jsonb_build_object('agreement_id', v_new_id, 'job_id', p_job_id, 'total_pkr', v_total, 'revision_number', v_rev, 'status', 'pending');
END;
$$;

CREATE OR REPLACE FUNCTION public.respond_to_price_agreement(
  p_agreement_id uuid,
  p_decision text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_ag public.price_agreements%ROWTYPE;
  v_job public.job_requests%ROWTYPE;
  v_next_job_status text;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF p_decision NOT IN ('accepted', 'rejected') THEN
    RAISE EXCEPTION 'Decision must be accepted or rejected.';
  END IF;

  SELECT * INTO v_ag FROM public.price_agreements WHERE id = p_agreement_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Price agreement not found.';
  END IF;
  SELECT * INTO v_job FROM public.job_requests WHERE id = v_ag.job_id FOR UPDATE;
  IF v_job.customer_id <> v_uid THEN
    RAISE EXCEPTION 'Only the customer can respond to a price agreement.';
  END IF;
  IF v_ag.status <> 'pending' THEN
    RAISE EXCEPTION 'This price agreement has already been responded to.';
  END IF;

  IF p_decision = 'accepted' THEN
    -- Preserve any previously accepted agreement as 'revised'
    UPDATE public.price_agreements
    SET status = 'revised'
    WHERE job_id = v_ag.job_id AND status = 'accepted' AND id <> p_agreement_id;

    UPDATE public.price_agreements
    SET status = 'accepted', responded_by = v_uid, responded_at = now()
    WHERE id = p_agreement_id;

    v_next_job_status := 'work_in_progress';
  ELSE
    UPDATE public.price_agreements
    SET status = 'rejected', responded_by = v_uid, responded_at = now()
    WHERE id = p_agreement_id;

    v_next_job_status := 'inspecting';
  END IF;

  INSERT INTO public.price_agreement_history (
    agreement_id, job_id, previous_amount, revised_amount, previous_scope, revised_scope,
    changed_by, changed_by_role, reason
  )
  VALUES (
    p_agreement_id, v_ag.job_id, v_ag.total_pkr, v_ag.total_pkr, v_ag.scope, v_ag.scope,
    v_uid, 'customer',
    CASE WHEN p_decision = 'accepted' THEN 'Customer explicitly agreed to price and allowed work to start.' ELSE 'Customer requested further discussion.' END
  );

  UPDATE public.job_requests
  SET status = v_next_job_status,
      price_agreement_status = p_decision,
      worker_progress_pct = CASE WHEN p_decision = 'accepted' THEN 70 ELSE 50 END
  WHERE id = v_ag.job_id;

  INSERT INTO public.job_status_history (job_id, previous_status, new_status, changed_by, changed_by_role, note)
  VALUES (v_ag.job_id, v_job.status, v_next_job_status, v_uid, 'customer', 'Customer ' || p_decision || ' agreed price PKR ' || v_ag.total_pkr || '.');

  RETURN jsonb_build_object('agreement_id', p_agreement_id, 'job_id', v_ag.job_id, 'decision', p_decision, 'job_status', v_next_job_status);
END;
$$;

CREATE OR REPLACE FUNCTION public.submit_final_bill_and_generate_receipt(
  p_job_id uuid,
  p_work_items jsonb,
  p_charges jsonb,
  p_work_performed text,
  p_cash_reported_paid boolean DEFAULT false
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_job public.job_requests%ROWTYPE;
  v_accepted public.price_agreements%ROWTYPE;
  v_item jsonb;
  v_charge jsonb;
  v_labor integer := 0;
  v_materials integer := 0;
  v_other integer := 0;
  v_total integer := 0;
  v_charge_type text;
  v_amount integer;
  v_receipt_id uuid;
  v_receipt_no text;
  v_pay_status text;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;

  SELECT * INTO v_job FROM public.job_requests WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found.';
  END IF;
  IF v_job.assigned_worker_id <> v_uid THEN
    RAISE EXCEPTION 'Only the selected technician can submit the final bill.';
  END IF;
  IF v_job.status <> 'work_in_progress' THEN
    RAISE EXCEPTION 'Final bill can only be submitted after work has started (work_in_progress).';
  END IF;

  SELECT * INTO v_accepted
  FROM public.price_agreements
  WHERE job_id = p_job_id AND status = 'accepted'
  LIMIT 1;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'No accepted price agreement exists for this job.';
  END IF;

  IF EXISTS (SELECT 1 FROM public.receipts WHERE job_id = p_job_id) THEN
    RAISE EXCEPTION 'A receipt has already been generated for this job.';
  END IF;

  -- Sum & validate itemized charges first
  FOR v_charge IN SELECT * FROM jsonb_array_elements(COALESCE(p_charges, '[]'::jsonb))
  LOOP
    v_charge_type := lower(COALESCE(v_charge->>'charge_type', 'other'));
    v_amount := COALESCE((v_charge->>'amount_pkr')::integer, 0);
    IF v_charge_type NOT IN ('labor', 'material', 'other') THEN
      RAISE EXCEPTION 'Invalid charge_type: %', v_charge_type;
    END IF;
    IF v_amount < 0 THEN
      RAISE EXCEPTION 'Charge amount cannot be negative.';
    END IF;
    IF v_charge_type = 'labor' THEN
      v_labor := v_labor + v_amount;
    ELSIF v_charge_type = 'material' THEN
      v_materials := v_materials + v_amount;
    ELSE
      v_other := v_other + v_amount;
    END IF;
  END LOOP;

  v_total := v_labor + v_materials + v_other;
  IF v_total <= 0 THEN
    RAISE EXCEPTION 'Final bill total must be greater than zero.';
  END IF;
  IF v_total > v_accepted.total_pkr THEN
    RAISE EXCEPTION 'Final bill (PKR %) exceeds the accepted agreement (PKR %). Send a revised price agreement for customer approval first.', v_total, v_accepted.total_pkr;
  END IF;

  -- Insert work items
  FOR v_item IN SELECT * FROM jsonb_array_elements(COALESCE(p_work_items, '[]'::jsonb))
  LOOP
    IF length(trim(COALESCE(v_item->>'description', ''))) > 0 THEN
      INSERT INTO public.job_work_items (job_id, description, quantity)
      VALUES (p_job_id, trim(v_item->>'description'), GREATEST(1, COALESCE((v_item->>'quantity')::integer, 1)));
    END IF;
  END LOOP;

  -- Insert itemized charges
  FOR v_charge IN SELECT * FROM jsonb_array_elements(COALESCE(p_charges, '[]'::jsonb))
  LOOP
    INSERT INTO public.job_charges (job_id, charge_type, label, amount_pkr)
    VALUES (
      p_job_id,
      lower(COALESCE(v_charge->>'charge_type', 'other')),
      COALESCE(nullif(trim(v_charge->>'label'), ''), 'Service charge'),
      COALESCE((v_charge->>'amount_pkr')::integer, 0)
    );
  END LOOP;

  -- Generate unique receipt number atomically
  v_receipt_no := 'UP-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('public.receipt_number_seq')::text, 6, '0');

  INSERT INTO public.receipts (
    job_id, receipt_number, customer_id, technician_id, category, original_problem,
    work_performed, labor_total_pkr, materials_total_pkr, other_total_pkr, total_pkr,
    payment_method, receipt_status, issued_at
  )
  VALUES (
    p_job_id, v_receipt_no, v_job.customer_id, v_uid, v_job.trade,
    v_job.description,
    COALESCE(nullif(trim(p_work_performed), ''), v_accepted.scope),
    v_labor, v_materials, v_other, v_total,
    'cash', 'generated', now()
  )
  RETURNING id INTO v_receipt_id;

  v_pay_status := CASE WHEN p_cash_reported_paid THEN 'reported_paid' ELSE 'awaiting_payment' END;

  INSERT INTO public.payments (
    job_id, receipt_id, method, amount_pkr, payment_status, reported_by_tech_at
  )
  VALUES (
    p_job_id, v_receipt_id, 'cash', v_total, v_pay_status,
    CASE WHEN p_cash_reported_paid THEN now() ELSE NULL END
  );

  UPDATE public.job_requests
  SET status = 'awaiting_customer_confirmation',
      receipt_status = 'generated',
      worker_progress_pct = 90
  WHERE id = p_job_id;

  INSERT INTO public.job_status_history (job_id, previous_status, new_status, changed_by, changed_by_role, note)
  VALUES (p_job_id, v_job.status, 'awaiting_customer_confirmation', v_uid, 'technician', 'Final bill submitted. Receipt ' || v_receipt_no || ' generated.');

  RETURN jsonb_build_object(
    'receipt_id', v_receipt_id,
    'receipt_number', v_receipt_no,
    'total_pkr', v_total,
    'receipt_status', 'generated',
    'payment_status', v_pay_status,
    'job_status', 'awaiting_customer_confirmation'
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.confirm_job_completion(
  p_job_id uuid,
  p_confirm_cash_paid boolean DEFAULT false
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_job public.job_requests%ROWTYPE;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;

  SELECT * INTO v_job FROM public.job_requests WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found.';
  END IF;
  IF v_job.customer_id <> v_uid THEN
    RAISE EXCEPTION 'Only the customer can confirm job completion.';
  END IF;
  IF v_job.status <> 'awaiting_customer_confirmation' THEN
    RAISE EXCEPTION 'Job must be awaiting_customer_confirmation before closing.';
  END IF;

  UPDATE public.receipts
  SET receipt_status = 'finalized',
      confirmed_at = now(),
      confirmed_by = v_uid
  WHERE job_id = p_job_id;

  IF p_confirm_cash_paid THEN
    UPDATE public.payments
    SET payment_status = 'customer_confirmed',
        confirmed_by_customer_at = now(),
        updated_at = now()
    WHERE job_id = p_job_id;
  END IF;

  UPDATE public.job_requests
  SET status = 'completed',
      receipt_status = 'finalized',
      worker_progress_pct = 100,
      completed_at = now(),
      payment_status = CASE WHEN p_confirm_cash_paid THEN 'paid' ELSE v_job.payment_status END
  WHERE id = p_job_id;

  INSERT INTO public.job_status_history (job_id, previous_status, new_status, changed_by, changed_by_role, note)
  VALUES (p_job_id, v_job.status, 'completed', v_uid, 'customer', 'Customer confirmed completion.');

  RETURN jsonb_build_object(
    'job_id', p_job_id,
    'status', 'completed',
    'receipt_status', 'finalized',
    'cash_confirmed', p_confirm_cash_paid
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.report_job_problem(
  p_job_id uuid,
  p_description text,
  p_payment_dispute boolean DEFAULT false
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_job public.job_requests%ROWTYPE;
  v_receipt_id uuid;
  v_complaint_id uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF length(trim(coalesce(p_description, ''))) = 0 THEN
    RAISE EXCEPTION 'Please describe the problem.';
  END IF;

  SELECT * INTO v_job FROM public.job_requests WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found.';
  END IF;
  IF v_job.customer_id <> v_uid THEN
    RAISE EXCEPTION 'Only the customer can report a problem.';
  END IF;

  SELECT id INTO v_receipt_id FROM public.receipts WHERE job_id = p_job_id;

  INSERT INTO public.complaints (job_id, receipt_id, submitted_by, category, description)
  VALUES (
    p_job_id,
    v_receipt_id,
    v_uid,
    CASE WHEN p_payment_dispute THEN 'payment' ELSE 'work_quality' END,
    trim(p_description)
  )
  RETURNING id INTO v_complaint_id;

  IF v_receipt_id IS NOT NULL THEN
    UPDATE public.receipts SET receipt_status = 'disputed' WHERE id = v_receipt_id;
  END IF;

  IF p_payment_dispute THEN
    UPDATE public.payments SET payment_status = 'disputed', updated_at = now() WHERE job_id = p_job_id;
  END IF;

  UPDATE public.job_requests
  SET status = 'disputed',
      receipt_status = CASE WHEN v_receipt_id IS NOT NULL THEN 'disputed' ELSE v_job.receipt_status END,
      payment_status = CASE WHEN p_payment_dispute THEN 'disputed' ELSE v_job.payment_status END
  WHERE id = p_job_id;

  INSERT INTO public.job_status_history (job_id, previous_status, new_status, changed_by, changed_by_role, note)
  VALUES (p_job_id, v_job.status, 'disputed', v_uid, 'customer', 'Customer reported a problem.');

  RETURN jsonb_build_object('complaint_id', v_complaint_id, 'job_id', p_job_id, 'status', 'disputed');
END;
$$;

GRANT EXECUTE ON FUNCTION public.respond_to_request(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.select_technician_for_job(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.advance_job_visit_status(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.send_price_agreement(uuid, integer, integer, integer, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.respond_to_price_agreement(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_final_bill_and_generate_receipt(uuid, jsonb, jsonb, text, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.confirm_job_completion(uuid, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.report_job_problem(uuid, text, boolean) TO authenticated;

COMMIT;
