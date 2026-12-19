# Document 10 — Security & Privacy Requirements

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Draft — Mandatory Pre-Launch Security Baseline  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `08_SYSTEM_ARCHITECTURE_DOCUMENT.md`, `09_DATABASE_AND_API_SPECIFICATION.md`, `DECISIONS.md` (`D-001` through `D-007`)

---

## 1. Purpose of This Document

UstadPlace handles sensitive personal data—including technician CNICs, home addresses, private voice conversations, and phone numbers. This document defines the mandatory security, privacy, and access-control requirements that must be verified before onboarding real customers in Gulistan-e-Johar.

---

## 2. Threat Model & Mitigations

| Threat | Risk Level | Mitigation Required |
|---|---|---|
| **CNIC / KYC Data Leak** | Critical | Store CNIC images exclusively in the private `kyc-private` bucket; restrict `cnic_number` and paths to `role = 'admin'` via Supabase RLS. Never return CNIC fields in customer or technician APIs. |
| **Customer Address Exposure Before Booking** | High | Show only approximate area/block (e.g., *Block 15 • 1.1 km*) during open bidding (`D-001`). Reveal exact flat/house number and street address **only** to the single confirmed technician (`D-002`). |
| **Technician Spying on Competitor Quotes** | High | Enforce strict RLS on `chat_threads`, `chat_messages`, and `quotations` so a technician can only read/write their own `(booking_request_id, technician_id)` records. |
| **Offline Technician Location Tracking** | High | Stop location updates immediately when a technician toggles **Offline** (`D-007`). Never store continuous background GPS history during the pilot. |
| **Unauthorized Technician Account Creation** | High | Disable open technician self-signup (`ALLOW_TECH_SELF_SIGNUP = false`). Only authenticated Admins can create and verify technician profiles (`D-007`). |
| **Client-Side Bid / Price Tampering** | High | Validate quotation totals (`labor + parts + additional`) and bid confirmation atomically inside PostgreSQL RPCs (`confirm_quotation`). Never trust client-sent status jumps. |
| **Voice Note / Photo URL Sharing** | Medium | Store all booking media in `booking-media` (private bucket) and serve via short-lived signed URLs (e.g., 15–60 minutes expiry). |
| **OTP / API Spam & Abuse** | Medium | Apply IP and phone-number rate limiting on OTP requests, booking creation, and chat endpoints in Express. |

---

## 3. Authentication & Authorization Rules

1. **Customers:** Authenticate via Supabase Phone OTP. JWT required on all API and Realtime calls.
2. **Technicians (`UstadPlace Pro`):** Accounts provisioned manually by Admin (`D-007`). Login via verified phone OTP. Suspended (`is_suspended = true`) or unverified (`is_verified = false`) accounts are blocked at both RLS and Express middleware layers.
3. **Admins:** Dedicated admin accounts with strong passwords and Multi-Factor Authentication (MFA) enabled on Supabase and the Admin Console.
4. **Zero Hardcoded Secrets:** `SUPABASE_SERVICE_ROLE_KEY`, FCM server keys, and third-party API secrets must exist **only** in backend environment variables—never in Flutter APKs, Next.js public env vars (`NEXT_PUBLIC_*`), or Git history.

---

## 4. Data Privacy & Minimization

* **Exact Address Gating:** Exact home address is visible only to the customer, Admin, and the **confirmed** technician.
* **Voice & Chat Privacy:** Voice notes and chat logs are retained for dispute resolution and quality control, accessible only to the two participants and authorized Admin reviewers.
* **CNIC Handling During In-Person Onboarding (`D-007`):**
  * Capture CNIC photos directly inside the Admin Console/App upload flow—do not keep permanent copies in personal phone galleries or unencrypted WhatsApp chats.
  * Delete any temporary local copies from the founder's device immediately after confirming upload to `kyc-private`.
* **Account Deletion / Deactivation:** Customers and technicians can request account deactivation; completed booking and dispute records are retained in minimal audit form where needed for safety and dispute resolution.

---

## 5. Pre-Launch Security Audit Checklist

Before accepting the first real customer in Gulistan-e-Johar, verify all 8 items:

* [ ] **RLS Enabled Everywhere:** Confirm Row-Level Security is turned ON for every table in `public` schema.
* [ ] **CNIC Isolation Test:** Call the technician profile endpoint using a Customer JWT and confirm zero CNIC fields or paths are returned.
* [ ] **Offline Visibility Test:** Toggle a technician Offline and confirm they disappear from all Customer App queries and receive 0 job alerts.
* [ ] **Quote Isolation Test:** Log in as Technician A and attempt to read Technician B's quotation or chat thread on the same booking → must return `403 / empty`.
* [ ] **Address Masking Test:** Verify an unconfirmed technician sees only the block/distance, not the exact house/flat number.
* [ ] **Admin Route Protection:** Attempt to call `/api/v1/admin/*` with a Customer or Technician JWT → must return `403 Forbidden`.
* [ ] **Private Storage Test:** Attempt to open a `kyc-private` or `booking-media` file URL without a valid signed token → must fail.
* [ ] **APK / Bundle Secret Scan:** Confirm no service-role keys exist in compiled Flutter or Next.js client builds.

---

## 6. Incident Response Protocol (Pilot Stage)

If a security breach, data leak, or safety incident occurs:
1. **Contain Immediately:** Force-offline or suspend compromised accounts via Admin Console; revoke leaked API keys/tokens immediately.
2. **Preserve Evidence:** Export relevant Express logs, booking records, and chat/quotation metadata before making fixes.
3. **Notify & Resolve:** Contact affected customers or technicians directly if their safety or personal data is impacted.
4. **Patch & Document:** Fix the root cause in staging, verify with a test, deploy to production, and log the incident in `RISK_REGISTER.md` and `CHANGELOG.md`.