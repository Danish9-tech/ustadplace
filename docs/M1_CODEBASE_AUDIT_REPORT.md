# Milestone M1 — Read-Only Codebase Audit Report

> **Audit Scope & Docs Reference:** Read-only audit against `docs/ai_coding_agent_rules.md`, `docs/project_decisions_log.md`, `docs/02_product/document_05_product_requirements_document_prd.md`, `docs/02_product/document_06_product_scope_mvp_definition.md`, `docs/03_technical/document_09_database_api_specification.md`, `docs/03_technical/document_10_security_privacy_requirements.md`, and live production Supabase metadata (`ioyturmuiesolchebaly`). Zero source code, SQL, or config files were modified.

---

## 1. Repository Map

| Package / Folder | Framework & Role | Entry Point(s) | CI & Deployment Target |
| :--- | :--- | :--- | :--- |
| **`customer-app/`** | Flutter (`pk.ustadplace.app`, `supabase_flutter ^2.8.0`, `flutter_map ^7.0.2`) — Homeowner app | `customer-app/lib/main.dart`, `customer-app/lib/screens/radar_home_screen.dart`, `customer-app/lib/screens/customer_auth_screen.dart` | GitHub Pages (`/ustadplace/customer/`) via `.github/workflows/pages.yml`; Release Android APK (`UstadPlace-Customer-Android-APK`) via `.github/workflows/ci.yml` |
| **`ustad-pro/`** | Flutter (`pk.ustadplace.pro`, `supabase_flutter ^2.8.0`, `flutter_background_service ^5.0.10`) — Technician app | `ustad-pro/lib/main.dart`, `ustad-pro/lib/screens/pro_splash_and_auth.dart`, `ustad-pro/lib/screens/pro_shell_screen.dart` | GitHub Pages (`/ustadplace/pro/`) via `.github/workflows/pages.yml`; Release Android APK (`UstadPlace-Pro-Android-APK`) via `.github/workflows/ci.yml` |
| **`admin-app/`** | Flutter (`pk.ustadplace.admin`, `supabase_flutter ^2.8.0`, `flutter_map ^7.0.2`) — Admin Command app | `admin-app/lib/main.dart`, `admin-app/lib/screens/admin_auth_screen.dart`, `admin-app/lib/screens/admin_shell_screen.dart` | GitHub Pages (`/ustadplace/admin/`) via `.github/workflows/pages.yml`; Release Android APK (`UstadPlace-Admin-Android-APK`) via `.github/workflows/ci.yml` |
| **`admin-web/`** | Next.js 15 App Router + TypeScript + Tailwind v4 + Radix UI + Recharts + TanStack Table | `admin-web/app/(dashboard)/layout.tsx`, `admin-web/app/(dashboard)/dashboard/page.tsx`, `admin-web/app/(dashboard)/technicians/page.tsx` | Local dev (`npm run dev` on port `3002`); no separate CI workflow currently deploys `admin-web` |
| **`landing-web/`** | Next.js 15 + Tailwind v4 + Motion + QRCode — `ustadplace.com` marketing site | `landing-web/src/app/layout.tsx`, `landing-web/src/app/page.tsx` | Lint & build checked in `.github/workflows/ci.yml` (`landing-nextjs` job) |
| **Root (`server.ts` & `src/`)** | Express 4 + `@google/genai` API server + Legacy React 19 / Vite 8 / Capacitor 8 PWA | `server.ts`, `src/App.tsx` | Lint, Vite build & `bun test` in `.github/workflows/ci.yml` (`backend-and-tests` job); `dist/` served by `server.ts` |
| **`supabase/`** | PostgreSQL + PostGIS schema, migrations, staging parity scripts | `supabase/schema.sql`, `supabase/admin_v2.sql`, `supabase/staging_bootstrap.sql`, `supabase/compare_schema.sql` | Applied to Production (`ioyturmuiesolchebaly`) & Staging (`ogzmrnphabkmrwoecgxt`) |
| **`scripts/`** | Build & GitHub Pages assembly helpers | `scripts/pages_hub.html`, `scripts/configure_flutter_android.py` | Used by `.github/workflows/pages.yml` and `.github/workflows/ci.yml` |

