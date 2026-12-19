# Document 08 — System Architecture Document

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Draft — Aligned with Pilot MVP & Locked Decisions (`D-001` through `D-007`)  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `05_PRODUCT_REQUIREMENTS_DOCUMENT.md`, `06_PRODUCT_SCOPE_AND_MVP_DEFINITION.md`, `07_UX_RESEARCH_AND_DESIGN_SYSTEM.md`

---

## 1. Purpose of This Document

This document defines the high-level technical architecture of **UstadPlace**, clarifying how the client apps, backend services, real-time messaging, and database interact. It also establishes strict architectural boundaries so AI coding agents (`AGENT_RULES.md`) preserve working infrastructure while enforcing Pilot MVP rules.

---

## 2. High-Level System Overview

UstadPlace uses a **hybrid Supabase + Express** architecture serving three core applications:

```text
┌─────────────────────────┐   ┌─────────────────────────┐   ┌─────────────────────────┐
│   UstadPlace Customer   │   │     UstadPlace Pro      │   │    UstadPlace Admin     │
│      (Flutter App)      │   │  (Flutter Technician)   │   │ (Next.js Web / Flutter) │
└────────────┬────────────┘   └────────────┬────────────┘   └────────────┬────────────┘
             │                             │                             │
             └─────────────────────────────┼─────────────────────────────┘
                                           │ HTTPS / WSS (JWT Auth)
                       ┌───────────────────┴───────────────────┐
                       ▼                                       ▼
        ┌─────────────────────────────┐         ┌─────────────────────────────┐
        │      Supabase Platform      │         │    Express API Backend      │
        │  • PostgreSQL + PostGIS     │◄───────►│  • Multi-Tech Dispatch      │
        │  • Auth (Phone OTP / Admin) │         │  • Presence Heartbeat Job   │
        │  • Realtime (Chat & Quotes) │         │  • Push Notifications (FCM) │
        │  • Storage (Voice & Photos) │         │  • Zero-Online Admin Alerts │
        └─────────────────────────────┘         └─────────────────────────────┘
```

### Component Responsibilities

| Component | Technology | Primary Role in Pilot MVP |
|---|---|---|
| **Customer App** | Flutter (Android/iOS) | Category browsing (Online-only), voice-first request creation, multi-pro voice chat, quote comparison, bid confirmation, ratings. |
| **Technician App (Pro)** | Flutter (Android — direct install) | Online/Offline toggle, heartbeat ping, incoming job alerts, voice chat, structured quotation submission, job status updates. |
| **Admin Console** | Next.js Web (+ Flutter Admin if active) | Manual in-person technician registration (`D-007`), force-offline controls, live online monitor, Zero-Online alerts, dispute handling. |
| **Core Data & Realtime** | Supabase (PostgreSQL, PostGIS, Auth, Realtime, Storage) | Source of truth for users, bookings, quotations, chat history, Row-Level Security (RLS), and media storage. |
| **Orchestration API** | Node.js / Express | Business-rule orchestration: multi-technician fan-out (`D-001`), push notifications (FCM), bid-lock atomicity, and stale-presence cleanup. |
| **Marketing Website** | Next.js | Public landing page, Gulistan-e-Johar pilot info, and app download links. |

---

## 3. Core Architectural Workflows

### 3.1 Presence-Gated Visibility & Heartbeat (`D-007`)
* **Rule:** Offline technicians must never appear in Customer App queries or receive job alerts.
* **Mechanism:**
  1. Technician toggles **Online** in **UstadPlace Pro** → updates `is_online = true` and `last_heartbeat_at = NOW()`.
  2. While Online, the app sends a lightweight heartbeat every `60–120 seconds`.
  3. A scheduled server job (Express cron or Supabase `pg_cron`) marks any technician with `is_online = true` and `last_heartbeat_at < NOW() - INTERVAL '5 minutes'` as `is_online = false`.
  4. Customer App queries **only** `WHERE is_online = true AND is_verified = true AND is_suspended = false`.

