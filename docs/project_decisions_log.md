# DECISIONS.md — UstadPlace Decision Log

Every major product, business, and architectural decision is recorded here.

---

### D-001 — Technician Discovery Model
* **Decision:** Multi-technician response marketplace (**Option B**).
* **Rationale:** Allows customers to compare real quotations from multiple nearby technicians rather than being forced to negotiate with one technician at a time.
* **Status:** Approved

### D-002 — Pricing & Negotiation Model
* **Decision:** Technician-quoted pricing after problem discussion via voice chat, finalized as a structured quotation.
* **Rationale:** Customers rarely know repair prices in advance. Voice chat lets technicians diagnose accurately while structured quotations prevent post-agreement price disputes.
* **Status:** Approved

### D-003 — Payment Handling
* **Decision:** **Direct** customer-to-technician payments (Cash, JazzCash, Easypaisa, or agreed method).
* **Rationale:** Eliminates platform fund custody, settlement complexity, and early regulatory overhead during the pilot.
* **Status:** Approved

### D-004 — Customer Scope & Pilot Geography
* **Decision:** Broad household/general market long-term, operationally concentrated in **Gulistan-e-Johar, Karachi** for the initial pilot.
* **Status:** Approved

### D-005 — Revenue & Monetization Strategy
* **Decision:** **Undecided — Research First.** Pilot registration and job access are free for both customers and technicians.
* **Note:** The prepaid Zero-Commission Pass described in the original README is classified as an unvalidated hypothesis, not an approved requirement.
* **Status:** Approved (Deferred)

### D-006 — Service Categories
* **Decision:** **All service categories included from day one.**
* **Status:** Approved

### D-007 — Technician Onboarding & Visibility
* **Decision:** Both **manual in-person Admin registration** (instant verified) and **technician self-signup in UstadPlace Pro** (starting as `kyc_status = 'pending'` until Admin approves CNIC verification) are supported. Technicians **only appear in the customer app when they are verified and toggled Online**.
* **Rationale:** Keeps onboarding fast and scalable while preserving supply quality through mandatory Admin KYC approval before going Online.
* **Status:** Approved (Updated)