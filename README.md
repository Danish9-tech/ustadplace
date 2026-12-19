# UstadPlace (استاد پلیس)

**Neighborhood-first home repair marketplace for Pakistan** — inspired by **Yango** & **Yango Pro** mechanics, engineered as dedicated Flutter applications for Homeowners, Verified Technicians, and Operations Admins, backed by Supabase (PostgreSQL + PostGIS + Auth + Realtime + Storage), Express + Gemini AI, and companion Next.js web portals.

---

## 🎯 Product Vision & Core Business Model

1. **Hyper-Local Phased Rollout:** Launching sector-by-sector (starting in Gulistan-e-Johar pilot sectors via `neighborhood_zones`) before scaling across Pakistani cities — zero hardcoded single-city lock-in.
2. **0% Commission Per Job (Subscription Pass Model):** Technicians keep **100% direct cash** from homeowners. Instead of taking a cut per repair, verified technicians activate prepaid **Zero-Commission Passes** (e.g., 7-day / 30-day passes via JazzCash, EasyPaisa, or NayaPay) configured dynamically in `platform_settings`.
3. **Mobile-First Ecosystem:**
   - **Customer App (`customer-app/`, `pk.ustadplace.app`):** Yango-Lite inspired booking UI, bilingual EN / اردو (RTL), voice/text AI PKR estimation, live bidding room, 4-digit arrival Start PIN, and family safety sharing.
   - **Pro Technician App (`ustad-pro/`, `pk.ustadplace.pro`):** Yango-Pro inspired 5-tab workstation (`Jobs · Radar · Money · Inbox · Profile`), bottom-left persistent `DUTY Active ON / Offline` switch, 10s dispatch rings, CNIC + live selfie KYC, and pass wallet.
   - **Admin Command App (`admin-app/`, `pk.ustadplace.admin`) & Web Console (`admin-web/`):** Task-based Operations Console with real-time duty tracing, live Google Map fleet & job radar, private CNIC/KYC signed-URL inspection, atomic pass approvals, customer/worker moderation, and immutable audit logs.
   - **Landing Site (`landing-web/`):** Marketing & app-download portal (`ustadplace.com`) with QR downloads and legal/safety routes — strictly promotional, keeping primary product functionality inside the mobile apps.

---

## 🌐 Live Browser Previews & Cloud Builds

| App / Service | Live URL / Location | Package / Tech Stack | Key Capabilities |
| :--- | :--- | :--- | :--- |
| **Interactive Preview Hub** | https://danish9-tech.github.io/ustadplace/ | Static Hub (`scripts/pages_hub.html`) | Side-by-side launcher & testing walkthrough |
| **UstadPlace (Customer App)** | https://danish9-tech.github.io/ustadplace/customer/ | Flutter (`customer-app/`, `pk.ustadplace.app`) | Yango-red splash & `"Just a moment"` loader, Phone (`+92` OTP) & Email Sign-Up/Sign-In, Yango home + Google Map, Voice/Text AI PKR estimator, Live Bidding, Active Job PIN + Technician Call/SOS |
| **UstadPlace Pro (Technician)** | https://danish9-tech.github.io/ustadplace/pro/ | Flutter (`ustad-pro/`, `pk.ustadplace.pro`) | 5-tab UI, persistent `Active ON/OFF` toggle, Phone OTP & Email login, CNIC + live selfie KYC, centered popups, 10s ring dispatch, PIN verification, Cash Ledger & Zero-Cut Pass top-up |
| **UstadPlace Admin (Command)** | https://danish9-tech.github.io/ustadplace/admin/ | Flutter (`admin-app/`, `pk.ustadplace.admin`) | Light (navy sidebar + off-white canvas) & Dark theme toggle, collapsible icon rail, Live Google Map (`Google Map \| Satellite \| Radar`), 4s Live Duty Sync + Realtime, KYC signed-URL review, Pass approvals, Audit Log |
| **Admin Ops Web Console** | `admin-web/` | Next.js 15 + React 19 + Tailwind v4 + Radix UI + Recharts + TanStack Table | SSR/App Router admin console (`(dashboard)` routes) backed by the same Supabase project & `app_metadata.role === 'admin'` |
| **ustadplace.com Landing Site** | `landing-web/` | Next.js 15 + React 19 + Tailwind v4 + Motion + QRCode | Conversion landing page, feature blocks, QR app modal, dynamic footer/legal `[slug]` pages |
| **AI & Dispatch API Server** | `server.ts` | Express 4 + `@google/genai` + `@supabase/supabase-js` | `/api/health`, `/api/me`, `/api/admin/status`, `/api/analyze-job` (Urdu/EN voice/text -> trade + PKR range), `/api/dispatch/trigger` |
| **Legacy/Prototype PWA** | `src/` + `vite.config.ts` | React 19 + Vite 8 + Leaflet + Capacitor 8 | Initial prototype & Bun/Node unit tests (`src/lib/*.test.ts`) |