### 3.2 Multi-Technician Discovery & Fan-Out (`D-001`)
* **Rule:** Multiple relevant nearby Online technicians receive the same request independently (Option B).
* **Mechanism:**
  1. Customer submits repair request (category, media/voice URL, PostGIS coordinates, address text).
  2. Express API queries PostGIS for **Online** technicians matching the category within the Gulistan-e-Johar pilot radius.
  3. **If `count > 0`:** Express creates eligibility records and sends FCM push notifications + Supabase Realtime events to all matched technicians.
  4. **If `count == 0`:** Request is flagged as `zero_online` and immediately pushes a **Zero-Online Alert** to the Admin Console so the founder can call a registered technician to go Online.

### 3.3 Private Voice Chat & Media Storage (`D-002`)
* Each `(booking_request_id, technician_id)` pair has an isolated chat thread so technicians cannot see each other's messages or quotes.
* Voice notes (compressed `.m4a` / `.aac` for low-bandwidth 3G/4G) and problem photos are uploaded to **Supabase Storage** in private buckets with signed URLs.
* Chat messages and voice-note metadata sync instantly via **Supabase Realtime**.

### 3.4 Atomic Bid Confirmation (`D-001`, `D-002`)
* Only the customer who owns the request can confirm **one** structured quotation.
* Confirmation executes inside a single **PostgreSQL RPC transaction** to prevent race conditions:
  1. Verifies request is still `open_for_quotes`.
  2. Marks selected quotation `accepted` and booking `confirmed`.
  3. Marks all other quotations on that request `closed`.
  4. Triggers FCM notifications informing other responding technicians that the job has been awarded.

### 3.5 Direct Payment Status Architecture (`D-003`)
* No payment gateway or escrow logic is invoked during customer booking.
* Booking records store `payment_method_expected` (e.g., `cash`, `jazzcash`, `easypaisa`) and `payment_status` (`unpaid`, `paid`, `partially_paid`, `disputed`, `not_confirmed`).

---

## 4. Feature Flags & Dormant Modules (Pilot MVP)

To avoid deleting potentially useful future code while keeping the pilot clean (`06_PRODUCT_SCOPE_AND_MVP_DEFINITION.md`), control postponed modules via environment/config feature flags:

| Flag Name | Pilot Value | Effect |
|---|---|---|
| `ENABLE_TECH_PASS_PAYWALL` | `false` | Disables 7-day/30-day pass checks (`D-005`). |
| `ENABLE_AI_PRICE_ESTIMATE` | `false` | Hides Gemini AI price estimation endpoints from Customer UI. |
| `ENABLE_LIVE_GPS_TRACKING` | `false` | Uses milestone statuses (`en_route`, `arrived`) instead of continuous GPS streaming. |
| `ENABLE_START_PIN` | `false` | Skips PIN verification during pilot. |
| `ENABLE_SOS_FAMILY_SHARE` | `false` | Hides emergency sharing until 24/7 support ops exist. |
| `ALLOW_TECH_SELF_SIGNUP` | `false` | Enforces manual Admin-created technician accounts (`D-007`). |

---

## 5. Infrastructure, Deployment & Environments

* **Environments:** Maintain strict separation between `staging` (for testing AI agent changes) and `production` (live Gulistan-e-Johar pilot).
* **Secrets Management:** All Supabase service keys, FCM credentials, and API keys must live exclusively in server environment variables—never hardcoded in Flutter or Next.js client bundles.
* **Observability:** Log all dispatch fan-outs, zero-online alerts, bid confirmations, and API errors in Express so field issues during the first 10–30 jobs can be diagnosed quickly.

---

## 6. Architectural Rules for AI Coding Agents

1. **Single Source of Truth:** All state transitions (bid confirmation, extra-work approval, payment status) must be validated server-side (PostgreSQL RPC or Express), never trusted solely from client apps.
2. **Respect Feature Flags:** Never re-enable postponed features (`ENABLE_TECH_PASS_PAYWALL`, etc.) without an explicit approved task.
3. **No Direct Client-to-DB Bypass on Critical Flows:** Use RLS + RPCs for all booking, quotation, and presence mutations.