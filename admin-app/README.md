# UstadPlace Admin App (`pk.ustadplace.admin`)

Dedicated Flutter Android & Web Admin Command Suite for managing **every feature** across:
- **UstadPlace (Customer App)** — Customer directory, Live Jobs & 4-digit Start PIN inspector, Bid Reassignment / Force Complete / Cancel, Reviews moderation, Pilot Sectors & City Expansion, and Global Banners/Maintenance Switches.
- **UstadPlace Pro (Technician App)** — CNIC Front / Back / Live Selfie Photo Check approval & rejection, Technician Fleet online/offline control, Rate / Trade / Sector editor, +7d/+30d Zero-Cut Pass grants, JazzCash / NayaPay receipt verification, Suspension controls, Support & SOS inbox, and 10s Auto-Dispatch Rules.

## Local Testing

```powershell
cd admin-app
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run -d chrome --dart-define=SUPABASE_URL=https://ioyturmuiesolchebaly.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_KEY
```

Live GitHub Pages Web Preview: `https://danish9-tech.github.io/ustadplace/admin/`
