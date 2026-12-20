# Document 05 — Product Requirements Document (PRD)

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Draft — Aligned with Approved Decisions (`D-001` through `D-007`)  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `01_FOUNDER_VISION_AND_PRODUCT_DISCOVERY.md` through `04_BUSINESS_MODEL_AND_REVENUE_STRATEGY.md`

---

## 1. Purpose of This Document

This PRD defines **what** UstadPlace must do across its three applications (**UstadPlace Customer**, **UstadPlace Pro**, and **UstadPlace Admin**) to deliver the approved marketplace workflow. Every requirement below serves as the single source of truth for auditing your existing codebase and directing AI coding agents (`AGENT_RULES.md`).

---

## 2. Core System Actors

1. **Customer:** Homeowner, tenant, landlord, or local business requesting a repair.
2. **Technician (Pro):** Manually registered, in-person verified service provider using **UstadPlace Pro**.
3. **Admin / Operator:** Founder/operations team managing manual technician registration, monitoring live jobs, handling zero-online alerts, and resolving disputes.

---

## 3. Core Product Workflows & Requirements

### 3.1 UstadPlace Customer App

#### A. Account & Location
* **CUS-01 (Registration & Login):** Customer registers/logs in using phone number verification (OTP).
* **CUS-02 (Location Selection):** Customer pins their repair address on a map and adds human-readable details (Block, Street, Flat/House number, nearest landmark).

#### B. All-Category Discovery & Request Creation (`D-006`, `D-007`)
* **CUS-03 (All Categories Enabled):** All supported repair categories are visible from day one.
* **CUS-04 (Online-Only Visibility):** Each category displays only currently **Online** technicians (or live online count). Offline technicians must **never** appear in customer discovery.
* **CUS-05 (Zero-Online Handling):** If a category has `0` online technicians, the app clearly informs the customer and either allows posting a request that triggers an immediate **Admin Alert** or lets them request a callback.
* **CUS-06 (Problem Submission):** Customer submits a repair request containing:
  * Service category
  * Problem description (text and/or **voice note**)
  * Photos or short video (optional but encouraged)
  * Confirmed address/location

#### C. Multi-Technician Voice Negotiation & Bidding (`D-001`, `D-002`)
* **CUS-07 (Receiving Responses):** Multiple eligible nearby **Online** technicians can respond to the request independently.
* **CUS-08 (Individual Voice Chat):** Customer has a separate, private voice/text chat thread with each responding technician. Full voice and message history is preserved per booking.
* **CUS-09 (Viewing Structured Quotations):** Customer views each technician's structured quotation side by side (Technician name, rating, verified badge, Labor charge, Parts/materials, Additional charges, Total price, Work scope, Optional warranty).
* **CUS-10 (Bid Confirmation):** Customer confirms **exactly one** quotation. Upon confirmation:
  * The booking transitions to `confirmed`.
  * All other responding technicians are automatically notified that the request is closed.

#### D. Execution, Direct Payment & Completion (`D-003`)
* **CUS-11 (Scope / Price Change Approval):** If a technician requests additional work or a price increase during the repair, the customer must explicitly **Approve** or **Reject** the change in-app before extra charges apply.
* **CUS-12 (Direct Payment Notice):** App clearly displays the agreed quotation total and states that payment is made **directly** to the technician (Cash, JazzCash, Easypaisa, or agreed method).
* **CUS-13 (Completion, Rating & Dispute):** After repair, customer confirms job completion, submits a star rating/review, or logs a payment/quality complaint.

---

### 3.2 UstadPlace Pro (Technician App)

#### A. Manual Onboarding & Presence (`D-007`)
* **PRO-01 (Dual Onboarding — Admin Registration & Self-Signup):** Both in-person Admin registration (instant verified) and technician self-signup in **UstadPlace Pro** (`kyc_status = 'pending'`, `is_online = false` until Admin approves CNIC verification) are supported.
* **PRO-02 (Online / Offline Toggle):** Prominent, simple one-tap **Online / Offline** switch on the home screen.
  * When **Online:** Technician's profile and availability are active in the customer app and eligible for nearby job alerts.
  * When **Offline:** Technician is hidden from customers and receives no new job alerts.
