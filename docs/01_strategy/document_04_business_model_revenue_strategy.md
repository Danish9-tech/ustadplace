# Document 04 — Business Model & Revenue Strategy

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Draft — Revenue Model Deferred Until Pilot Validation (`D-005`)  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `01_FOUNDER_VISION_AND_PRODUCT_DISCOVERY.md`, `02_MARKET_RESEARCH_AND_COMPETITOR_ANALYSIS.md`, `03_CUSTOMER_AND_TECHNICIAN_RESEARCH.md`

---

## 1. Purpose of This Document

This document defines how UstadPlace creates value, how money flows during the pilot, which monetization models will be evaluated after initial traction, and what unit-economics data must be collected before charging technicians.

**Core Rule (`D-005`):** Do **not** force technicians to pay upfront before UstadPlace proves it can deliver consistent, real local jobs.

---

## 2. Pilot Operating & Payment Model (Active Now)

| Dimension | Pilot Policy |
|---|---|
| **Customer Registration & Requests** | 100% Free |
| **Technician Registration & App Install** | 100% Free (manual in-person onboarding per `D-007`) |
| **Job Commission** | 0% during pilot |
| **Repair Payment Flow (`D-003`)** | **Direct** customer-to-technician (Cash, JazzCash, Easypaisa, or agreed method) |
| **Platform Fund Custody** | None — UstadPlace does not collect, hold, or settle customer repair payments |

---

## 3. Candidate Revenue Models to Test Post-Pilot

Because UstadPlace uses **direct payments (`D-003`)**, charging a percentage commission on every cash job is hard to enforce without heavy policing. Therefore, post-pilot monetization should prioritize models compatible with direct payments:

| Model | How It Works | Pros | Cons / Risks | Compatibility with Direct Pay (`D-003`) |
|---|---|---|---|---|
| **A. Time-Based Access Pass (Hypothesis from README)** | Technicians buy a 7-day or 30-day pass to receive/bid on jobs (0% commission). | Predictable revenue; technicians keep 100% of repair earnings. | Technicians churn fast if they buy a pass and get 0 jobs. | **High** |
| **B. Freemium + Paid Visibility** | Free basic access; paid tier unlocks priority alerts, featured badge, or extra categories. | Zero friction to join; technicians only pay when they see value. | Needs enough job volume to make priority valuable. | **High** |
| **C. Pay-Per-Lead / Confirmed Bid Fee** | Technician pays a small prepaid credit only when a customer confirms their bid. | Directly tied to real work; fair to part-time technicians. | Requires prepaid credit wallet & refund rules for no-show customers. | **Medium** |
| **D. Job Commission (%)** | Platform takes 10–15% of each completed job. | Scales with job size. | Easy to bypass with cash payments; technicians inflate quotes. | **Low** |

**Recommended Testing Path:** Start **100% Free** during the pilot → once technicians consistently complete jobs, test **Model B (Freemium)** or **Model A (Access Pass with a minimum-job guarantee)**.

---

## 4. Pilot Unit Economics to Track

Do not guess financial projections yet. During the first **30–50 pilot jobs** in Gulistan-e-Johar, record these exact numbers in a simple spreadsheet:

1. **Technician Onboarding Cost:** Time + fuel/transport cost per manually registered technician (`D-007`).
2. **Customer Acquisition Cost (CAC):** Marketing spend (WhatsApp/Facebook/flyers) divided by first-time customers who complete a job.
3. **Average Job Value (PKR):** Average confirmed quotation amount per category.
4. **Match Rate (%):** Percentage of customer requests that receive at least 1 quote from an **Online** technician.
5. **Completion Rate (%):** Percentage of confirmed bids that result in a completed, paid repair.
6. **Jobs per Active Technician / Week:** The key metric that determines whether a technician will pay for a pass or premium tier.
7. **Monthly Fixed Tech Cost:** Hosting, Supabase, domain, SMS/OTP, and AI/voice API costs.

---

## 5. Monetization Readiness Gate

UstadPlace should **only** activate paid technician plans when all four conditions are met in Gulistan-e-Johar:

* [ ] At least **30 completed real jobs** with verified customer ratings.
* [ ] Active online technicians receive an average of **3+ genuine job opportunities per week**.
* [ ] Match rate for core categories is consistently **> 70%**.
* [ ] At least **5–10 active technicians** confirm in interviews what price (e.g., PKR 500–1,500/month or per-pass) they are willing to pay.

---

## 6. Payment Collection Note (Future Monetization)

When UstadPlace eventually collects subscription/pass fees from technicians:
* Use authorized Pakistani payment rails (JazzCash, Easypaisa, Raast, or an SBP-authorized payment gateway/EMI) rather than building an unregulated wallet.
* Keep customer repair payments strictly **Direct (`D-003`)** unless a separate legal and compliance decision (`Document 12`) approves platform-managed settlements.