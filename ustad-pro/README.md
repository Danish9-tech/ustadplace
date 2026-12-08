# UstadPlace Pro (Technician Flutter App)

Bundle ID: `pk.ustadplace.pro` · Scheme: `ustadplacepro://`

## Features Included
- **Persistent Bottom-Left Active ON/OFF Toggle** matching Yango Pro mechanics
- **Background GPS Foreground Service** (`flutter_background_service` + `geolocator`) syncing live technician coordinates to `worker_profiles`
- **10-Second Sequential Ring Escalation & Lock-Screen FCM Alerts** (`firebase_messaging` + `flutter_local_notifications` with `fullScreenIntent`)
- **Manageable 3-Tab Workspace:** Live Jobs + Radar Map, Active Job (4-PIN Verification + External Google Maps Turn-by-Turn + 100% Cash Collect), and Self-Serve Account Settings (Rate, Experience, Bio, Sign Out)
- **Zero-Commission NayaPay Pass Wallet** (`pass_transactions`)

## Required Android Permissions (`android/app/src/main/AndroidManifest.xml`)
Add `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, `USE_FULL_SCREEN_INTENT`, `WAKE_LOCK`, and `VIBRATE`.

## Run Locally (Requires Flutter SDK 3.4+ & Android/iOS Toolchain)
```bash
flutter create . --org pk.ustadplace --project-name ustadplace_pro
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://ioyturmuiesolchebaly.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY \
  --dart-define=API_BASE_URL=http://10.0.2.2:3000
```