> 📦 **Android Release APKs:** Compiled automatically on every push to `main` via `.github/workflows/ci.yml` — download `UstadPlace-Customer-Android-APK`, `UstadPlace-Pro-Android-APK`, and `UstadPlace-Admin-Android-APK` from [**GitHub Actions**](https://github.com/Danish9-tech/ustadplace/actions).

---

## 🗺️ System Architecture & Core Marketplace Flow

```mermaid
flowchart LR
    C["Customer App\n(Flutter · customer-app/)"] -->|"1. Urdu Voice / Text"| API["Express API\n(server.ts · Gemini AI)"]
    API -->|"2. Trade + PKR Est."| DB[("Supabase\nPostgres + PostGIS + Realtime")]
    C -->|"3. Create Job Request"| DB
    DB -->|"4. 10s Sequential Ring /\nOnline Duty Filter"| P["UstadPlace Pro\n(Flutter · ustad-pro/)"]
    P -->|"5. Submit 0%-Cut Bid + ETA"| DB
    C -->|"6. accept_worker_bid()\nIssues 4-Digit Start PIN"| DB
    P -->|"7. verify_job_start_pin()\n+ Cash Completion"| DB
    DB -->|"8. Triggers Sync Rating &\nCompleted Counts"| ADM["Admin Console\n(admin-app/ & admin-web/)"]
    ADM -->|"KYC / Pass / Block /\nAudit RPCs"| DB
```

### Key Architectural Principles (For Engineers & LLMs)
- **Role & Auth Security Model:** Admin privileges **never** read from client-editable `profiles.role` or `profiles.admin_tier`. Admin authorization is strictly derived from `auth.jwt() -> 'app_metadata' ->> 'role' = 'admin'` across RLS policies, `SECURITY DEFINER` RPCs, `admin-app`, and `admin-web`.
- **Server-Side Column Protection:** Non-admin updates to `worker_profiles` and `profiles` are locked by database `BEFORE INSERT` / `BEFORE UPDATE` triggers (`protect_worker_insert_defaults`, `protect_worker_admin_fields`, `protect_profile_insert_defaults`, `protect_profile_admin_fields`) and `WITH CHECK` policies (`worker_protected_fields_match`, `current_profile_role`). Technicians can only re-submit `kyc_status` from `'rejected'` → `'pending'`, and cannot self-verify KYC, alter ratings, unsuspend themselves, or extend passes.
- **No Silent Zeroes or Fake "Done" States:** Both `admin-app` and `admin-web` load each Supabase query independently (`sectionErrors`), display error banners with Retry on failure, and gate the `LIVE` status badge strictly on `allQueriesSucceeded`.
- **Zero Production Writes During Unverified Work:** Staging schema parity is maintained via `supabase/staging_bootstrap.sql`, `supabase/staging_reset.sql` (guarded by `public.__staging_marker`), and `supabase/compare_schema.sql`. `supabase/admin_v2.sql` was verified on Staging before Production rollout.

---

## 📁 Complete Repository Map

```text
UstadPlace/
├── customer-app/                 # Production Customer Flutter App (pk.ustadplace.app)
│   ├── pubspec.yaml              # supabase_flutter, flutter_map, geolocator, record, firebase_messaging, flutter_animate
│   ├── lib/
│   │   ├── main.dart             # Entry, Supabase init, CustomerYangoIntroGate -> Auth / Home router
│   │   ├── config/app_config.dart
│   │   ├── models/marketplace_models.dart   # TradeCategory, NeighborhoodZone, WorkerProfile, JobRequest, JobBid, CustomerProfileInfo
│   │   ├── theme/ustad_theme.dart           # Yango Crimson Red (#FF1E1E), Emerald, Obsidian Daylight/Dark themes
│   │   ├── services/
│   │   │   ├── supabase_service.dart        # Dual Phone/Email auth, blocked-account guard, PostGIS worker/zone queries, job & bid lifecycle, get_assigned_worker_contact, reviews, SOS tickets
│   │   │   ├── push_service*.dart           # FCM token registration (mobile + web stub)
│   │   │   └── file_reader*.dart            # Cross-platform recorded audio reader
│   │   └── screens/
│   │       ├── customer_auth_screen.dart    # Yango Splash -> "Just a moment" -> Phone (+92 OTP) & Email Sign-Up/Sign-In + Demo
│   │       ├── radar_home_screen.dart       # Yango-red hero ("Finding your location"), Google Map toggle, draggable booking sheet, trade chips, My Repairs dialog, Support dialog
│   │       ├── post_job_screen.dart         # 15s voice/text composer + Gemini AI PKR estimator + blocked-user handling
│   │       ├── live_bidding_screen.dart     # Realtime job_bids stream, Cancel Request, accept_worker_bid -> ActiveJobScreen
│   │       └── active_job_screen.dart       # 4-digit Start PIN, live progress stream, worker contact/call, Family Safety WhatsApp share, SOS alert, 5-star review
│   └── test/                     # marketplace_models_test.dart & widget_test.dart
│
├── ustad-pro/                    # Production Technician Flutter App (pk.ustadplace.pro)
│   ├── pubspec.yaml              # supabase_flutter, flutter_map, geolocator, flutter_background_service, image_picker, audioplayers, shared_preferences
│   ├── lib/
│   │   ├── main.dart             # Splash -> ProAuthScreen / ProShellScreen
│   │   ├── config/pro_config.dart
│   │   ├── models/pro_models.dart           # ProWorkerProfile, ProJobItem, ProPassTransaction, ProDiagnosticIssue
│   │   ├── theme/pro_theme.dart             # Yango-Pro dark obsidian + emerald + amber + crimson tokens
│   │   ├── services/
│   │   │   ├── pro_supabase_service.dart    # OTP & Email auth, toggleDuty (safe list select + starter row creation), KYC upload/submit, submitBid, PIN verify, cash completion, pass wallet
│   │   │   ├── background_gps*.dart         # Foreground/background GPS tracking on active duty
│   │   │   ├── live_camera_capture*.dart    # Web live webcam selfie capture dialog + mobile image_picker
│   │   │   └── pro_push_dispatch*.dart      # 10s sequential order ring stream & alert trigger
│   │   └── screens/
│   │       ├── pro_splash_and_auth.dart     # Animated intro, permission prompt, Phone OTP, Email Sign-In/Sign-Up, Demo Sandbox
│   │       ├── pro_shell_screen.dart        # 5-tab shell, persistent bottom-left DUTY Active ON/OFF pill, centered Quick Bid dialog, non-blocking compliance checks
│   │       ├── pro_jobs_tab.dart            # Fullscreen map + PKR pins, top status bar, Safety Shield centered dialog, Priority/10s Ring simulator
│   │       ├── pro_radar_tab.dart           # Active zones surge strip & open multi-trade jobs
│   │       ├── pro_money_and_wallet.dart    # PKR earnings ledger, 7-day bars, Zero-Commission Pass checkout (NayaPay/JazzCash/EasyPaisa)
│   │       ├── pro_inbox_tab.dart           # Pro news, instant EN/اردو switch, KYC/Warnings status (clear badge when verified), centered Support dialog
│   │       ├── pro_profile_tab.dart         # Centered "Troubleshooting & Readiness" & "Edit Trade/Rate" dialogs, KYC screen link, monthly goal, Night Shift
│   │       ├── pro_kyc_screen.dart          # CNIC front/back/selfie capture & submission
│   │       └── pro_active_job_screen.dart     # Navigation, 4-digit PIN entry (verify_job_start_pin), progress slider, Cash Collect
│   └── test/                     # pro_models_test.dart & widget_test.dart
│
├── admin-app/                    # Production Admin Command Flutter App (pk.ustadplace.admin)
│   ├── pubspec.yaml              # supabase_flutter, flutter_map, latlong2, shared_preferences, google_fonts, url_launcher
│   ├── lib/
│   │   ├── main.dart             # AdminThemeController AnimatedBuilder + AdminAuthScreen / AdminShellScreen gate
│   │   ├── config/admin_config.dart         # Supabase URL/key + Production vs Staging badge detection + default map center
│   │   ├── models/admin_models.dart         # AdminWorker, AdminJob, AdminBid, AdminUserAccount, AdminPassTx, AdminSupportTicket, AdminReview, AdminNote, AdminBroadcast, AdminZone, AdminAuditItem, AdminPlatformSettings
│   │   ├── theme/admin_theme.dart           # AdminThemeController (Light default: dark navy sidebar + warm off-white canvas; Dark Obsidian mode toggleable in topbar)
│   │   ├── widgets/admin_ui_kit.dart        # AdminCard, AdminStatusPill, StoragePhotoTile (with onOpened audit callback), ConfirmActionDialog, Notes dialog, Error banners
│   │   ├── services/admin_supabase_service.dart  # Parallel 12-table snapshot, 4s live polling + Supabase Realtime + SharedPreferences duty transition persistence, signed KYC URLs, all admin_* RPC wrappers
│   │   └── screens/
│   │       ├── admin_auth_screen.dart       # Admin login + MFA TOTP verification + app_metadata.role=='admin' guard + Demo Sandbox
│   │       ├── admin_shell_screen.dart      # Collapsible dark sidebar, Ctrl+K global search, topbar Notification Bell / Theme toggle / Profile menu, live duty transition toast
│   │       ├── admin_overview_and_controls.dart  # Command Center (Needs-Action triage, 6 KPIs, Live Google Map/Satellite/Radar + Active/All Areas, GMV chart, Status donut, Trade bars, Live Dispatch Feed, Live Duty Sync & Recent Audit, Controls)
│   │       ├── admin_fleet_and_jobs.dart    # Separated Technicians (All|KYC Pending|Verified|Suspended|Pass Expired + masked/revealed CNIC + signed KYC photos), Customers (All|Active|Blocked), Jobs, Passes & Payments, Reviews & SOS
│   │       └── admin_operations_tabs.dart   # Live Dispatch Desk, Zones & Trades, Revenue, Broadcasts, Admins & Roles, Audit Log (All | Admin Audit | Pro Duty Sync + CSV export)
│   └── test/                     # admin_models_test.dart & widget_test.dart
│
├── admin-web/                    # Companion Next.js 15 Ops Console (App Router + shadcn/ui + Recharts + TanStack Table)
│   ├── package.json
│   └── app/(dashboard)/          # dashboard, kyc-review, payment-approvals, sos-support, reviews, technicians/[id], customers, jobs, live-dispatch, zones, passes-payments, revenue, broadcasts, controls, admins, audit-log
│
├── landing-web/                  # Marketing Site for ustadplace.com (Next.js 15 + Tailwind v4 + Motion)
│   └── src/app/                  # Hero + feature blocks, QR App Download modal, [slug] info/legal/safety pages (area-agnostic)
│
├── supabase/                     # Database Schema, Security Migrations & Staging Tooling
│   ├── schema.sql                # Base production schema, RLS, PostGIS helpers & core RPCs
│   ├── admin_v2.sql              # Hardening migration: admin_notes, broadcasts, customer block columns, audit old/new/reason, anti-escalation triggers, atomic admin_* RPCs & duplicate pass ref unique index
│   ├── staging_bootstrap.sql     # Full empty-DB bootstrap + 28 Karachi zones + staging seed data
│   ├── staging_reset.sql         # Safe staging reset (aborts unless public.__staging_marker exists)
│   └── compare_schema.sql        # Read-only pg_catalog md5 parity verifier (columns, indexes, constraints, policies, triggers, functions, grants)
│
├── scripts/
│   ├── pages_hub.html            # GitHub Pages root launcher linking /customer/, /pro/, /admin/
│   └── configure_flutter_android.py  # Injects Android package ID, permissions & Gradle tweaks in CI
│
├── server.ts                     # Express backend API (Gemini job analyzer + 10s dispatch trigger + auth middleware)
├── src/                          # Legacy React + Vite + Capacitor PWA + Bun unit tests
└── .github/workflows/
    ├── ci.yml                    # Runs Next.js lint/build, Express/Vite/Bun tests, Flutter analyze + test + Release APK builds for all 3 apps
    └── pages.yml                 # Builds Flutter Web previews (/customer/, /pro/, /admin/) & deploys to GitHub Pages
```

---

## 🗄️ Database Schema, Triggers & RPC Reference (`supabase/`)

### Core Tables (`public` schema)
| Table | Purpose & Key Columns |
| :--- | :--- |
| `profiles` | User accounts (`id`, `full_name`, `phone`, `role` `['customer','worker','admin']`, `preferred_language`, `is_blocked`, `blocked_reason`, `blocked_at`, `blocked_by`, `admin_tier`). |
| `worker_profiles` | Technician profiles (`id`, `trade`, `experience_years`, `cnic_number` unique, `cnic_front_url`, `cnic_back_url`, `selfie_url`, `kyc_status` `'pending'\|'verified'\|'rejected'`, `kyc_rejection_reason`, `is_online`, `is_busy`, `is_suspended`, `suspension_reason`, `pass_expires_at`, `rating`, `review_count`, `completed_jobs`, `starting_rate_pkr`, `neighborhood_id`, `lat`, `lng`, `location` PostGIS, `updated_at` — note: **no** `created_at` column). |
| `job_requests` | Repair requests (`id`, `customer_id`, `customer_name`, `customer_phone`, `trade`, `title_en`, `title_ur`, `description`, `urgency`, `neighborhood_id`, `address_note`, `lat`, `lng`, `location`, `offer_price_pkr`, `direct_worker_id`, `status` `'open'\|'assigned'\|'arriving'\|'completed'\|'cancelled'`, `assigned_worker_id`, `accepted_bid_id`, `start_pin`, `worker_progress_pct`, `created_at`, `completed_at`). |
| `job_bids` | Technician quotes (`id`, `job_id`, `worker_id`, `amount_pkr`, `eta_minutes`, `note`, `status` `'pending'\|'accepted'\|'rejected'`). Expired-pass technicians are blocked by RLS unless `require_pass_for_bidding` allows. |
| `pass_transactions` | Zero-Commission Pass receipts (`id`, `worker_id`, `amount_pkr`, `plan_days`, `provider`, `wallet_phone`, `reference_code`, `proof_url`, `note`, `status` `'pending'\|'verified'\|'rejected'`, `verified_at`). Partial unique index `uq_pass_transactions_active_reference_code` prevents duplicate active/verified transaction codes. |
| `reviews` | Customer ratings (`id`, `job_id`, `worker_id`, `customer_id`, `customer_name`, `rating`, `tags`, `comment`, `moderation_status`, `moderation_reason`). Triggers recompute `worker_profiles.rating` & `review_count`. |
| `support_tickets` | Safety SOS & disputes (`id`, `reporter_id`, `reporter_role`, `category`, `priority`, `subject`, `description`, `job_id`, `status`, `admin_note`, `resolved_at`). |
| `platform_settings` | Live app switches (`id`, `weekly_pass_price_pkr`, `monthly_pass_price_pkr`, `trial_pass_days`, `dispatch_turn_seconds`, `require_kyc_for_bidding`, `require_pass_for_bidding`, `auto_dispatch_enabled`, `maintenance_mode`, `support_whatsapp`, `nayapay_number`, `pilot_banner_text`). |
| `neighborhood_zones` | Service sectors (`id`, `name_en`, `name_ur`, `zone`, `lat`, `lng`, `is_active`, `surge_multiplier`). |
| `admin_audit_logs` | Append-only admin action trail (`id`, `actor_id`, `action`, `target_type`, `target_id`, `old_value`, `new_value`, `reason`, `detail`, `created_at`). No client UPDATE/DELETE policies. |
| `admin_notes` | Internal operator notes per entity (`entity_type`, `entity_id`, `author_id`, `note`). Admin-only access. |
| `broadcasts` | Admin push/in-app announcements (`title`, `body`, `audience`, `zone_id`, `sent_by`). |
| `device_push_tokens` | FCM device tokens (`user_id`, `app_flavor`, `platform`, `fcm_token`, `is_active`). |

### Key Security Triggers & `SECURITY DEFINER` RPCs
- **Triggers:** `protect_worker_insert_defaults`, `protect_worker_admin_fields`, `protect_profile_insert_defaults`, `protect_profile_admin_fields`, `sync_worker_rating_on_review`, `sync_worker_completed_jobs`, `sync_worker_busy_status`.
- **Marketplace RPCs:** `get_nearby_workers`, `accept_worker_bid(p_job_id, p_bid_id)`, `decline_worker_bid(p_bid_id)`, `verify_job_start_pin(p_job_id, p_pin)`, `get_assigned_worker_contact(p_job_id)`.
- **Admin Audit-Atomic RPCs (all require `app_metadata.role = 'admin'` & log to `admin_audit_logs`):** `admin_review_worker_kyc`, `admin_set_worker_suspension`, `admin_edit_worker_trade_rate`, `admin_set_worker_online`, `admin_extend_worker_pass`, `admin_verify_pass_transaction`, `admin_override_job`, `admin_delete_review`, `admin_add_note`, `admin_log_cnic_reveal`, `admin_log_kyc_media_view`, `admin_update_platform_settings`, `admin_upsert_zone`.
- **Private Storage Buckets:** `kyc-documents` (CNIC front/back & live selfie) and `job-media` (job attachments & pass payment receipts), accessed via short-lived `createSignedUrl` calls — never public bucket URLs.

---

## ⚙️ Backend API Endpoints (`server.ts`)

- `GET /api/health` — Server status & Gemini/Supabase config check.
- `GET /api/me` — Validates Supabase Bearer token and returns authenticated user role/profile.
- `GET /api/admin/status` — Admin-only status endpoint checking `app_metadata.role === 'admin'`.
- `POST /api/analyze-job` — Accepts `{ text?, audioBase64?, audioMimeType?, neighborhood? }`, calls Gemini (`@google/genai`) to return `{ transcript, titleEn, titleUr, trade, urgency, estimatedMinPkr, estimatedMaxPkr, suggestedOfferPkr }`.
- `POST /api/dispatch/trigger` — Accepts `{ jobId, trade, lat, lng, offerPricePkr }` and initiates sequential 10s worker dispatch/FCM notifications.

---

## 🚀 Running & Testing

### Flutter Apps (`customer-app`, `ustad-pro`, `admin-app`)
Each Flutter module builds independently with `--dart-define`:
```bash
cd customer-app   # or ustad-pro / admin-app
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://ioyturmuiesolchebaly.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<YOUR_ANON_KEY>
```
> Without `SUPABASE_ANON_KEY`, all three Flutter apps cleanly run in **Demo Sandbox** mode with realistic test data (`4829` demo PIN) and never write to production.

### Web Apps & Backend
```bash
# Root Express API & Legacy Vite PWA
npm install --legacy-peer-deps
npm run dev           # Express + Vite dev server
bun test              # Unit tests in src/lib/*.test.ts

# Next.js Landing Site (port 3001)
cd landing-web && npm install && npm run dev

# Next.js Admin Operations Console (port 3002)
cd admin-web && npm install && npm run dev
```

---

## 🔄 CI/CD & Environments
- **`.github/workflows/ci.yml`:** On every push/PR to `main`, validates Express/Vite (`npm run lint`, `npm run build`, `bun test`), `landing-web` (`next build`), and runs `flutter analyze --no-fatal-infos`, `flutter test`, and `flutter build apk --release` across `customer-app`, `ustad-pro`, and `admin-app` (uploading APK artifacts).
- **`.github/workflows/pages.yml`:** Builds release Flutter Web bundles for `customer-app` (`/ustadplace/customer/`), `ustad-pro` (`/ustadplace/pro/`), and `admin-app` (`/ustadplace/admin/`) with `secrets.SUPABASE_ANON_KEY` and publishes them alongside `scripts/pages_hub.html` to GitHub Pages.
- **Database Safety Rules:** Production Supabase ref is `ioyturmuiesolchebaly`; Staging Supabase ref is `ogzmrnphabkmrwoecgxt`. Never commit `.env*`, service role keys, or `backups/` (already in `.gitignore`) to Git.