---

## 2. Locked Decision Alignment Check (`D-001` through `D-007`)

| Decision | Required Behavior (`project_decisions_log.md` / `PRD` / `Scope`) | Current Codebase State | Verdict |
| :--- | :--- | :--- | :--- |
| **`D-001`** *(Multi-technician response vs. 10s sequential dispatch)* | **Option B:** Multiple nearby Online technicians receive requests simultaneously and respond independently; 10s sequential rings are explicitly **Removed / Replaced** (`document_06` §4.1). | `job_requests` streams to `watchOpenJobs` for all pros in `ustad-pro` (`ustad-pro/lib/screens/pro_radar_tab.dart`, `ustad-pro/lib/screens/pro_jobs_tab.dart`) AND `job_bids` + `accept_worker_bid` support multiple competing bids (`customer-app/lib/screens/live_bidding_screen.dart`). **However**, `server.ts` (`POST /api/dispatch/trigger`, lines 356–462) only sends FCM push to **`queuedWorkerIds[0]`** with `10s turn to bid`, and `ustad-pro` / `platform_settings` still run a **10s Dispatch Ring** UI & `dispatch_turn_seconds = 10`. | **Partial / Conflicted** |
| **`D-002`** *(Voice chat + structured quotation)* | Private per-`(booking, technician)` voice/text chat threads (`chat_threads`, `chat_messages`) + structured quotation (`labor_pkr`, `parts_pkr`, `additional_pkr`, auto `total_pkr`, `work_scope`, optional `warranty_terms`). | **Missing entirely.** Neither `chat_threads`, `chat_messages`, nor `quotations` tables exist in Supabase (`supabase_prod`). Only single-figure `job_bids` (`amount_pkr`, `eta_minutes`, `note`) exists (`ustad-pro/lib/screens/pro_shell_screen.dart`). Meanwhile, postponed **AI Price Estimation** (`analyzeJobWithGemini`) is still active in `customer-app/lib/screens/post_job_screen.dart` & `server.ts` (lines 211–354). | **Missing** |
| **`D-003`** *(Direct payment tracking, no platform custody)* | Direct payment (`cash`, `jazzcash`, `easypaisa`, `other`) with explicit customer/technician payment status tracking (`unpaid`, `paid`, `partially_paid`, `disputed`, `not_confirmed`), where customer dispute overrides pro claim. | Direct cash collection works without platform custody, **but** no `payment_method_expected` or `payment_status` tracking columns exist on `job_requests`. `customer-app/lib/screens/active_job_screen.dart` states *"Pay direct cash after repair"* and `ustad-pro/lib/screens/pro_active_job_screen.dart` only marks `status = 'completed'`. Extra-work approval (`CUS-11`, `PRO-08`) is also missing. | **Partial** |
| **`D-005`** *(Free pilot onboarding — no blocking passes/paywalls)* | Pilot registration & bidding must be **free** (`require_pass_for_bidding` / pass paywalls hidden/disabled; `document_06` §4.4). | **Actively blocking technicians.** Live `platform_settings` on `supabase_prod` has `require_pass_for_bidding = true`, AND RLS policy `"Verified workers with active pass can bid"` on `job_bids` **hard-enforces `wp.pass_expires_at > now()`** at the Postgres level. `protect_worker_insert_defaults` sets `pass_expires_at = NOW()` on insert, and `ustad-pro/lib/screens/pro_money_and_wallet.dart` still presents the paid Pass Top-Up UI (`Rs. 499 / Rs. 1,499` in UI vs `250 / 800` in DB). | **Broken / Non-Compliant** |
| **`D-006`** *(All categories enabled + zero-online handling)* | All categories enabled on day 1; if 0 pros online in a category, show clear notice + trigger an immediate **Admin Alert** or callback option (`CUS-05`, `ADM-03`). | All 6 trades (`plumber`, `sanitary`, `carpenter`, `electrician`, `ac_tech`, `painter`) are enabled in `TradeCategory` (`customer-app/lib/models/marketplace_models.dart`) & `ProConfig.trades`. When 0 pros are online, `customer-app/lib/screens/radar_home_screen.dart` allows posting anyway, **but** there is **no `zero_online_flagged` column, no automated Admin Zero-Online Alert queue, and no callback option**. | **Partial** |
| **`D-007`** *(Manual admin registration + Online-only visibility)* | 1) Technicians registered manually in person by Admin (self-signup disabled/gated); 2) Offline technicians **never** visible in Customer app; 3) Stop GPS updates when Offline. | **1) Broken:** `ustad-pro/lib/screens/pro_splash_and_auth.dart` & `ustad-pro/lib/services/pro_supabase_service.dart` keep **open self-signup** via Email (`signUp`) & Phone (`shouldCreateUser: true`), while **neither `admin-app` nor `admin-web` has a "Create/Register New Technician" form (`ADM-01`)**. <br>**2) Broken at DB layer:** `customer-app` filters `w.isOnline && !w.isBusy` only client-side (`customer-app/lib/screens/radar_home_screen.dart`), while Postgres RLS returns **offline & suspended** workers too. <br>**3) Unenforced on Android background GPS:** `ustad-pro/lib/services/background_gps_mobile.dart` writes `lat/lng/location` via `getPositionStream` without checking `is_online` before update (relying only on `stopService()`). Also no stale-online heartbeat timeout (`PRO-03`). | **Broken / Non-Compliant** |