* **PRO-03 (Stale-Online Protection):** App sends periodic heartbeat while Online; if connectivity drops for a configured timeout, backend automatically marks the technician **Offline**.

#### B. Receiving Requests & Voice Negotiation (`D-001`, `D-002`)
* **PRO-04 (Job Request Alerts):** Online technicians in the matching category and pilot radius receive push/in-app alerts with problem details, photos, voice note, and approximate area.
* **PRO-05 (Voice Chat):** Technician can open an individual voice/text chat with the customer to ask diagnostic questions and discuss actual repair costs.
* **PRO-06 (Structured Quotation Submission):** Technician submits a structured quotation containing:
  * Labor charge (PKR)
  * Parts / materials estimate (PKR)
  * Additional charges (PKR, default `0`)
  * Total quotation (auto-calculated)
  * Short work scope description
  * Optional warranty terms (only if offered)

#### C. Job Execution & Payment Reporting (`D-003`)
* **PRO-07 (Job Status Updates):** Confirmed technician updates job status: `en_route` → `arrived` → `in_progress` → `completed`.
* **PRO-08 (Extra Work Request):** Technician can submit an itemized add-on request if unexpected parts/work are discovered; cannot finalize without customer approval.
* **PRO-09 (Payment Status Reporting):** Technician marks direct payment received (`paid`, `partially_paid`, `unpaid`). *Business rule: Technician report alone does not override a customer dispute.*

---

### 3.3 UstadPlace Admin Console

* **ADM-01 (Manual Technician Registration):** Admin creates and activates technician profiles with full details (name, phone, CNIC verification record, photo, service categories, operating area/blocks, notes).
* **ADM-02 (Technician Control):** Admin can verify, suspend, deactivate, or force-offline any technician.
* **ADM-03 (Live Operations Monitor):** Real-time dashboard showing:
  * Currently **Online** technicians by category and area
  * Active customer requests and response counts
  * **Zero-Online Alerts** (requests in categories with 0 online pros so Admin can call a registered technician)
* **ADM-04 (Booking & Quotation Audit):** Admin can view any booking's structured quotation, voice/chat log metadata, status timeline, and payment status (`unpaid`, `paid`, `partially_paid`, `disputed`, `not_confirmed`).
* **ADM-05 (Dispute & Complaint Resolution):** Queue for handling customer/technician complaints, price disputes, or no-shows, with resolution notes.

---

## 4. Booking Lifecycle State Machine

```text
[created] ──> [open_for_quotes] ──> [confirmed] ──> [en_route] ──> [in_progress] ──> [completed]
                     │                   │                                                │
                     ├──> [expired]      └──> [cancelled]                                 └──> [disputed]
                     └──> [cancelled]
```

---

## 5. Non-Functional Requirements

1. **Voice & Low-Bandwidth Reliability:** Voice notes and chat must work reliably on 3G/4G mobile networks common in Karachi.
2. **Simple, Bilingual-Ready UI:** Labels and core actions (Online/Offline, Send Quote, Confirm Bid) must be clear and easy to understand for technicians who prefer Urdu / Roman Urdu over complex English forms.
3. **Zero Upfront Paywall (`D-005`):** No subscription pass paywall may block technician onboarding or job reception during the pilot.
4. **Privacy & Security:** CNIC images and personal documents stored securely with strict admin-only access; technician GPS must **not** be tracked or displayed while Offline.

---

## 6. Acceptance Criteria (Launch Gate)

The product satisfies this PRD when a real end-to-end test in Gulistan-e-Johar passes all 7 checks:
1. Admin registers a technician manually and installs **UstadPlace Pro**.
2. Technician toggles **Offline** → not visible in Customer App; toggles **Online** → visible in Customer App.
3. Customer submits a repair request with a photo/voice note → multiple Online technicians receive it.
4. Customer and technician exchange voice messages and technician submits a structured quotation.
5. Customer confirms one quotation → other technicians are notified the job is closed.
6. Technician completes job and customer pays **directly**; payment status is recorded.
7. Customer submits a rating (and complaint flow is verified in Admin Console).