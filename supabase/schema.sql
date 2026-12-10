-- ============================================================================
-- UstadPlace (استاد پلیس) — PostgreSQL + PostGIS Production Schema
-- Ready to run in Supabase SQL Editor.
-- Plug in VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY in .env when ready.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS extensions;
CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

-- 1. User Profiles (Customers, Workers, Admins)
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  phone TEXT NOT NULL UNIQUE,
  role TEXT NOT NULL CHECK (role IN ('customer', 'worker', 'admin')) DEFAULT 'customer',
  preferred_language TEXT NOT NULL CHECK (preferred_language IN ('en', 'ur')) DEFAULT 'en',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. CNIC-Verified Worker Profiles with PostGIS Spatial Coordinates
CREATE TABLE IF NOT EXISTS public.worker_profiles (
  id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  full_name_ur TEXT,
  trade TEXT NOT NULL CHECK (trade IN ('plumber', 'sanitary', 'carpenter', 'electrician', 'ac_tech', 'painter')),
  experience_years INTEGER NOT NULL DEFAULT 1 CHECK (experience_years >= 0),
  cnic_number TEXT NOT NULL UNIQUE,
  cnic_front_url TEXT,
  cnic_back_url TEXT,
  selfie_url TEXT,
  kyc_status TEXT NOT NULL CHECK (kyc_status IN ('pending', 'verified', 'rejected')) DEFAULT 'pending',
  is_online BOOLEAN NOT NULL DEFAULT FALSE,
  rating NUMERIC(2,1) NOT NULL DEFAULT 5.0,
  review_count INTEGER NOT NULL DEFAULT 0,
  completed_jobs INTEGER NOT NULL DEFAULT 0,
  starting_rate_pkr INTEGER NOT NULL DEFAULT 700,
  neighborhood_id TEXT NOT NULL DEFAULT 'gulshan-13d',
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  avatar_url TEXT,
  bio_en TEXT,
  bio_ur TEXT,
  location GEOGRAPHY(Point, 4326),
  pass_expires_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_worker_profiles_location_gist
  ON public.worker_profiles USING GIST (location);

CREATE INDEX IF NOT EXISTS idx_worker_profiles_online_trade
  ON public.worker_profiles (is_online, kyc_status, trade);

-- 3. Customer Job Requests
CREATE TABLE IF NOT EXISTS public.job_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  customer_name TEXT NOT NULL DEFAULT 'Karachi Homeowner',
  customer_phone TEXT,
  trade TEXT NOT NULL CHECK (trade IN ('plumber', 'sanitary', 'carpenter', 'electrician', 'ac_tech', 'painter')),
  title_en TEXT NOT NULL,
  title_ur TEXT,
  description TEXT NOT NULL,
  ai_summary_en TEXT,
  ai_summary_ur TEXT,
  urgency TEXT NOT NULL CHECK (urgency IN ('emergency', 'same_day', 'standard')) DEFAULT 'same_day',
  neighborhood_id TEXT NOT NULL,
  address_note TEXT,
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  location GEOGRAPHY(Point, 4326) NOT NULL,
  offer_price_pkr INTEGER,
  estimated_min_pkr INTEGER,
  estimated_max_pkr INTEGER,
  photo_urls TEXT[] NOT NULL DEFAULT '{}',
  voice_note_url TEXT,
  voice_note_transcript TEXT,
  status TEXT NOT NULL CHECK (status IN ('open', 'assigned', 'arriving', 'completed', 'cancelled')) DEFAULT 'open',
  assigned_worker_id UUID REFERENCES public.worker_profiles(id),
  accepted_bid_id UUID,
  direct_worker_id UUID REFERENCES public.worker_profiles(id),
  worker_progress_pct INTEGER NOT NULL DEFAULT 0 CHECK (worker_progress_pct BETWEEN 0 AND 100),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  completed_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_job_requests_location_gist
  ON public.job_requests USING GIST (location);

CREATE INDEX IF NOT EXISTS idx_job_requests_status_trade
  ON public.job_requests (status, trade, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_job_requests_customer_id
  ON public.job_requests (customer_id);

CREATE INDEX IF NOT EXISTS idx_job_requests_assigned_worker_id
  ON public.job_requests (assigned_worker_id);

-- 4. Real-Time Worker Bids
CREATE TABLE IF NOT EXISTS public.job_bids (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id UUID NOT NULL REFERENCES public.job_requests(id) ON DELETE CASCADE,
  worker_id UUID NOT NULL REFERENCES public.worker_profiles(id) ON DELETE CASCADE,
  amount_pkr INTEGER NOT NULL CHECK (amount_pkr >= 300),
  eta_minutes INTEGER NOT NULL CHECK (eta_minutes > 0 AND eta_minutes <= 240),
  note TEXT,
  status TEXT NOT NULL CHECK (status IN ('pending', 'accepted', 'rejected')) DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (job_id, worker_id)
);

CREATE INDEX IF NOT EXISTS idx_job_bids_job_id ON public.job_bids (job_id, status);
CREATE INDEX IF NOT EXISTS idx_job_bids_worker_id ON public.job_bids (worker_id);

-- 5. Post-Job Customer Reviews
CREATE TABLE IF NOT EXISTS public.reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id UUID NOT NULL UNIQUE REFERENCES public.job_requests(id) ON DELETE CASCADE,
  worker_id UUID NOT NULL REFERENCES public.worker_profiles(id) ON DELETE CASCADE,
  customer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
  tags TEXT[] NOT NULL DEFAULT '{}',
  comment TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_reviews_worker_id ON public.reviews (worker_id);
CREATE INDEX IF NOT EXISTS idx_reviews_customer_id ON public.reviews (customer_id);

-- ============================================================================
-- Auth Sync Trigger: Provision public.profiles safely on auth.users signup
-- Never grants 'admin' from user-editable raw_user_meta_data!
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS private;

CREATE OR REPLACE FUNCTION private.handle_new_auth_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_requested_role TEXT;
  v_safe_role TEXT;
  v_full_name TEXT;
  v_phone TEXT;
BEGIN
  v_requested_role := COALESCE(NEW.raw_user_meta_data ->> 'requested_role', 'customer');
  v_safe_role := CASE
    WHEN v_requested_role = 'worker' THEN 'worker'
    ELSE 'customer'
  END;

  v_full_name := NULLIF(BTRIM(COALESCE(NEW.raw_user_meta_data ->> 'full_name', '')), '');
  IF v_full_name IS NULL THEN
    v_full_name := CASE WHEN v_safe_role = 'worker' THEN 'Karachi Technician' ELSE 'Karachi Homeowner' END;
  END IF;

  v_phone := NULLIF(BTRIM(COALESCE(NEW.phone, NEW.raw_user_meta_data ->> 'phone', '')), '');
  IF v_phone IS NULL THEN
    v_phone := 'user-' || SUBSTRING(NEW.id::TEXT, 1, 8);
  END IF;

  INSERT INTO public.profiles (id, full_name, phone, role)
  VALUES (NEW.id, v_full_name, v_phone, v_safe_role)
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.handle_new_auth_user() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION private.handle_new_auth_user();

-- ============================================================================
-- RPC 1: get_nearby_workers — Spatial radius search via PostGIS GIST index
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_nearby_workers(
  user_lat DOUBLE PRECISION,
  user_lng DOUBLE PRECISION,
  radius_km DOUBLE PRECISION DEFAULT 5.0,
  trade_filter TEXT DEFAULT NULL
)
RETURNS TABLE (
  id UUID,
  full_name TEXT,
  trade TEXT,
  kyc_status TEXT,
  rating NUMERIC,
  completed_jobs INTEGER,
  starting_rate_pkr INTEGER,
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  distance_km DOUBLE PRECISION
)
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT
    wp.id,
    p.full_name,
    wp.trade,
    wp.kyc_status,
    wp.rating,
    wp.completed_jobs,
    wp.starting_rate_pkr,
    ST_Y(wp.location::geometry) AS lat,
    ST_X(wp.location::geometry) AS lng,
    ROUND(
      (ST_Distance(
        wp.location,
        ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography
      ) / 1000.0)::numeric,
      1
    )::double precision AS distance_km
  FROM public.worker_profiles wp
  INNER JOIN public.profiles p ON p.id = wp.id
  WHERE wp.is_online = TRUE
    AND wp.kyc_status = 'verified'
    AND wp.pass_expires_at > NOW()
    AND (trade_filter IS NULL OR wp.trade = trade_filter)
    AND ST_DWithin(
      wp.location,
      ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography,
      radius_km * 1000.0
    )
  ORDER BY distance_km ASC;
$$;

REVOKE ALL ON FUNCTION public.get_nearby_workers(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_nearby_workers(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, TEXT) TO anon, authenticated;

-- ============================================================================
-- RPC 2: accept_worker_bid — Atomic job lock + reject competing bids
-- ============================================================================
CREATE OR REPLACE FUNCTION public.accept_worker_bid(
  p_job_id UUID,
  p_bid_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id UUID := (SELECT auth.uid());
  v_job public.job_requests%ROWTYPE;
  v_bid public.job_bids%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Lock the job row to prevent concurrent double-acceptance
  SELECT * INTO v_job
  FROM public.job_requests
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job request not found';
  END IF;

  IF v_job.status <> 'open' THEN
    RAISE EXCEPTION 'Job is no longer open for bidding';
  END IF;

  IF v_job.customer_id <> v_caller_id THEN
    RAISE EXCEPTION 'Unauthorized: only the job owner can accept bids';
  END IF;

  SELECT * INTO v_bid
  FROM public.job_bids
  WHERE id = p_bid_id AND job_id = p_job_id AND status = 'pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Valid pending bid not found for this job';
  END IF;

  UPDATE public.job_bids
  SET status = CASE WHEN id = p_bid_id THEN 'accepted' ELSE 'rejected' END
  WHERE job_id = p_job_id;

  UPDATE public.job_requests
  SET
    status = 'arriving',
    assigned_worker_id = v_bid.worker_id,
    accepted_bid_id = v_bid.id
  WHERE id = p_job_id;

  RETURN jsonb_build_object(
    'job_id', p_job_id,
    'accepted_bid_id', v_bid.id,
    'assigned_worker_id', v_bid.worker_id,
    'agreed_amount_pkr', v_bid.amount_pkr
  );
END;
$$;

REVOKE ALL ON FUNCTION public.accept_worker_bid(UUID, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.accept_worker_bid(UUID, UUID) TO authenticated;

-- ============================================================================
-- RPC 3: decline_worker_bid — Job owner rejects a pending bid safely
-- ============================================================================
CREATE OR REPLACE FUNCTION public.decline_worker_bid(
  p_bid_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id UUID := (SELECT auth.uid());
  v_bid public.job_bids%ROWTYPE;
  v_customer_id UUID;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT * INTO v_bid
  FROM public.job_bids
  WHERE id = p_bid_id AND status = 'pending'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Pending bid not found';
  END IF;

  SELECT jr.customer_id INTO v_customer_id
  FROM public.job_requests jr
  WHERE jr.id = v_bid.job_id;

  IF v_customer_id <> v_caller_id THEN
    RAISE EXCEPTION 'Unauthorized: only the job owner can decline bids';
  END IF;

  UPDATE public.job_bids
  SET status = 'rejected'
  WHERE id = p_bid_id;

  RETURN jsonb_build_object('bid_id', p_bid_id, 'status', 'rejected');
END;
$$;

REVOKE ALL ON FUNCTION public.decline_worker_bid(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.decline_worker_bid(UUID) TO authenticated;

-- Realtime Publication
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.job_requests;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.job_bids;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.worker_profiles;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.reviews;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- ============================================================================
-- Private Storage Buckets & Least-Privilege Storage RLS
-- ============================================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'kyc-documents',
  'kyc-documents',
  false,
  8388608,
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'job-media',
  'job-media',
  false,
  10485760,
  ARRAY[
    'image/jpeg',
    'image/png',
    'image/webp',
    'audio/webm',
    'audio/mp4',
    'audio/ogg',
    'audio/wav',
    'audio/mpeg'
  ]
)
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS "KYC docs readable by owner or admin" ON storage.objects;
CREATE POLICY "KYC docs readable by owner or admin"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'kyc-documents'
    AND (
      (storage.foldername(name))[1] = (SELECT auth.uid()::text)
      OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
    )
  );

DROP POLICY IF EXISTS "KYC docs uploadable to own folder" ON storage.objects;
CREATE POLICY "KYC docs uploadable to own folder"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'kyc-documents'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
  );

DROP POLICY IF EXISTS "KYC docs updatable in own folder" ON storage.objects;
CREATE POLICY "KYC docs updatable in own folder"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'kyc-documents'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
  )
  WITH CHECK (
    bucket_id = 'kyc-documents'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
  );

DROP POLICY IF EXISTS "Job media readable by authenticated users" ON storage.objects;
CREATE POLICY "Job media readable by authenticated users"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (bucket_id = 'job-media');

DROP POLICY IF EXISTS "Job media uploadable to own folder" ON storage.objects;
CREATE POLICY "Job media uploadable to own folder"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'job-media'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
  );

DROP POLICY IF EXISTS "Job media updatable in own folder" ON storage.objects;
CREATE POLICY "Job media updatable in own folder"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'job-media'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
  )
  WITH CHECK (
    bucket_id = 'job-media'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
  );

-- ============================================================================
-- Data API Least-Privilege Grants & Row Level Security (RLS)
-- ============================================================================
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT ON public.worker_profiles, public.reviews TO anon;
GRANT SELECT, INSERT, UPDATE ON public.profiles, public.worker_profiles, public.job_requests, public.job_bids, public.reviews TO authenticated;

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.worker_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_bids ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;

-- Profiles: own read/write (no self-promotion to admin), plus admin read
DROP POLICY IF EXISTS "Users read own profile or admin" ON public.profiles;
CREATE POLICY "Users read own profile or admin"
  ON public.profiles FOR SELECT
  TO authenticated
  USING (
    (SELECT auth.uid()) = id
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  );

DROP POLICY IF EXISTS "Users insert own non-admin profile" ON public.profiles;
CREATE POLICY "Users insert own non-admin profile"
  ON public.profiles FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT auth.uid()) = id
    AND role IN ('customer', 'worker')
  );