---

## 3. Database & Security Audit (`supabase_prod` & SQL vs `Doc 09` & `Doc 10`)

Verified directly against `supabase_prod` (`ioyturmuiesolchebaly`) `pg_class`, `pg_policies`, `storage.buckets`, and `information_schema.columns`:

### Verified Controls Currently Active
- **RLS Enabled Everywhere:** All 13 `public` tables (`admin_audit_logs`, `admin_notes`, `broadcasts`, `device_push_tokens`, `job_bids`, `job_requests`, `neighborhood_zones`, `pass_transactions`, `platform_settings`, `profiles`, `reviews`, `support_tickets`, `worker_profiles`) have `relrowsecurity = true`.
- **Admin Auth & Anti-Escalation Triggers:** `supabase/admin_v2.sql` locks admin RPCs (`prosecdef = true`) to `auth.jwt() -> 'app_metadata' ->> 'role' = 'admin'` and blocks non-admin writes to `kyc_status`, `is_suspended`, `pass_expires_at`, `rating`, `role`, and `is_blocked` via `BEFORE INSERT/UPDATE` triggers.
- **`kyc-documents` Private Storage:** `storage.buckets` confirms `kyc-documents` (`public = false`) has owner/admin-only `SELECT` RLS (`storage.foldername(name)[1] = auth.uid()::text OR admin`).
- **Quote Isolation:** `job_bids` `SELECT` policy restricts bid visibility to `worker_id = auth.uid()`, the `job_requests.customer_id`, or `admin`. Competitors cannot read each other's bids.
- **Zero Client Secrets:** Client apps (`customer-app`, `ustad-pro`, `admin-app`, `admin-web`) only receive `SUPABASE_ANON_KEY`; `SUPABASE_SERVICE_ROLE_KEY` is confined to `server.ts`.

### Verified Security Gaps & Schema Mismatches vs. `Document 09` & `Document 10`
1. **CRITICAL — Exposed CNIC & Offline Locations on `worker_profiles` (`SELECT *`):**
   - Table privilege `relacl` grants `anon=r` and `authenticated=arw` across all columns of `worker_profiles`.
   - RLS policy `"Public verified workers readable"` allows `anon, authenticated` to `SELECT` any row where `kyc_status = 'verified'` — **with no filter on `is_online = true` or `is_suspended = false`**.
   - `customer-app/lib/services/supabase_service.dart` (`fetchVerifiedWorkers`) calls `.from('worker_profiles').select('*, profile:profiles(full_name, phone)')`. Any `anon` or authenticated Customer client can read **`cnic_number`, `cnic_front_url`, `cnic_back_url`, `selfie_url`**, and **offline/suspended technicians' GPS coordinates (`lat`, `lng`, `location`)** straight from PostgREST.
