# Document 12 — Legal, Compliance & Policies

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Draft — Startup Legal & Policy Framework (Requires Review by a Licensed Pakistani Lawyer)  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `01_FOUNDER_VISION_AND_PRODUCT_DISCOVERY.md`, `04_BUSINESS_MODEL_AND_REVENUE_STRATEGY.md`, `10_SECURITY_AND_PRIVACY_REQUIREMENTS.md`, `11_MARKETPLACE_OPERATIONS_MANUAL.md`

---

## 1. Purpose & Legal Disclaimer

This document establishes the operational policies, user agreements, and Pakistani regulatory checklist for **UstadPlace** during its Gulistan-e-Johar pilot and future expansion.

> **Important Disclaimer:** This document is a structured business and product policy draft, not formal legal advice. Before scaling city-wide, collecting subscription/pass fees, or signing commercial partnerships, have a licensed Pakistani corporate lawyer review and finalize your Terms of Service, Privacy Policy, and company registration.

---

## 2. Business Registration & Tax Checklist (Pakistan / Sindh)

| Stage | Recommended Step | Authority |
|---|---|---|
| **Pilot Stage (Free / Pre-Revenue)** | Register as a **Sole Proprietorship** (or **Single Member Company — SMC-Pvt Ltd** if you want limited liability from day one) and obtain an **NTN**. | FBR / SECP |
| **Post-Pilot (When Monetizing)** | Register a **Private Limited (Pvt Ltd)** or **SMC-Pvt Ltd** company with a dedicated business bank account. | SECP |
| **Provincial Services Tax (Karachi)** | Verify registration thresholds and applicability for **Sindh Sales Tax on Services** once UstadPlace begins charging technicians or platform fees. | Sindh Revenue Board (SRB) |
| **Trademark Protection** | File trademark registration for the **UstadPlace** name and logo to protect brand identity. | IPO-Pakistan |

---

## 3. Marketplace Legal Positioning (Intermediary Model)

To manage liability accurately, UstadPlace operates as a **technology marketplace connecting independent service providers with customers**:

1. **Independent Technicians:** Technicians registered on **UstadPlace Pro** are **independent contractors**, not employees, agents, or subcontractors of UstadPlace.
2. **Direct Service Contract:** The repair agreement (work scope, price, and any optional warranty) is directly between the **Customer** and the **Technician** once the customer confirms a structured quotation (`D-002`).
3. **Verification Honesty:** UstadPlace represents its onboarding accurately as **in-person CNIC and basic profile verification** (`D-007`)—never promising a "100% guarantee against all future misconduct" or "police background clearance" unless such checks are actually performed.

---

## 4. Payments & SBP Regulatory Compliance (`D-003`, `D-005`)

* **Pilot Direct-Payment Rule (`D-003`):** Customers pay technicians **directly** (Cash, JazzCash, Easypaisa, or agreed method). UstadPlace does **not** collect, hold, pool, or settle customer repair funds.
* **Why This Matters:** Avoiding customer fund custody keeps UstadPlace outside Electronic Money Institution (EMI) / payment-settlement licensing requirements during the pilot.
* **Future Monetization (`D-005`):** When UstadPlace eventually collects subscription, pass, or listing fees from technicians, all digital payments must be processed through **SBP-authorized payment gateways, banks, Raast, or licensed EMIs** (e.g., JazzCash / Easypaisa merchant accounts).

---

## 5. Customer Terms of Service (Key Clauses to Include in App)

1. **Account & Accuracy:** Customers must provide a valid phone number, accurate repair address, and truthful problem description.
2. **Quotations & Extra Work (`D-002`):**
   * Voice chat is for problem discussion; the **confirmed structured quotation** is the agreed price for the stated work scope.
   * Customers are not obligated to pay for unapproved extra charges that were not submitted and approved in-app.
3. **Direct Payment (`D-003`):** Customers agree to pay the confirmed technician directly upon satisfactory completion of the agreed work.
4. **Cancellations & No-Shows:** Repeated cancellations after technician arrival or abusive behaviour may result in account suspension.
5. **Dispute Assistance:** UstadPlace provides mediation and dispute review using app records (quotations, chat logs, ratings), but does not act as an insurer of third-party repair work.
6. **Safety:** Customers must maintain a safe working environment; in any criminal or physical emergency, contact local emergency services (`15` / Police) immediately.

---

## 6. Technician Service Provider Agreement (Key Clauses)

Present a simple Urdu / English summary of these rules during in-person onboarding (`D-007`) and require in-app acceptance on first login:

1. **Identity & Honesty:** Technician confirms their CNIC, phone number, and stated skills are genuine. Sharing an account with another person results in immediate permanent ban.
2. **Presence Honesty (`D-007`):** Technician agrees to toggle **Online** only when genuinely available to respond and take nearby jobs, and toggle **Offline** when busy.
3. **Price Integrity (`D-002`):** Technician must honor the confirmed structured quotation. Any additional parts or labor discovered on-site **must** be approved by the customer in-app before proceeding.
4. **Direct Payment & Zero Pilot Fee (`D-003`, `D-005`):** Technician collects repair payment directly from the customer. Pilot access is free; UstadPlace will provide advance written notice before introducing any future paid plans.
5. **Conduct & Strikes:** Professional behaviour is mandatory. Unexcused no-shows, unapproved price hikes, or misconduct trigger the Strike & Suspension Policy (`11_MARKETPLACE_OPERATIONS_MANUAL.md`).

---

## 7. Privacy Policy Summary (Aligned with Document 10)

* **Data Collected:**
  * *Customers:* Name, phone number, pinned address/location, problem photos/voice notes, chat history, ratings.
  * *Technicians:* Name, phone number, CNIC images/number (Admin-only), profile photo, operating blocks, Online/Offline status, location **only while Online**, quotation/job history.
* **How Data Is Used:** Strictly to match nearby online technicians, facilitate voice negotiation, record quotations, resolve disputes, and maintain platform safety.
* **No Unauthorized Selling:** UstadPlace does **not** sell customer or technician phone numbers, CNICs, or personal data to third-party marketers.
* **Location Privacy (`D-007`):** Technician location is never tracked or displayed when toggled **Offline**.
* **Data Access & Deletion:** Users may contact UstadPlace Support to request account deactivation or data deletion (subject to minimal retention for active disputes or legal obligations).

---

## 8. Pre-Launch Legal Checklist

* [ ] Publish **Terms of Service** and **Privacy Policy** on your Next.js marketing website (`ustadplace.com/terms`, `ustadplace.com/privacy`) and link them inside both Flutter apps.
* [ ] Add a mandatory **"I Agree to UstadPlace Terms & Privacy Policy"** checkbox on Customer signup and Technician first login.
* [ ] Prepare a 1-page printable or digital **Technician Onboarding Consent Sheet** (English + Urdu) for your in-person visits (`D-007`).