DROP POLICY IF EXISTS "Users update own profile without role escalation" ON public.profiles;
CREATE POLICY "Users update own profile without role escalation"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = id)
  WITH CHECK (
    (SELECT auth.uid()) = id
    AND role = (SELECT p.role FROM public.profiles p WHERE p.id = (SELECT auth.uid()))
  );

-- Worker Profiles: verified workers visible on map; owner/admin manage KYC safely
DROP POLICY IF EXISTS "Public verified workers readable" ON public.worker_profiles;
CREATE POLICY "Public verified workers readable"
  ON public.worker_profiles FOR SELECT
  TO anon, authenticated
  USING (
    kyc_status = 'verified'
    OR (SELECT auth.uid()) = id
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  );

DROP POLICY IF EXISTS "Workers insert own pending KYC profile" ON public.worker_profiles;
CREATE POLICY "Workers insert own pending KYC profile"
  ON public.worker_profiles FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT auth.uid()) = id
    AND kyc_status = 'pending'
  );

DROP POLICY IF EXISTS "Workers update own profile without self-verifying" ON public.worker_profiles;
DROP POLICY IF EXISTS "Admins manage worker KYC status" ON public.worker_profiles;
DROP POLICY IF EXISTS "Workers or admins update worker profiles" ON public.worker_profiles;
CREATE POLICY "Workers or admins update worker profiles"
  ON public.worker_profiles FOR UPDATE
  TO authenticated
  USING (
    (SELECT auth.uid()) = id
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  )
  WITH CHECK (
    ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
    OR (
      (SELECT auth.uid()) = id
      AND kyc_status = (SELECT wp.kyc_status FROM public.worker_profiles wp WHERE wp.id = (SELECT auth.uid()))
    )
  );

-- Job Requests: open jobs visible to authenticated users; own/assigned jobs restricted
DROP POLICY IF EXISTS "Users read open jobs or own jobs" ON public.job_requests;
CREATE POLICY "Users read open jobs or own jobs"
  ON public.job_requests FOR SELECT
  TO authenticated
  USING (
    status = 'open'
    OR customer_id = (SELECT auth.uid())
    OR assigned_worker_id = (SELECT auth.uid())
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  );