2. **HIGH — Exact Customer Address, Phone & Coordinates Exposed Before Booking (`job_requests`):**
   - RLS policy `"Users read open jobs or own jobs"` allows any `authenticated` user (even unverified users, suspended workers, or rival customers) to `SELECT *` on all `status = 'open'` rows — exposing exact `address_note`, `lat`, `lng`, `customer_name`, and `customer_phone` **before** confirmation (`Doc 10` §2 *"Customer Address Exposure Before Booking"* violation).
3. **MEDIUM-HIGH — Broad Read Policy on `job-media` Storage Bucket:**
   - Although `job-media` has `public = false`, its `storage.objects` policy `"Job media readable by authenticated users"` uses `qual = (bucket_id = 'job-media'::text)` — allowing any logged-in user to generate signed URLs for any other customer's repair media or technician payment receipts.
4. **HIGH — Hard-Coded Subscription Paywall in `job_bids` RLS (`D-005` Conflict):**
   - Policy `"Verified workers with active pass can bid"` requires `wp.pass_expires_at > now()`, blocking free pilot technicians once trial expires.
5. **HIGH — Schema & API Contract Mismatches (`Doc 09`):**
   - Missing tables: `service_categories`, `technician_categories`, `chat_threads`, `chat_messages`, `quotations`, `extra_work_requests`, `disputes` (disputes currently share `support_tickets`).
   - Missing `worker_profiles` columns: `last_heartbeat_at`, `operating_blocks`, `onboarded_by`. No `cleanup_stale_online_technicians()` cron/function exists.
   - Express API mismatch: `server.ts` only implements `/api/health`, `/api/me`, `/api/admin/status`, `/api/analyze-job`, `/api/dispatch/trigger`. None of the 10 `/api/v1/*` routes in `Doc 09` §6 exist yet.
6. **MEDIUM — Postponed Features Active in UI (`Doc 06` §3):**
   - Start PIN (`verify_job_start_pin`, `ActiveJobScreen`, `ProActiveJobScreen`), Prepaid Passes (`ProMoneyTab`, `Passes & Payments`), AI Price Estimator (`analyzeJobWithGemini`), WhatsApp Family Safety card, and continuous background GPS (`background_gps_mobile.dart`) are still active instead of feature-flagged off per MVP scope lock.

---

## 4. MVP Feature Matrix

