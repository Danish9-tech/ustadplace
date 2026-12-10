# UstadPlace (استاد پلیس)

**Neighborhood-first home repair marketplace for Pakistan** — inspired by Yango mechanics, built with separate dedicated mobile apps for homeowners and verified technicians plus a lightweight landing website.

---

## 🌐 Test Both Apps Directly in Browser (No Install Needed)

Once **GitHub Pages** (`Settings → Pages → Source: GitHub Actions`) is enabled, open these live interactive links from any PC or mobile browser:

| App | Live Browser Preview | Package / Stack | Highlights |
| :--- | :--- | :--- | :--- |
| **Interactive Preview Hub** | **https://danish9-tech.github.io/ustadplace/** | Static Hub | Side-by-side launcher & testing guide |
| **UstadPlace (Customer App)** | **https://danish9-tech.github.io/ustadplace/customer/** | Flutter (`pk.ustadplace.app`) | Full-bleed OpenStreetMap radar, draggable Yango bottom sheet, 6 trade filters, voice/text AI PKR estimator, live bidding room, 4-digit Start PIN (`4829`), EN / اردو RTL |
| **UstadPlace Pro (Technician App)** | **https://danish9-tech.github.io/ustadplace/pro/** | Flutter (`pk.ustadplace.pro`) | Yango Pro 5-tab UI (`Jobs · Radar · Money · Inbox · Profile`), persistent bottom-left **Active ON/OFF** pill, Phone OTP + Demo Sandbox, 10s ring simulator, CNIC Photo Check, Zero-Commission Pass Wallet |
| **UstadPlace Admin (Command App)** | **https://danish9-tech.github.io/ustadplace/admin/** | Flutter (`pk.ustadplace.admin`) + Web (`/admin`) | Full control over both apps: Operations Checklist, Automation On/Off switches, CNIC Photo KYC review, Edit Technician Rate/Trade/Online state, Customer Directory, Bids & PIN Inspector, Review Moderation, Pricing & Pilot Zone Expansion |
| **ustadplace.com Landing Site** | `landing-web/` | Next.js 15 + Tailwind v4 + Motion | QR download modal, mobile-first conversion blocks, legal & safety pages |
| **Dispatch & AI API Server** | `server.ts` | Express + Gemini AI + PostGIS | Voice/text PKR estimation (`/api/analyze-job`), 10s sequential dispatch (`/api/dispatch/trigger`), Supabase + FCM triggers |

> 📦 **Android APKs:** Download compiled `app-release.apk` artifacts from [**GitHub Actions → UstadPlace CI & Cloud Mobile Builds**](https://github.com/Danish9-tech/ustadplace/actions).

---

## ✨ Key App Mechanics & Feature Map

```mermaid
flowchart LR
    C["Customer App (Flutter)"] -->|"15s Urdu Voice / Text"| AI["Gemini AI PKR Estimator"]
    AI -->|"Live Job Broadcast"| DB["Supabase PostGIS + Realtime"]
    DB -->|"10s Sequential Ring / Radar"| P["UstadPlace Pro App (Flutter)"]
    P -->|"0% Commission Bid + ETA"| C
    C -->|"Accept Bid → 4-Digit Start PIN"| P
    P -->|"PIN Verified → 100% Direct Cash"| DONE["Completed & 5★ Review"]
```

### UstadPlace (Customer App · `customer-app/`)
- **Live Neighborhood Radar:** Edge-to-edge OpenStreetMap with online verified technicians, GPS re-center, and block switcher.
- **Hold to Speak / بول کر بتائیں:** Record voice notes or enter text for instant trade detection and PKR price range estimation.
- **Real-Time PKR Bidding:** Compare verified quotes side by side, inspect ETA, accept to issue a **4-digit Start PIN** (`4829` in Sandbox), and share WhatsApp Family Safety Cards.
- **Bilingual & Dual Theme:** Instant **English / اردو (RTL)** and **Daylight / Dark Obsidian** switching.

### UstadPlace Pro (Technician App · `ustad-pro/`)
- **Onboarding & Auth:** Animated splash, Yango-Pro-style **Access to features** pre-prompt, Pakistan (`+92`) Phone OTP, Email/Password sign-in, plus **Explore Live Demo Sandbox**.
- **5-Tab Technician Command Center:**
  1. **Jobs:** Full-screen map with PKR request pins, top edge-to-edge status banner, GPS + Safety SOS shield buttons, Priority & Today's Cash sheet, **Test 10s Ring**, and active job PIN + Cash Collect flow.
  2. **Radar:** Pilot sector demand strip with surge multipliers & multi-trade open job queue.
  3. **Money:** Today's PKR cash hero, 7-day completion bars, completed job history, and **7-day (Rs. 499) / 30-day (Rs. 1,499) Zero-Commission Pass** top-up (NayaPay / JazzCash / EasyPaisa).
  4. **Inbox:** 3 featured `"New"` cards (*Safety & 4-PIN*, *Apni aamdani barhao!*, instant *EN / اردو* switch), Support Ticket composer, and KYC/Pass alerts.
  5. **Profile:** Priority & Rating metrics, Trade & Base Rate card, Troubleshooting checklist, **Photo Check (CNIC & Selfie KYC)**, Editable Trade/Rate, Monthly Goal tracker, and Night Shift dark mode.

### UstadPlace Admin (Command App · `admin-app/` & Web `/admin`)
- **Operations Checklist & Global Automation:** `On/Off` switches for 10s Auto-Dispatch, KYC enforcement, Zero-Cut Pass enforcement, Maintenance mode, pass pricing, and pilot banner text.
- **Full Fleet, Customer & Job Control:** Inspect CNIC/Selfie photos, edit technician rates/trades/online status, verify JazzCash/NayaPay receipts, reassign jobs & inspect Start PINs, moderate customer reviews, resolve SOS tickets, and launch new Pakistani cities/zones.

---

## 🧪 Quick Interactive Testing Checklist (Browser Sandbox)
1. Open **UstadPlace Pro** (`/pro/`) → tap **Next** → tap **Explore Live Demo Sandbox**.
2. Tap the bottom-left **Active ON/OFF** pill and **Test 10s Ring** to test live dispatch alerts.
3. Tap any open job → **Send Bid** → enter Demo Start PIN **`4829`** → **Job Done — Collect Cash** and check **Money** (`Today Rs.`).
4. Open **UstadPlace** (`/customer/`) → tap a technician marker or **Hold to Speak** → estimate PKR → broadcast → accept the incoming bid → see PIN **`4829`**.
5. To wire live Supabase data into GitHub Builds, add `SUPABASE_ANON_KEY` in **Settings → Secrets and variables → Actions** and re-run the workflows.