DROP POLICY IF EXISTS "Customers insert own jobs" ON public.job_requests;
CREATE POLICY "Customers insert own jobs"
  ON public.job_requests FOR INSERT
  TO authenticated
  WITH CHECK (customer_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Participants update own jobs" ON public.job_requests;
CREATE POLICY "Participants update own jobs"
  ON public.job_requests FOR UPDATE
  TO authenticated
  USING (
    customer_id = (SELECT auth.uid())
    OR assigned_worker_id = (SELECT auth.uid())
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  )
  WITH CHECK (
    customer_id = (SELECT auth.uid())
    OR assigned_worker_id = (SELECT auth.uid())
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  );

-- Job Bids: scoped to bid worker, job owner, or admin
DROP POLICY IF EXISTS "Job participants read bids" ON public.job_bids;
CREATE POLICY "Job participants read bids"
  ON public.job_bids FOR SELECT
  TO authenticated
  USING (
    worker_id = (SELECT auth.uid())
    OR EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = job_id
        AND jr.customer_id = (SELECT auth.uid())
    )
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  );

DROP POLICY IF EXISTS "Verified workers with active pass can bid" ON public.job_bids;
CREATE POLICY "Verified workers with active pass can bid"
  ON public.job_bids FOR INSERT
  TO authenticated
  WITH CHECK (
    worker_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.worker_profiles wp
      WHERE wp.id = (SELECT auth.uid())
        AND wp.kyc_status = 'verified'
        AND wp.pass_expires_at > NOW()
    )
  );

DROP POLICY IF EXISTS "Workers update own pending bids" ON public.job_bids;
CREATE POLICY "Workers update own pending bids"
  ON public.job_bids FOR UPDATE
  TO authenticated
  USING (worker_id = (SELECT auth.uid()) AND status = 'pending')
  WITH CHECK (worker_id = (SELECT auth.uid()) AND status = 'pending');

-- Reviews: publicly readable ratings; only job owner of completed job can insert
DROP POLICY IF EXISTS "Public reviews readable" ON public.reviews;
CREATE POLICY "Public reviews readable"
  ON public.reviews FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Customers review own completed jobs" ON public.reviews;
CREATE POLICY "Customers review own completed jobs"
  ON public.reviews FOR INSERT
  TO authenticated
  WITH CHECK (
    customer_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = job_id
        AND jr.customer_id = (SELECT auth.uid())
        AND jr.status = 'completed'
    )
  );

-- =============================================================================
-- Yango Fleetroom Operations Core Migration (yango_fleetroom_ops_core)
-- =============================================================================

ALTER TABLE public.worker_profiles
  ADD COLUMN IF NOT EXISTS is_suspended BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS suspension_reason TEXT,
  ADD COLUMN IF NOT EXISTS last_rqc_at TIMESTAMPTZ;

ALTER TABLE public.job_requests
  ADD COLUMN IF NOT EXISTS start_pin TEXT,
  ADD COLUMN IF NOT EXISTS pin_verified_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS cancelled_reason TEXT,
  ADD COLUMN IF NOT EXISTS cancelled_by UUID REFERENCES public.profiles(id);

-- 6. Immutable Admin Audit Logs
CREATE TABLE IF NOT EXISTS public.admin_audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  action TEXT NOT NULL,
  target_type TEXT NOT NULL,
  target_id TEXT NOT NULL,
  details JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_admin_audit_logs_created_at
  ON public.admin_audit_logs (created_at DESC);