### 4.1 Customer App (`customer-app/`)
| MVP Feature (`Doc 05` / `Doc 06`) | Status | Implementation / Gap Citation |
| :--- | :--- | :--- |
| Phone OTP registration & login (`CUS-01`) | **Working** | `customer-app/lib/screens/customer_auth_screen.dart` (`+92` OTP + Email Sign-Up/Sign-In) |
| Pin repair location + written address (`CUS-02`) | **Partial** | `customer-app/lib/screens/radar_home_screen.dart`, `customer-app/lib/screens/post_job_screen.dart` — zone selector + `address_note` text field exist, but no draggable map pin picker on `PostJobScreen` |
| All categories enabled (`CUS-03`, `D-006`) | **Working** | `customer-app/lib/models/marketplace_models.dart` (`TradeCategory`: all 6 trades active) |
| Online-only technician visibility (`CUS-04`, `D-007`) | **Broken** | Filtered only in Dart (`customer-app/lib/screens/radar_home_screen.dart`); offline pros still returned by Supabase RLS `"Public verified workers readable"` |
| Zero-online handling + Admin alert / callback (`CUS-05`) | **Missing** | `customer-app/lib/screens/radar_home_screen.dart` shows fallback copy + *"Post Request Anyway"*, but no `zero_online_flagged` column, Admin alert, or callback option |
| Request submission w/ text, voice note & photos (`CUS-06`) | **Partial** | Text + voice recording work in `customer-app/lib/screens/post_job_screen.dart`, **but** voice is only sent as `base64` to `/api/analyze-job` (not persisted in `voice_note_url`), and photo/video upload (`photo_urls`) is missing |
| Multi-tech response + private voice chat (`CUS-07`, `CUS-08`, `D-001`, `D-002`) | **Missing** | Multiple `job_bids` stream works (`customer-app/lib/screens/live_bidding_screen.dart`), **but** no `chat_threads` / `chat_messages` voice/text negotiation exists |
| Structured quotation comparison (`CUS-09`, `D-002`) | **Partial** | `customer-app/lib/screens/live_bidding_screen.dart` shows single `amount_pkr`, `eta_minutes`, `note`, and omits technician name/rating on bid cards — missing Labor / Parts / Additional / Scope / Warranty breakdown |
| Confirm 1 quotation & close others (`CUS-10`) | **Working** | `accept_worker_bid` RPC marks accepted bid, rejects other pending bids, and updates `job_requests` atomically |
| Scope/price change approval (`CUS-11`) | **Missing** | No `extra_work_requests` table or customer approve/reject UI in `customer-app/lib/screens/active_job_screen.dart` |
| Direct payment notice & completion/rating/dispute (`CUS-12`, `CUS-13`) | **Partial** | Cash notice, rating, and SOS ticket exist (`customer-app/lib/screens/active_job_screen.dart`), **but** no `payment_status` recording or `JazzCash/Easypaisa` method selector |

### 4.2 UstadPlace Pro App (`ustad-pro/`)
| MVP Feature (`Doc 05` / `Doc 06`) | Status | Implementation / Gap Citation |
| :--- | :--- | :--- |
| Admin-only manual registration (`PRO-01`, `D-007`) | **Broken** | `ustad-pro/lib/screens/pro_splash_and_auth.dart` & `ustad-pro/lib/services/pro_supabase_service.dart` allow open technician self-signup |
| Free pilot job bidding — no pass paywall (`D-005`) | **Broken** | `job_bids` RLS enforces `pass_expires_at > now()`, `platform_settings.require_pass_for_bidding = true`, and `ustad-pro/lib/screens/pro_money_and_wallet.dart` promotes paid passes |
| Prominent Online/Offline toggle (`PRO-02`) | **Working** | Bottom-left persistent `DUTY Active ON / Offline` pill (`ustad-pro/lib/screens/pro_shell_screen.dart`) + `toggleDuty` (`ustad-pro/lib/services/pro_supabase_service.dart`) |
| Stale-online heartbeat & auto-offline (`PRO-03`) | **Missing** | No `last_heartbeat_at` column, no periodic heartbeat RPC, and no auto-offline cleanup |
| Job alerts & multi-trade queue (`PRO-04`) | **Partial** | Realtime stream (`watchOpenJobs`) + `ustad-pro/lib/screens/pro_radar_tab.dart` work; however `/api/dispatch/trigger` only notifies `queuedWorkerIds[0]` (10s sequential ring), and customer voice notes/photos aren't passed to Pro UI |
| Individual voice/text chat (`PRO-05`) | **Missing** | No chat UI or backend tables |
| Structured quotation submission (`PRO-06`) | **Partial** | Only single `amount_pkr` + ETA + note via Quick Bid dialog (`ustad-pro/lib/screens/pro_shell_screen.dart`) |
| Job progression `en_route -> arrived -> in_progress -> completed` (`PRO-07`) | **Partial** | `ustad-pro/lib/screens/pro_active_job_screen.dart` updates numeric `worker_progress_pct` (`25/50/75`) + Start PIN + `completed` (DB status enum `'open','assigned','arriving','completed','cancelled'` differs from PRD) |
| Extra-work request & payment status reporting (`PRO-08`, `PRO-09`) | **Missing** | Neither extra-work submission nor `paid/partially_paid/unpaid` status reporting exists |

