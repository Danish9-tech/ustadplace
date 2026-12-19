# Document 01 — Founder Vision & Product Discovery

**Project:** UstadPlace  
**Version:** 1.0 (Founder Approved)  
**Status:** Locked — Baseline for Dependent Documents  
**Pilot Location:** Gulistan-e-Johar, Karachi, Pakistan  

---

## 1. Product Vision & Positioning

* **Vision:** UstadPlace is a neighbourhood-first, multi-technician home-repair marketplace where customers discover nearby online technicians, discuss the repair via voice chat, receive actual price quotations, and confirm the bid they trust—with direct customer-to-technician payment.
* **Positioning:** *Find Nearby Technicians. Discuss the Problem. Agree on the Price.*
* **Core Strategy:** Launch operationally in Gulistan-e-Johar, Karachi with real, manually verified technicians before expanding city-wide.

---

## 2. The Problem We Are Solving

### For Customers
* Struggling to find available, trustworthy, and relevant technicians nearby.
* Not knowing the actual repair price beforehand and having to guess or bargain without clarity.
* Unexpected price increases after work begins.
* Lack of accountability, written records, or support when a repair goes wrong.

### For Technicians
* Unreliable access to nearby customers who genuinely need their specific skill.
* Difficulty understanding a customer's repair issue before traveling to the site.
* Unfair commissions on other platforms cutting into their earnings.

---

## 3. Approved Marketplace Workflow

1. **Customer Creates Request:** Customer selects any repair category, describes the problem (text, photos, video, or voice note), and shares their location.
2. **Presence-Gated Discovery:** Only manually registered technicians who are currently **Online** in the matching category and nearby receive the request.
3. **Multi-Technician Response (Option B):** Multiple eligible nearby technicians can respond independently.
4. **Individual Voice Negotiation:** The customer and each responding technician communicate privately via voice chat to clarify the problem and discuss the actual price.
5. **Structured Quotation:** After the voice discussion, the technician submits a clear quotation record (labor, parts, total price, work scope, optional warranty).
6. **Customer Approval:** The customer compares received quotations and confirms **one** technician's bid. Other responding technicians are notified that the job is closed.
7. **Direct Execution & Payment:** The technician completes the agreed work. Any additional work or price increase requires explicit customer approval. The customer pays the technician **directly** (Cash, JazzCash, Easypaisa, or agreed method). UstadPlace does **not** hold or settle customer funds.
8. **Completion & Accountability:** Customer confirms job completion, leaves a rating/review, or logs a complaint/dispute.

---

## 4. Functional Requirements Baseline

| ID | Requirement | Priority |
|---|---|---|
| **FR-01** | All service categories enabled from day one; show live online count or clear status when 0 technicians are online | Must |
| **FR-02** | Manual, in-person technician registration by founder/admin + direct mobile installation of **UstadPlace Pro** | Must |
| **FR-03** | Technician Online/Offline toggle strictly controls visibility in the customer app | Must |
| **FR-04** | Customer repair request with category, description, media, and location | Must |
| **FR-05** | Multi-technician notification to eligible nearby **Online** technicians | Must |
| **FR-06** | Individual customer–technician voice chat with preserved negotiation history | Must |
| **FR-07** | Structured quotation record (labor, parts, total, work scope, optional warranty) | Must |
| **FR-08** | Customer compares quotations and confirms exactly one bid | Must |
| **FR-09** | Explicit customer approval required for any extra charge or scope change | Must |
| **FR-10** | Direct payment status tracking (`unpaid`, `paid`, `partially_paid`, `disputed`, `not_confirmed`) | Must |
| **FR-11** | Job completion confirmation, ratings, and complaint/dispute logging | Must |

---

## 5. Locked Founder Decisions Summary

| Decision Area | Approved Choice |
|---|---|
| **Customer Segment** | Broad household/general market (pilot focus: Gulistan-e-Johar) |
| **Service Categories** | **All categories included from day one** |
| **Technician Onboarding** | **Manual, in-person registration + direct mobile app installation** |
| **Availability / Visibility** | **Online-only visibility** in the customer app |
| **Discovery Model** | **Option B:** Multiple nearby technicians receive requests & respond independently |
| **Communication & Pricing** | Direct voice chat; technician quotes actual price; customer confirms bid |
| **Payment Handling** | **Direct** customer-to-technician (no platform custody) |
| **Revenue Model** | **Undecided (D-005):** Free onboarding during pilot; test monetization after real job data |