-- 7. Support Tickets & SOS Incidents
CREATE TABLE IF NOT EXISTS public.support_tickets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id UUID REFERENCES public.job_requests(id) ON DELETE SET NULL,
  reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  reporter_role TEXT NOT NULL CHECK (reporter_role IN ('customer', 'worker', 'admin')),
  category TEXT NOT NULL CHECK (category IN ('sos', 'dispute', 'payment', 'kyc', 'other')) DEFAULT 'dispute',
  priority TEXT NOT NULL CHECK (priority IN ('critical', 'high', 'normal')) DEFAULT 'normal',
  subject TEXT NOT NULL,
  description TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('open', 'investigating', 'resolved')) DEFAULT 'open',
  resolution_note TEXT,
  resolved_by UUID REFERENCES public.profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  resolved_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_support_tickets_status
  ON public.support_tickets (status, priority, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_support_tickets_reporter_id
  ON public.support_tickets (reporter_id);

-- 8. Worker Pass Payment & Grant Ledger
CREATE TABLE IF NOT EXISTS public.pass_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  worker_id UUID NOT NULL REFERENCES public.worker_profiles(id) ON DELETE CASCADE,
  plan_days INTEGER NOT NULL CHECK (plan_days IN (7, 14, 30)),
  amount_pkr INTEGER NOT NULL CHECK (amount_pkr >= 0),
  provider TEXT NOT NULL,
  wallet_phone TEXT,
  reference_code TEXT,
  status TEXT NOT NULL CHECK (status IN ('pending', 'verified', 'rejected')) DEFAULT 'pending',
  note TEXT,
  verified_by UUID REFERENCES public.profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  verified_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_pass_transactions_worker_id
  ON public.pass_transactions (worker_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_pass_transactions_status
  ON public.pass_transactions (status, created_at DESC);

-- 9. Configurable Neighborhood Zones & Surge Multipliers
CREATE TABLE IF NOT EXISTS public.neighborhood_zones (
  id TEXT PRIMARY KEY,
  name_en TEXT NOT NULL,
  name_ur TEXT NOT NULL,
  zone TEXT NOT NULL,
  lat DOUBLE PRECISION NOT NULL,
  lng DOUBLE PRECISION NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  surge_multiplier NUMERIC(3,2) NOT NULL DEFAULT 1.00 CHECK (surge_multiplier >= 1.00 AND surge_multiplier <= 3.00),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO public.neighborhood_zones (id, name_en, name_ur, zone, lat, lng, is_active, surge_multiplier)
VALUES
  ('gulshan-13d', 'Gulshan-e-Iqbal Block 13-D', 'گلشن اقبال بلاک 13-D', 'East', 24.9182, 67.0872, true, 1.00),
  ('johar-7', 'Gulistan-e-Johar Block 7', 'گلستان جوہر بلاک 7', 'East', 24.9225, 67.1294, true, 1.00),
  ('pechs-6', 'PECHS Block 6', 'پی ای سی ایچ ایس بلاک 6', 'Central-East', 24.8647, 67.0658, true, 1.00),
  ('dha-6', 'DHA Phase 6', 'ڈی ایچ اے فیز 6', 'South', 24.8035, 67.0641, true, 1.00),
  ('north-nazimabad-h', 'North Nazimabad Block H', 'نارتھ ناظم آباد بلاک H', 'Central', 24.9371, 67.0424, true, 1.00),
  ('bahadurabad', 'Bahadurabad', 'بہادرآباد', 'East', 24.8825, 67.0694, true, 1.00),
  ('clifton-4', 'Clifton Block 4', 'کلفٹن بلاک 4', 'South', 24.8138, 67.0299, true, 1.00)
ON CONFLICT (id) DO NOTHING;

-- Harden existing RLS policies: lock sensitive worker columns & block self-bidding
ALTER POLICY "Workers update own profile without self-verifying" ON public.worker_profiles
  USING ((SELECT auth.uid()) = id)
  WITH CHECK (
    (SELECT auth.uid()) = id
    AND kyc_status = (SELECT wp.kyc_status FROM public.worker_profiles wp WHERE wp.id = (SELECT auth.uid()))
    AND pass_expires_at = (SELECT wp.pass_expires_at FROM public.worker_profiles wp WHERE wp.id = (SELECT auth.uid()))
    AND rating = (SELECT wp.rating FROM public.worker_profiles wp WHERE wp.id = (SELECT auth.uid()))
    AND review_count = (SELECT wp.review_count FROM public.worker_profiles wp WHERE wp.id = (SELECT auth.uid()))
    AND completed_jobs = (SELECT wp.completed_jobs FROM public.worker_profiles wp WHERE wp.id = (SELECT auth.uid()))
    AND is_suspended = (SELECT wp.is_suspended FROM public.worker_profiles wp WHERE wp.id = (SELECT auth.uid()))
  );

ALTER POLICY "Verified workers with active pass can bid" ON public.job_bids
  WITH CHECK (
    worker_id = (SELECT auth.uid())
    AND NOT EXISTS (
      SELECT 1 FROM public.job_requests jr
      WHERE jr.id = job_id
        AND jr.customer_id = (SELECT auth.uid())
    )
    AND EXISTS (
      SELECT 1 FROM public.worker_profiles wp
      WHERE wp.id = (SELECT auth.uid())
        AND wp.kyc_status = 'verified'
        AND wp.is_suspended = FALSE
        AND wp.pass_expires_at > NOW()
    )
  );

-- Grants & RLS for new tables
GRANT SELECT ON public.neighborhood_zones TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.admin_audit_logs, public.support_tickets, public.pass_transactions, public.neighborhood_zones TO authenticated;

ALTER TABLE public.admin_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pass_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.neighborhood_zones ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins read audit logs" ON public.admin_audit_logs;
CREATE POLICY "Admins read audit logs"
  ON public.admin_audit_logs FOR SELECT
  TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Admins insert audit logs" ON public.admin_audit_logs;
CREATE POLICY "Admins insert audit logs"
  ON public.admin_audit_logs FOR INSERT
  TO authenticated
  WITH CHECK (
    actor_id = (SELECT auth.uid())
    AND ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  );

DROP POLICY IF EXISTS "Reporters or admins read support tickets" ON public.support_tickets;
CREATE POLICY "Reporters or admins read support tickets"
  ON public.support_tickets FOR SELECT
  TO authenticated
  USING (
    reporter_id = (SELECT auth.uid())
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  );

DROP POLICY IF EXISTS "Authenticated users create own support tickets" ON public.support_tickets;
CREATE POLICY "Authenticated users create own support tickets"
  ON public.support_tickets FOR INSERT
  TO authenticated
  WITH CHECK (reporter_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Admins update support tickets" ON public.support_tickets;
CREATE POLICY "Admins update support tickets"
  ON public.support_tickets FOR UPDATE
  TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  WITH CHECK (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Workers or admins read pass transactions" ON public.pass_transactions;
CREATE POLICY "Workers or admins read pass transactions"
  ON public.pass_transactions FOR SELECT
  TO authenticated
  USING (
    worker_id = (SELECT auth.uid())
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  );

DROP POLICY IF EXISTS "Workers submit pending pass transactions" ON public.pass_transactions;
CREATE POLICY "Workers submit pending pass transactions"
  ON public.pass_transactions FOR INSERT
  TO authenticated
  WITH CHECK (
    worker_id = (SELECT auth.uid())
    AND status = 'pending'
  );

DROP POLICY IF EXISTS "Admins update pass transactions" ON public.pass_transactions;
CREATE POLICY "Admins update pass transactions"
  ON public.pass_transactions FOR UPDATE
  TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  WITH CHECK (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Public reads neighborhood zones" ON public.neighborhood_zones;
CREATE POLICY "Public reads neighborhood zones"
  ON public.neighborhood_zones FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Admins manage neighborhood zones" ON public.neighborhood_zones;
CREATE POLICY "Admins manage neighborhood zones"
  ON public.neighborhood_zones FOR ALL
  TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  WITH CHECK (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

-- Update get_nearby_workers to exclude suspended technicians
CREATE OR REPLACE FUNCTION public.get_nearby_workers(
  user_lat DOUBLE PRECISION,
  user_lng DOUBLE PRECISION,
  radius_km DOUBLE PRECISION DEFAULT 5.0,
  trade_filter TEXT DEFAULT NULL
)
RETURNS TABLE (
  id UUID,
  full_name TEXT,
  trade TEXT,
  kyc_status TEXT,
  rating NUMERIC,
  completed_jobs INTEGER,
  starting_rate_pkr INTEGER,
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  distance_km DOUBLE PRECISION
)
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT
    wp.id,
    p.full_name,
    wp.trade,
    wp.kyc_status,
    wp.rating,
    wp.completed_jobs,
    wp.starting_rate_pkr,
    ST_Y(wp.location::geometry) AS lat,
    ST_X(wp.location::geometry) AS lng,
    ROUND(
      (ST_Distance(
        wp.location,
        ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography
      ) / 1000.0)::numeric,
      1
    )::double precision AS distance_km
  FROM public.worker_profiles wp
  INNER JOIN public.profiles p ON p.id = wp.id
  WHERE wp.is_online = TRUE
    AND wp.is_suspended = FALSE
    AND wp.kyc_status = 'verified'
    AND wp.pass_expires_at > NOW()
    AND (trade_filter IS NULL OR wp.trade = trade_filter)
    AND ST_DWithin(
      wp.location,
      ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography,
      radius_km * 1000.0
    )
  ORDER BY distance_km ASC;
$$;

-- Update accept_worker_bid to generate a CSPRNG 4-digit start PIN
CREATE OR REPLACE FUNCTION public.accept_worker_bid(
  p_job_id UUID,
  p_bid_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id UUID := (SELECT auth.uid());
  v_job public.job_requests%ROWTYPE;
  v_bid public.job_bids%ROWTYPE;
  v_pin TEXT;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT * INTO v_job
  FROM public.job_requests
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job request not found';
  END IF;

  IF v_job.status <> 'open' THEN
    RAISE EXCEPTION 'Job is no longer open for bidding';
  END IF;

  IF v_job.customer_id <> v_caller_id THEN
    RAISE EXCEPTION 'Unauthorized: only the job owner can accept bids';
  END IF;

  SELECT * INTO v_bid
  FROM public.job_bids
  WHERE id = p_bid_id AND job_id = p_job_id AND status = 'pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Valid pending bid not found for this job';
  END IF;

  v_pin := LPAD(((1000 + (ABS(('x' || substr(encode(extensions.gen_random_bytes(4), 'hex'), 1, 7))::bit(28)::int) % 9000)))::TEXT, 4, '0');

  UPDATE public.job_bids
  SET status = CASE WHEN id = p_bid_id THEN 'accepted' ELSE 'rejected' END
  WHERE job_id = p_job_id;

  UPDATE public.job_requests
  SET
    status = 'arriving',
    assigned_worker_id = v_bid.worker_id,
    accepted_bid_id = v_bid.id,
    worker_progress_pct = 25,
    start_pin = v_pin
  WHERE id = p_job_id;

  RETURN jsonb_build_object(
    'job_id', p_job_id,
    'accepted_bid_id', v_bid.id,
    'assigned_worker_id', v_bid.worker_id,
    'agreed_amount_pkr', v_bid.amount_pkr,
    'start_pin', v_pin
  );
END;
$$;

-- Assigned worker verifies 4-digit customer Job-Start PIN
CREATE OR REPLACE FUNCTION public.verify_job_start_pin(
  p_job_id UUID,
  p_pin TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id UUID := (SELECT auth.uid());
  v_job public.job_requests%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT * INTO v_job
  FROM public.job_requests
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND OR v_job.assigned_worker_id <> v_caller_id THEN
    RAISE EXCEPTION 'Unauthorized: only the assigned technician can verify start PIN';
  END IF;

  IF v_job.start_pin IS NOT NULL AND TRIM(COALESCE(p_pin, '')) <> v_job.start_pin THEN
    RAISE EXCEPTION 'Invalid 4-digit Job-Start PIN';
  END IF;

  UPDATE public.job_requests
  SET pin_verified_at = NOW(), worker_progress_pct = 100
  WHERE id = p_job_id;

  RETURN jsonb_build_object('job_id', p_job_id, 'verified', true);
END;
$$;

REVOKE ALL ON FUNCTION public.verify_job_start_pin(UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.verify_job_start_pin(UUID, TEXT) TO authenticated;

-- Admin RPCs (all verify app_metadata.role = 'admin' and write admin_audit_logs)
CREATE OR REPLACE FUNCTION public.admin_review_worker_kyc(
  p_worker_id UUID,
  p_status TEXT,
  p_note TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id UUID := (SELECT auth.uid());
  v_role TEXT := (SELECT auth.jwt() -> 'app_metadata' ->> 'role');
BEGIN
  IF v_actor_id IS NULL OR v_role <> 'admin' THEN
    RAISE EXCEPTION 'Forbidden: admin role required';
  END IF;

  IF p_status NOT IN ('verified', 'rejected') THEN
    RAISE EXCEPTION 'Invalid KYC status';
  END IF;

  UPDATE public.worker_profiles
  SET
    kyc_status = p_status,
    pass_expires_at = CASE
      WHEN p_status = 'verified' AND pass_expires_at < NOW() + INTERVAL '14 days'
      THEN NOW() + INTERVAL '14 days'
      ELSE pass_expires_at
    END,
    updated_at = NOW()
  WHERE id = p_worker_id;

  INSERT INTO public.admin_audit_logs (actor_id, action, target_type, target_id, details)
  VALUES (
    v_actor_id,
    'kyc_' || p_status,
    'worker_profile',
    p_worker_id::TEXT,
    jsonb_build_object('note', COALESCE(p_note, ''))
  );

  RETURN jsonb_build_object('worker_id', p_worker_id, 'kyc_status', p_status);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_review_worker_kyc(UUID, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_review_worker_kyc(UUID, TEXT, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_set_worker_suspension(
  p_worker_id UUID,
  p_suspended BOOLEAN,
  p_reason TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id UUID := (SELECT auth.uid());
  v_role TEXT := (SELECT auth.jwt() -> 'app_metadata' ->> 'role');
BEGIN
  IF v_actor_id IS NULL OR v_role <> 'admin' THEN
    RAISE EXCEPTION 'Forbidden: admin role required';
  END IF;

  UPDATE public.worker_profiles
  SET
    is_suspended = p_suspended,
    suspension_reason = CASE WHEN p_suspended THEN NULLIF(BTRIM(COALESCE(p_reason, '')), '') ELSE NULL END,
    is_online = CASE WHEN p_suspended THEN FALSE ELSE is_online END,
    updated_at = NOW()
  WHERE id = p_worker_id;

  INSERT INTO public.admin_audit_logs (actor_id, action, target_type, target_id, details)
  VALUES (
    v_actor_id,
    CASE WHEN p_suspended THEN 'worker_suspended' ELSE 'worker_reinstated' END,
    'worker_profile',
    p_worker_id::TEXT,
    jsonb_build_object('reason', COALESCE(p_reason, ''))
  );

  RETURN jsonb_build_object('worker_id', p_worker_id, 'is_suspended', p_suspended);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_worker_suspension(UUID, BOOLEAN, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_set_worker_suspension(UUID, BOOLEAN, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_grant_worker_pass(
  p_worker_id UUID,
  p_days INTEGER,
  p_provider TEXT DEFAULT 'Admin Grant',
  p_reference TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id UUID := (SELECT auth.uid());
  v_role TEXT := (SELECT auth.jwt() -> 'app_metadata' ->> 'role');
  v_new_expiry TIMESTAMPTZ;
BEGIN
  IF v_actor_id IS NULL OR v_role <> 'admin' THEN
    RAISE EXCEPTION 'Forbidden: admin role required';
  END IF;

  IF p_days NOT IN (7, 14, 30) THEN
    RAISE EXCEPTION 'Invalid pass duration (must be 7, 14, or 30 days)';
  END IF;

  UPDATE public.worker_profiles
  SET
    pass_expires_at = GREATEST(NOW(), pass_expires_at) + (p_days || ' days')::INTERVAL,
    updated_at = NOW()
  WHERE id = p_worker_id
  RETURNING pass_expires_at INTO v_new_expiry;

  INSERT INTO public.pass_transactions (worker_id, plan_days, amount_pkr, provider, reference_code, status, verified_by, verified_at)
  VALUES (
    p_worker_id,
    p_days,
    CASE WHEN p_days = 30 THEN 1499 WHEN p_days = 7 THEN 499 ELSE 0 END,
    COALESCE(NULLIF(BTRIM(p_provider), ''), 'Admin Grant'),
    p_reference,
    'verified',
    v_actor_id,
    NOW()
  );

  INSERT INTO public.admin_audit_logs (actor_id, action, target_type, target_id, details)
  VALUES (
    v_actor_id,
    'pass_granted',
    'worker_profile',
    p_worker_id::TEXT,
    jsonb_build_object('days', p_days, 'provider', p_provider, 'pass_expires_at', v_new_expiry)
  );

  RETURN jsonb_build_object('worker_id', p_worker_id, 'pass_expires_at', v_new_expiry);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_grant_worker_pass(UUID, INTEGER, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_grant_worker_pass(UUID, INTEGER, TEXT, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_verify_pass_transaction(
  p_tx_id UUID,
  p_approve BOOLEAN,
  p_note TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id UUID := (SELECT auth.uid());
  v_role TEXT := (SELECT auth.jwt() -> 'app_metadata' ->> 'role');
  v_tx public.pass_transactions%ROWTYPE;
BEGIN
  IF v_actor_id IS NULL OR v_role <> 'admin' THEN
    RAISE EXCEPTION 'Forbidden: admin role required';
  END IF;

  SELECT * INTO v_tx
  FROM public.pass_transactions
  WHERE id = p_tx_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Transaction not found';
  END IF;

  IF v_tx.status <> 'pending' THEN
    RAISE EXCEPTION 'Transaction already processed (status: %)', v_tx.status;
  END IF;

  UPDATE public.pass_transactions
  SET
    status = CASE WHEN p_approve THEN 'verified' ELSE 'rejected' END,
    note = NULLIF(BTRIM(COALESCE(p_note, '')), ''),
    verified_by = v_actor_id,
    verified_at = NOW()
  WHERE id = p_tx_id;

  IF p_approve THEN
    UPDATE public.worker_profiles
    SET
      pass_expires_at = GREATEST(NOW(), pass_expires_at) + (v_tx.plan_days || ' days')::INTERVAL,
      updated_at = NOW()
    WHERE id = v_tx.worker_id;
  END IF;

  INSERT INTO public.admin_audit_logs (actor_id, action, target_type, target_id, details)
  VALUES (
    v_actor_id,
    CASE WHEN p_approve THEN 'pass_tx_verified' ELSE 'pass_tx_rejected' END,
    'pass_transaction',
    p_tx_id::TEXT,
    jsonb_build_object('worker_id', v_tx.worker_id, 'days', v_tx.plan_days, 'note', COALESCE(p_note, ''))
  );

  RETURN jsonb_build_object('tx_id', p_tx_id, 'status', CASE WHEN p_approve THEN 'verified' ELSE 'rejected' END);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_verify_pass_transaction(UUID, BOOLEAN, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_verify_pass_transaction(UUID, BOOLEAN, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_override_job(
  p_job_id UUID,
  p_action TEXT,
  p_worker_id UUID DEFAULT NULL,
  p_reason TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id UUID := (SELECT auth.uid());
  v_role TEXT := (SELECT auth.jwt() -> 'app_metadata' ->> 'role');
  v_job public.job_requests%ROWTYPE;
BEGIN
  IF v_actor_id IS NULL OR v_role <> 'admin' THEN
    RAISE EXCEPTION 'Forbidden: admin role required';
  END IF;

  SELECT * INTO v_job
  FROM public.job_requests
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found';
  END IF;

  IF p_action = 'cancel' THEN
    UPDATE public.job_requests
    SET
      status = 'cancelled',
      cancelled_reason = NULLIF(BTRIM(COALESCE(p_reason, '')), ''),
      cancelled_by = v_actor_id
    WHERE id = p_job_id;
  ELSIF p_action = 'reassign' THEN
    IF p_worker_id IS NULL THEN
      RAISE EXCEPTION 'Target worker_id required for reassign';
    END IF;
    UPDATE public.job_requests
    SET
      status = 'arriving',
      assigned_worker_id = p_worker_id,
      worker_progress_pct = 25
    WHERE id = p_job_id;
  ELSIF p_action = 'force_complete' THEN
    UPDATE public.job_requests
    SET
      status = 'completed',
      worker_progress_pct = 100,
      completed_at = COALESCE(completed_at, NOW())
    WHERE id = p_job_id;
  ELSE
    RAISE EXCEPTION 'Invalid admin job override action';
  END IF;

  INSERT INTO public.admin_audit_logs (actor_id, action, target_type, target_id, details)
  VALUES (
    v_actor_id,
    'job_' || p_action,
    'job_request',
    p_job_id::TEXT,
    jsonb_build_object('worker_id', p_worker_id, 'reason', COALESCE(p_reason, ''))
  );

  RETURN jsonb_build_object('job_id', p_job_id, 'action', p_action);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_override_job(UUID, TEXT, UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_override_job(UUID, TEXT, UUID, TEXT) TO authenticated;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.support_tickets;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.pass_transactions;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.neighborhood_zones;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.admin_audit_logs;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- =============================================================================
-- Fix RLS self-recursion on profiles & worker_profiles (fix_rls_self_recursion)
-- =============================================================================

CREATE OR REPLACE FUNCTION public.current_profile_role()
RETURNS TEXT
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT role FROM public.profiles WHERE id = (SELECT auth.uid());
$$;

REVOKE ALL ON FUNCTION public.current_profile_role() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.current_profile_role() TO authenticated;

CREATE OR REPLACE FUNCTION public.worker_protected_fields_match(
  p_kyc_status TEXT,
  p_pass_expires_at TIMESTAMPTZ,
  p_rating NUMERIC,
  p_review_count INTEGER,
  p_completed_jobs INTEGER,
  p_is_suspended BOOLEAN
)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.worker_profiles wp
    WHERE wp.id = (SELECT auth.uid())
      AND (
        p_kyc_status IS NOT DISTINCT FROM wp.kyc_status
        OR (p_kyc_status = 'pending' AND wp.kyc_status IN ('pending', 'rejected'))
      )
      AND p_pass_expires_at IS NOT DISTINCT FROM wp.pass_expires_at
      AND p_rating IS NOT DISTINCT FROM wp.rating
      AND p_review_count IS NOT DISTINCT FROM wp.review_count
      AND p_completed_jobs IS NOT DISTINCT FROM wp.completed_jobs
      AND p_is_suspended IS NOT DISTINCT FROM wp.is_suspended
  );
$$;

REVOKE ALL ON FUNCTION public.worker_protected_fields_match(TEXT, TIMESTAMPTZ, NUMERIC, INTEGER, INTEGER, BOOLEAN) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.worker_protected_fields_match(TEXT, TIMESTAMPTZ, NUMERIC, INTEGER, INTEGER, BOOLEAN) TO authenticated;

ALTER POLICY "Users update own profile without role escalation"
  ON public.profiles
  USING ((SELECT auth.uid()) = id)
  WITH CHECK (
    (SELECT auth.uid()) = id
    AND role = public.current_profile_role()
  );

ALTER POLICY "Workers update own profile without self-verifying"
  ON public.worker_profiles
  USING ((SELECT auth.uid()) = id)
  WITH CHECK (
    (SELECT auth.uid()) = id
    AND public.worker_protected_fields_match(
      kyc_status,
      pass_expires_at,
      rating,
      review_count,
      completed_jobs,
      is_suspended
    )
  );

-- Hyperlocal Gulistan-e-Johar Blocks 1-20 Zones (gulistan_e_johar_blocks_zones)
UPDATE public.neighborhood_zones
SET is_active = FALSE, updated_at = NOW()
WHERE name_en NOT ILIKE '%Gulistan-e-Johar%';

INSERT INTO public.neighborhood_zones (id, name_en, name_ur, zone, lat, lng, is_active, surge_multiplier)
VALUES
  ('johar-1', 'Gulistan-e-Johar Block 1', 'گلستانِ جوہر بلاک 1', 'Gulistan-e-Johar', 24.9292, 67.1145, TRUE, 1.00),
  ('johar-2', 'Gulistan-e-Johar Block 2', 'گلستانِ جوہر بلاک 2', 'Gulistan-e-Johar', 24.9265, 67.1178, TRUE, 1.00),
  ('johar-3', 'Gulistan-e-Johar Block 3', 'گلستانِ جوہر بلاک 3', 'Gulistan-e-Johar', 24.9242, 67.1195, TRUE, 1.00),
  ('johar-3a', 'Gulistan-e-Johar Block 3-A', 'گلستانِ جوہر بلاک 3-A', 'Gulistan-e-Johar', 24.9228, 67.1210, TRUE, 1.00),
  ('johar-4', 'Gulistan-e-Johar Block 4', 'گلستانِ جوہر بلاک 4', 'Gulistan-e-Johar', 24.9212, 67.1235, TRUE, 1.00),
  ('johar-5', 'Gulistan-e-Johar Block 5', 'گلستانِ جوہر بلاک 5', 'Gulistan-e-Johar', 24.9204, 67.1268, TRUE, 1.00),
  ('johar-6', 'Gulistan-e-Johar Block 6', 'گلستانِ جوہر بلاک 6', 'Gulistan-e-Johar', 24.9248, 67.1312, TRUE, 1.00),
  ('johar-7', 'Gulistan-e-Johar Block 7', 'گلستانِ جوہر بلاک 7', 'Gulistan-e-Johar', 24.9225, 67.1294, TRUE, 1.00),
  ('johar-8', 'Gulistan-e-Johar Block 8', 'گلستانِ جوہر بلاک 8', 'Gulistan-e-Johar', 24.9208, 67.1342, TRUE, 1.00),
  ('johar-9', 'Gulistan-e-Johar Block 9', 'گلستانِ جوہر بلاک 9', 'Gulistan-e-Johar', 24.9186, 67.1368, TRUE, 1.00),
  ('johar-10', 'Gulistan-e-Johar Block 10', 'گلستانِ جوہر بلاک 10', 'Gulistan-e-Johar', 24.9165, 67.1318, TRUE, 1.00),
  ('johar-11', 'Gulistan-e-Johar Block 11', 'گلستانِ جوہر بلاک 11', 'Gulistan-e-Johar', 24.9145, 67.1365, TRUE, 1.00),
  ('johar-12', 'Gulistan-e-Johar Block 12', 'گلستانِ جوہر بلاک 12', 'Gulistan-e-Johar', 24.9122, 67.1282, TRUE, 1.00),
  ('johar-13', 'Gulistan-e-Johar Block 13', 'گلستانِ جوہر بلاک 13', 'Gulistan-e-Johar', 24.9148, 67.1245, TRUE, 1.00),
  ('johar-14', 'Gulistan-e-Johar Block 14', 'گلستانِ جوہر بلاک 14', 'Gulistan-e-Johar', 24.9162, 67.1202, TRUE, 1.00),
  ('johar-15', 'Gulistan-e-Johar Block 15', 'گلستانِ جوہر بلاک 15', 'Gulistan-e-Johar', 24.9135, 67.1165, TRUE, 1.00),
  ('johar-16', 'Gulistan-e-Johar Block 16', 'گلستانِ جوہر بلاک 16', 'Gulistan-e-Johar', 24.9184, 67.1135, TRUE, 1.00),
  ('johar-16a', 'Gulistan-e-Johar Block 16-A', 'گلستانِ جوہر بلاک 16-A', 'Gulistan-e-Johar', 24.9170, 67.1105, TRUE, 1.00),
  ('johar-17', 'Gulistan-e-Johar Block 17', 'گلستانِ جوہر بلاک 17', 'Gulistan-e-Johar', 24.9108, 67.1132, TRUE, 1.00),
  ('johar-18', 'Gulistan-e-Johar Block 18', 'گلستانِ جوہر بلاک 18', 'Gulistan-e-Johar', 24.9085, 67.1185, TRUE, 1.00),
  ('johar-19', 'Gulistan-e-Johar Block 19', 'گلستانِ جوہر بلاک 19', 'Gulistan-e-Johar', 24.9072, 67.1242, TRUE, 1.00),
  ('johar-20', 'Gulistan-e-Johar Block 20', 'گلستانِ جوہر بلاک 20', 'Gulistan-e-Johar', 24.9095, 67.1315, TRUE, 1.00)
ON CONFLICT (id) DO UPDATE
SET
  name_en = EXCLUDED.name_en,
  name_ur = EXCLUDED.name_ur,
  zone = EXCLUDED.zone,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  is_active = TRUE,
  updated_at = NOW();

ALTER TABLE public.worker_profiles
  ALTER COLUMN neighborhood_id SET DEFAULT 'johar-7';

ALTER TABLE public.job_requests
  ALTER COLUMN neighborhood_id SET DEFAULT 'johar-7';

-- =============================================================================
-- Customer Active Job Assigned Technician Contact RPC (add_assigned_worker_contact_rpc)
-- =============================================================================

CREATE OR REPLACE FUNCTION public.get_assigned_worker_contact(
  p_job_id UUID
)
RETURNS TABLE (
  worker_id UUID,
  full_name TEXT,
  phone TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id UUID := (SELECT auth.uid());
BEGIN
  IF v_caller_id IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    wp.id AS worker_id,
    p.full_name,
    p.phone
  FROM public.job_requests jr
  INNER JOIN public.worker_profiles wp ON wp.id = jr.assigned_worker_id
  INNER JOIN public.profiles p ON p.id = wp.id
  WHERE jr.id = p_job_id
    AND (
      jr.customer_id = v_caller_id
      OR jr.assigned_worker_id = v_caller_id
      OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
    );
END;
$$;

REVOKE ALL ON FUNCTION public.get_assigned_worker_contact(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_assigned_worker_contact(UUID) TO authenticated;

-- Pass Payment Screenshot Proof (add_pass_tx_proof_url)
ALTER TABLE public.pass_transactions
  ADD COLUMN IF NOT EXISTS proof_url TEXT;

-- 30-Day Free Trial + Review Rating & Completed Jobs Sync (trial_30_days_and_review_sync)
ALTER TABLE public.reviews
  ADD COLUMN IF NOT EXISTS customer_name TEXT;

CREATE OR REPLACE FUNCTION public.admin_review_worker_kyc(
  p_worker_id UUID,
  p_status TEXT,
  p_note TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id UUID := (SELECT auth.uid());
  v_role TEXT := (SELECT auth.jwt() -> 'app_metadata' ->> 'role');
BEGIN
  IF v_actor_id IS NULL OR v_role <> 'admin' THEN
    RAISE EXCEPTION 'Forbidden: admin role required';
  END IF;

  IF p_status NOT IN ('verified', 'rejected') THEN
    RAISE EXCEPTION 'Invalid KYC status';
  END IF;

  UPDATE public.worker_profiles
  SET
    kyc_status = p_status,
    pass_expires_at = CASE
      WHEN p_status = 'verified' AND pass_expires_at < NOW() + INTERVAL '30 days'
      THEN NOW() + INTERVAL '30 days'
      ELSE pass_expires_at
    END,
    updated_at = NOW()
  WHERE id = p_worker_id;

  INSERT INTO public.admin_audit_logs (actor_id, action, target_type, target_id, details)
  VALUES (
    v_actor_id,
    'kyc_' || p_status,
    'worker_profile',
    p_worker_id::TEXT,
    jsonb_build_object('note', COALESCE(p_note, ''))
  );

  RETURN jsonb_build_object('worker_id', p_worker_id, 'kyc_status', p_status);
END;
$$;

CREATE OR REPLACE FUNCTION private.sync_worker_rating_on_review()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_worker_id UUID := COALESCE(NEW.worker_id, OLD.worker_id);
BEGIN
  IF v_worker_id IS NULL THEN
    RETURN NULL;
  END IF;

  UPDATE public.worker_profiles wp
  SET
    rating = COALESCE(
      (SELECT ROUND(AVG(r.rating)::numeric, 1) FROM public.reviews r WHERE r.worker_id = v_worker_id),
      5.0
    ),
    review_count = (SELECT COUNT(*)::integer FROM public.reviews r WHERE r.worker_id = v_worker_id),
    updated_at = NOW()
  WHERE wp.id = v_worker_id;

  RETURN NULL;
END;
$$;

REVOKE ALL ON FUNCTION private.sync_worker_rating_on_review() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE TRIGGER trg_sync_worker_rating_on_review
  AFTER INSERT OR UPDATE OR DELETE ON public.reviews
  FOR EACH ROW
  EXECUTE FUNCTION private.sync_worker_rating_on_review();

CREATE OR REPLACE FUNCTION private.sync_worker_completed_jobs()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.assigned_worker_id IS NOT NULL
     AND NEW.status = 'completed'
     AND (TG_OP = 'INSERT' OR OLD.status IS DISTINCT FROM 'completed') THEN
    UPDATE public.worker_profiles wp
    SET
      completed_jobs = (
        SELECT COUNT(*)::integer
        FROM public.job_requests jr
        WHERE jr.assigned_worker_id = NEW.assigned_worker_id
          AND jr.status = 'completed'
      ),
      updated_at = NOW()
    WHERE wp.id = NEW.assigned_worker_id;
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.sync_worker_completed_jobs() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE TRIGGER trg_sync_worker_completed_jobs
  AFTER INSERT OR UPDATE OF status ON public.job_requests
  FOR EACH ROW
  EXECUTE FUNCTION private.sync_worker_completed_jobs();

-- Yango-style Busy Availability Tracking (yango_worker_busy_availability)
ALTER TABLE public.worker_profiles
  ADD COLUMN IF NOT EXISTS is_busy BOOLEAN NOT NULL DEFAULT FALSE;

CREATE OR REPLACE FUNCTION private.sync_worker_busy_status()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_worker_id UUID;
BEGIN
  IF TG_OP IN ('UPDATE', 'DELETE') AND OLD.assigned_worker_id IS NOT NULL THEN
    v_worker_id := OLD.assigned_worker_id;
    UPDATE public.worker_profiles wp
    SET
      is_busy = EXISTS (
        SELECT 1
        FROM public.job_requests jr
        WHERE jr.assigned_worker_id = v_worker_id
          AND jr.status IN ('assigned', 'arriving')
      ),
      updated_at = NOW()
    WHERE wp.id = v_worker_id;
  END IF;

  IF TG_OP IN ('INSERT', 'UPDATE') AND NEW.assigned_worker_id IS NOT NULL THEN
    v_worker_id := NEW.assigned_worker_id;
    UPDATE public.worker_profiles wp
    SET
      is_busy = EXISTS (
        SELECT 1
        FROM public.job_requests jr
        WHERE jr.assigned_worker_id = v_worker_id
          AND jr.status IN ('assigned', 'arriving')
      ),
      updated_at = NOW()
    WHERE wp.id = v_worker_id;
  END IF;

  RETURN NULL;
END;
$$;

REVOKE ALL ON FUNCTION private.sync_worker_busy_status() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE TRIGGER trg_sync_worker_busy_status
  AFTER INSERT OR UPDATE OF status, assigned_worker_id OR DELETE ON public.job_requests
  FOR EACH ROW
  EXECUTE FUNCTION private.sync_worker_busy_status();

CREATE OR REPLACE FUNCTION public.get_nearby_workers(
  user_lat DOUBLE PRECISION,
  user_lng DOUBLE PRECISION,
  radius_km DOUBLE PRECISION DEFAULT 5.0,
  trade_filter TEXT DEFAULT NULL
)
RETURNS TABLE (
  id UUID,
  full_name TEXT,
  trade TEXT,
  kyc_status TEXT,
  rating NUMERIC,
  completed_jobs INTEGER,
  starting_rate_pkr INTEGER,
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  distance_km DOUBLE PRECISION
)
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT
    wp.id,
    p.full_name,
    wp.trade,
    wp.kyc_status,
    wp.rating,
    wp.completed_jobs,
    wp.starting_rate_pkr,
    ST_Y(wp.location::geometry) AS lat,
    ST_X(wp.location::geometry) AS lng,
    ROUND(
      (ST_Distance(
        wp.location,
        ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography
      ) / 1000.0)::numeric,
      1
    )::double precision AS distance_km
  FROM public.worker_profiles wp
  INNER JOIN public.profiles p ON p.id = wp.id
  WHERE wp.is_online = TRUE
    AND wp.is_suspended = FALSE
    AND wp.is_busy = FALSE
    AND wp.kyc_status = 'verified'
    AND wp.pass_expires_at > NOW()
    AND NOT EXISTS (
      SELECT 1
      FROM public.job_requests jr
      WHERE jr.assigned_worker_id = wp.id
        AND jr.status IN ('assigned', 'arriving')
    )
    AND (trade_filter IS NULL OR wp.trade = trade_filter)
    AND ST_DWithin(
      wp.location,
      ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography,
      radius_km * 1000.0
    )
  ORDER BY distance_km ASC;
$$;

CREATE OR REPLACE FUNCTION public.accept_worker_bid(
  p_job_id UUID,
  p_bid_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_id UUID := (SELECT auth.uid());
  v_job public.job_requests%ROWTYPE;
  v_bid public.job_bids%ROWTYPE;
  v_worker_busy BOOLEAN;
  v_pin TEXT;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT * INTO v_job
  FROM public.job_requests
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job request not found';
  END IF;

  IF v_job.status <> 'open' THEN
    RAISE EXCEPTION 'Job is no longer open for bidding';
  END IF;

  IF v_job.customer_id <> v_caller_id THEN
    RAISE EXCEPTION 'Unauthorized: only the job owner can accept bids';
  END IF;

  SELECT * INTO v_bid
  FROM public.job_bids
  WHERE id = p_bid_id AND job_id = p_job_id AND status = 'pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Valid pending bid not found for this job';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.job_requests jr
    WHERE jr.assigned_worker_id = v_bid.worker_id
      AND jr.status IN ('assigned', 'arriving')
  ) INTO v_worker_busy;

  IF v_worker_busy THEN
    RAISE EXCEPTION 'Technician is currently on another active job';
  END IF;

  v_pin := LPAD(((1000 + (ABS(('x' || substr(encode(extensions.gen_random_bytes(4), 'hex'), 1, 7))::bit(28)::int) % 9000)))::TEXT, 4, '0');

  UPDATE public.job_bids
  SET status = CASE WHEN id = p_bid_id THEN 'accepted' ELSE 'rejected' END
  WHERE job_id = p_job_id;

  UPDATE public.job_requests
  SET
    status = 'arriving',
    assigned_worker_id = v_bid.worker_id,
    accepted_bid_id = v_bid.id,
    worker_progress_pct = 25,
    start_pin = COALESCE(start_pin, v_pin)
  WHERE id = p_job_id;

  UPDATE public.worker_profiles
  SET is_busy = TRUE, updated_at = NOW()
  WHERE id = v_bid.worker_id;

  RETURN jsonb_build_object(
    'job_id', p_job_id,
    'accepted_bid_id', v_bid.id,
    'assigned_worker_id', v_bid.worker_id,
    'agreed_amount_pkr', v_bid.amount_pkr,
    'start_pin', COALESCE(v_job.start_pin, v_pin)
  );
END;
$$;

-- Covering Foreign Key Indexes (add_missing_fk_indexes)
CREATE INDEX IF NOT EXISTS idx_admin_audit_logs_actor_id
  ON public.admin_audit_logs (actor_id);

CREATE INDEX IF NOT EXISTS idx_job_requests_cancelled_by
  ON public.job_requests (cancelled_by)
  WHERE cancelled_by IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_job_requests_direct_worker_id
  ON public.job_requests (direct_worker_id)
  WHERE direct_worker_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_pass_transactions_verified_by
  ON public.pass_transactions (verified_by)
  WHERE verified_by IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_support_tickets_job_id
  ON public.support_tickets (job_id)
  WHERE job_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_support_tickets_resolved_by
  ON public.support_tickets (resolved_by)
  WHERE resolved_by IS NOT NULL;

-- Consolidate Duplicate Permissive Policies (run in Supabase SQL Editor if upgrading an existing DB)
DROP POLICY IF EXISTS "Admins manage neighborhood zones" ON public.neighborhood_zones;
DROP POLICY IF EXISTS "Admins insert neighborhood zones" ON public.neighborhood_zones;
CREATE POLICY "Admins insert neighborhood zones"
  ON public.neighborhood_zones FOR INSERT
  TO authenticated
  WITH CHECK (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Admins update neighborhood zones" ON public.neighborhood_zones;
CREATE POLICY "Admins update neighborhood zones"
  ON public.neighborhood_zones FOR UPDATE
  TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  WITH CHECK (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Admins delete neighborhood zones" ON public.neighborhood_zones;
CREATE POLICY "Admins delete neighborhood zones"
  ON public.neighborhood_zones FOR DELETE
  TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Admins manage worker KYC status" ON public.worker_profiles;
DROP POLICY IF EXISTS "Workers update own profile without self-verifying" ON public.worker_profiles;
DROP POLICY IF EXISTS "Workers or admins update worker profiles" ON public.worker_profiles;
CREATE POLICY "Workers or admins update worker profiles"
  ON public.worker_profiles FOR UPDATE
  TO authenticated
  USING (
    (SELECT auth.uid()) = id
    OR ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
  )
  WITH CHECK (
    ((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin'
    OR (
      (SELECT auth.uid()) = id
      AND public.worker_protected_fields_match(
        kyc_status,
        pass_expires_at,
        rating,
        review_count,
        completed_jobs,
        is_suspended
      )
    )
  );

-- FCM Push Token Registry for UstadPlace & UstadPlace Pro (device_push_tokens_fcm)
CREATE TABLE IF NOT EXISTS public.device_push_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  app_flavor TEXT NOT NULL CHECK (app_flavor IN ('customer', 'pro')),
  platform TEXT NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
  fcm_token TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, fcm_token)
);

CREATE INDEX IF NOT EXISTS idx_device_push_tokens_active_lookup
  ON public.device_push_tokens (user_id, app_flavor)
  WHERE is_active = TRUE;

ALTER TABLE public.device_push_tokens ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users select own push tokens" ON public.device_push_tokens;
CREATE POLICY "Users select own push tokens"
  ON public.device_push_tokens FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users insert own push tokens" ON public.device_push_tokens;
CREATE POLICY "Users insert own push tokens"
  ON public.device_push_tokens FOR INSERT
  TO authenticated
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users update own push tokens" ON public.device_push_tokens;
CREATE POLICY "Users update own push tokens"
  ON public.device_push_tokens FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users delete own push tokens" ON public.device_push_tokens;
CREATE POLICY "Users delete own push tokens"
  ON public.device_push_tokens FOR DELETE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);


-- ============================================================================
-- Admin Full Control Suite (Platform Settings, Worker Editing, Zones & Reviews)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.platform_settings (
  id TEXT PRIMARY KEY DEFAULT 'default',
  auto_dispatch_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  dispatch_turn_seconds INTEGER NOT NULL DEFAULT 10 CHECK (dispatch_turn_seconds BETWEEN 5 AND 60),
  require_kyc_for_bidding BOOLEAN NOT NULL DEFAULT TRUE,
  require_pass_for_bidding BOOLEAN NOT NULL DEFAULT FALSE,
  maintenance_mode BOOLEAN NOT NULL DEFAULT FALSE,
  weekly_pass_price_pkr INTEGER NOT NULL DEFAULT 499 CHECK (weekly_pass_price_pkr >= 100),
  monthly_pass_price_pkr INTEGER NOT NULL DEFAULT 1499 CHECK (monthly_pass_price_pkr >= 100),
  trial_pass_days INTEGER NOT NULL DEFAULT 30 CHECK (trial_pass_days BETWEEN 0 AND 90),
  pilot_banner_text TEXT NOT NULL DEFAULT 'Active in Karachi Pilot Blocks · 0% Commission',
  nayapay_number TEXT NOT NULL DEFAULT '03362377416',
  support_whatsapp TEXT NOT NULL DEFAULT '+92 336-2377416',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO public.platform_settings (id) VALUES ('default') ON CONFLICT (id) DO NOTHING;

GRANT SELECT ON public.platform_settings TO anon, authenticated;
GRANT INSERT, UPDATE ON public.platform_settings TO authenticated;

ALTER TABLE public.platform_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Platform settings readable by all" ON public.platform_settings;
CREATE POLICY "Platform settings readable by all"
  ON public.platform_settings FOR SELECT TO anon, authenticated USING (TRUE);

DROP POLICY IF EXISTS "Admins manage platform settings" ON public.platform_settings;
CREATE POLICY "Admins manage platform settings"
  ON public.platform_settings FOR ALL TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin')
  WITH CHECK (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');

DROP POLICY IF EXISTS "Admins delete reviews" ON public.reviews;
CREATE POLICY "Admins delete reviews"
  ON public.reviews FOR DELETE TO authenticated
  USING (((SELECT auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin');