### 4.3 UstadPlace Admin Console (`admin-app/` & `admin-web/`)
| MVP Feature (`Doc 05` / `Doc 06`) | Status | Implementation / Gap Citation |
| :--- | :--- | :--- |
| Manual technician creation & in-person activation (`ADM-01`, `D-007`) | **Missing** | Neither `admin-app/lib/screens/admin_fleet_and_jobs.dart` nor `admin-web/app/(dashboard)/technicians/page.tsx` has an *"Add / Register New Technician"* flow (Admin can only approve/edit existing signups) |
| Technician verify / suspend / force-offline (`ADM-02`) | **Working** | Implemented via `SECURITY DEFINER` RPCs (`admin_review_worker_kyc`, `admin_set_worker_suspension`, `admin_set_worker_online`, `admin_edit_worker_trade_rate`) in `admin-app` & `admin-web` |
| Live ops monitor + Zero-Online alerts (`ADM-03`) | **Partial** | Live map, online count, duty tracing & stale `>10m no-bid` triage work (`admin-app/lib/screens/admin_overview_and_controls.dart`), **but** no dedicated Zero-Online category alert badge (`zero_online_flagged`) |
| Booking, quotation, chat & payment status audit (`ADM-04`) | **Partial** | Jobs, bids, Start PIN & audit logs are visible, **but** no structured quotation, chat metadata, or `payment_status` fields exist yet |
| Dispute & complaint queue (`ADM-05`) | **Working** | `support_tickets` triage & resolution notes exist in `admin-app/lib/screens/admin_fleet_and_jobs.dart` & `admin-web` |

---

## 5. Top 5 Launch Blockers (Must Fix Before First 10 Real Jobs in Gulistan-e-Johar)

1. **Critical Privacy & Visibility Leak (`worker_profiles`, `job_requests`, `job-media` RLS):**
   - Today `worker_profiles` allows `anon` / `authenticated` `SELECT *` on verified pros—exposing **raw `cnic_number`, `cnic_front_url`, `cnic_back_url`, `selfie_url`, and offline/suspended `lat/lng`**, while `job_requests` exposes **exact `address_note` & `customer_phone`** to any signed-in user before confirmation, and `job-media` storage lets any authenticated user read any bucket file. Fix via strict RLS/public view or RPC (`get_online_public_workers`) and pre-confirmation address masking before real customer/pro data goes live.
2. **Paid Pass Paywall Blocking Technicians (`D-005` Conflict):**
   - Production `platform_settings.require_pass_for_bidding` is `true` and `job_bids` RLS policy `"Verified workers with active pass can bid"` rejects any technician without `pass_expires_at > now()`. Free pilot pros will be blocked from quoting after trial expiry (or immediately on manual creation) until pass enforcement and Pro Pass paywall UI are feature-flagged off.
3. **Technician Registration & Dispatch Model Conflict (`D-007` & `D-001`):**
   - `ustad-pro` still lets anyone self-sign up while `admin-app`/`admin-web` lacks a manual **Register Technician** flow (`ADM-01`), AND `/api/dispatch/trigger` (`server.ts`) only sends push notifications to the single closest technician (`queuedWorkerIds[0]`) for 10 seconds instead of multi-technician fan-out (`Option B`).
4. **Missing Private Voice Chat & Structured Quotations (`D-002`):**
   - There are no `chat_threads`, `chat_messages`, or structured `quotations` (`labor_pkr`, `parts_pkr`, `additional_pkr`, `work_scope`, `warranty_terms`) tables or screens—and `PostJobScreen` does not persist customer voice notes/photos to Storage or show them to technicians before quoting.
5. **Missing Stale-Online Heartbeat Timeout & Direct Payment / Extra-Work Lifecycle (`PRO-03`, `D-003`, `CUS-11`):**
   - No `last_heartbeat_at` timeout marks disconnected technicians Offline automatically (and `background_gps_mobile.dart` writes location unconditionally while active); meanwhile `job_requests` lacks `payment_status`, `extra_work_requests` approval, and a Zero-Online category alert flag (`zero_online_flagged`) for Admin follow-up.
