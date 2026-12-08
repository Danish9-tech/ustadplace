# UstadPlace (Customer Flutter App)

Bundle ID: `pk.ustadplace.app` · Scheme: `ustadplace://`

## Features Included
- Full-bleed `flutter_map` live radar centered on active pilot neighborhood zones
- Yango-style `DraggableScrollableSheet` (`0.38`, `0.72`, `0.92`) with 6 trade filter chips and pulsing Emerald **"Hold to Speak / بول کر بتائیں"** voice orb
- 30-second Urdu/English voice recording (`record`) wired to `POST /api/analyze-job` (Gemini AI)
- Realtime Supabase bidding stream (`job_bids`), `accept_worker_bid` RPC issuing 4-digit Start PIN, WhatsApp Family Safety Card share, and 1–5★ review completion
- Firebase Cloud Messaging (`firebase_messaging`) push alerts on incoming technician bids

## Run Locally (Requires Flutter SDK 3.4+ & Android/iOS Toolchain)
```bash
flutter create . --org pk.ustadplace --project-name ustadplace_customer
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://ioyturmuiesolchebaly.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY \
  --dart-define=API_BASE_URL=http://10.0.2.2:3000
```
