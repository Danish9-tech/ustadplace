# Document 06 — Product Scope & MVP Definition

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Draft — Launch Scope Lock  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `05_PRODUCT_REQUIREMENTS_DOCUMENT.md`, `DECISIONS.md` (`D-001` through `D-007`)

---

## 1. Purpose of This Document

Your existing UstadPlace repository already contains many features generated during early prototyping. This document draws a strict boundary between:

1. **IN SCOPE (Pilot MVP):** Features that must work reliably before taking your first real customers in Gulistan-e-Johar.
2. **POSTPONED (Post-Pilot):** Features to hide, feature-flag off, or defer until after completing **10–30 real paid jobs**.
3. **REMOVED / REPLACED:** Earlier prototype concepts that conflict with your locked founder decisions.

**Core Principle:** Do not rebuild working code. Freeze non-essential features, verify the core booking loop, and launch.

---

## 2. Pilot MVP — IN SCOPE (Must Work for Launch)

### 2.1 UstadPlace Customer App
* Phone OTP registration & login.
* Address pin + written block/street/flat details.
* **All service categories enabled** (`D-006`) with **Online-only** technician visibility (`D-007`).
* Zero-online category handling (clear message + Admin alert/callback option).
* Repair request creation (category, description, photo/video, voice note, location).
* **Multi-technician responses (`D-001`)** with separate private voice/text chat threads.
* Structured quotation view & side-by-side comparison (`D-002`).
* Single-bid customer confirmation (automatically notifies other responding pros that the job is closed).
* Explicit customer approval for any extra work / price change.
* Direct payment notice & completion confirmation (`D-003`).
* Star rating, review, and complaint/dispute submission.

### 2.2 UstadPlace Pro (Technician App)
* Dual onboarding: Admin in-person registration (instant verified) **or** technician self-signup (`kyc_status = 'pending'` until Admin CNIC approval, per updated `D-007`).
* Prominent **Online / Offline** toggle controlling customer-app visibility.
* Automatic offline heartbeat timeout to prevent stale online status.
* Real-time job request alerts for matching category + pilot area.
* Individual voice/text chat with customer.
* Structured quotation form (Labor, Parts, Additional, Auto-Total, Work Scope, Optional Warranty).
* Job status progression (`en_route` → `arrived` → `in_progress` → `completed`).
* Extra work / price change request flow.
* Direct payment status reporting (`paid`, `partially_paid`, `unpaid`).

### 2.3 UstadPlace Admin Console
* Manual technician registration & profile management (CNIC record, photo, categories, operating blocks).
* Technician verify / suspend / force-offline controls.
* Live operations monitor (Online technicians by category, active requests, **Zero-Online Alerts**).
* Booking audit view (structured quotation, chat metadata, status timeline, payment status).
* Dispute & complaint resolution queue.

---

## 3. POSTPONED — Out of Scope for Pilot MVP

If any of these exist in your current Antigravity codebase, **feature-flag or hide them** during the pilot rather than spending time debugging them now:

| Feature | Why It Is Postponed | When to Revisit |
|---|---|---|
| **Prepaid 7-Day / 30-Day Technician Passes** | Revenue model is undecided (`D-005`); must prove job volume first. | After 30+ completed jobs & technician willingness-to-pay validation |
| **Platform-Managed Payment Settlement** | Direct payment (`D-003`) avoids payment custody & SBP regulatory overhead. | Only after Legal/Compliance review (`Document 12`) |
| **AI Price Estimation / AI Voice Diagnosis** | Customers & technicians negotiate actual prices via voice (`D-002`); inaccurate AI estimates create disputes. | After collecting real Karachi pricing data from 100+ completed jobs |
| **Live Turn-by-Turn GPS Tracking** | Adds battery drain, privacy risk, and map API cost; status updates (`en_route`, `arrived`) are sufficient for pilot. | Post-pilot UX upgrade |
| **Start PIN Verification** | Extra friction during initial pilot when Admin monitors every booking. | When scaling beyond manual operational oversight |
| **Family Safety / SOS Live Sharing** | Requires a real 24/7 emergency response protocol before promising it to users. | When dedicated support operations exist |
| **Landlord Multi-Property Accounts** | Broad household flow covers initial demand without extra account complexity. | After validating landlord demand |
| **Household Maintenance History & Reminders** | Nice-to-have retention feature, not required for first 30 bookings. | Phase 2 retention release |

---

## 4. REMOVED / REPLACED Concepts

These concepts from the original prototype conflict with approved decisions and **must not** be active:

1. **10-Second Sequential Dispatch Rings:** Replaced by **Option B** multi-technician response (`D-001`).
2. **Unverified Technician Visibility:** Unverified self-signup accounts start as `kyc_status = 'pending'` and `is_online = false` — they cannot appear in customer search or bid until Admin approves CNIC verification (`D-007`).
3. **Showing Offline Technicians in Customer Search:** Strictly prohibited by Online-only visibility (`D-007`).
4. **Mandatory Upfront Paywall for Technicians:** Strictly prohibited during pilot (`D-005`).

---

## 5. Pre-Launch Codebase Freeze Checklist

Before giving Antigravity any new tasks, verify these 5 items on your existing running app:

* [ ] Disable/hide any technician subscription paywall so registered technicians can go **Online** and bid for free.
* [ ] Confirm **Offline** technicians never appear in customer category lists or receive job alerts.
* [ ] Confirm multiple online technicians can receive and quote on the same request (`D-001`).
* [ ] Confirm voice chat history and structured quotation totals are saved and visible in Admin.
* [ ] Confirm direct payment wording is clear and no broken payment gateway blocks booking confirmation.

---

## 6. Pilot Success Milestone (Exit Criteria for MVP)

The Pilot MVP is considered validated when UstadPlace achieves:
* **15–20 manually onboarded technicians** actively using **UstadPlace Pro** across Gulistan-e-Johar.
* **10–30 real completed customer jobs** end-to-end with direct payment and customer ratings.
* **Zero critical security or data-leak incidents.**