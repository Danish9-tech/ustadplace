# Document 11 — Marketplace Operations Manual

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Draft — Operational SOP for Gulistan-e-Johar Pilot  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `01_FOUNDER_VISION_AND_PRODUCT_DISCOVERY.md`, `05_PRODUCT_REQUIREMENTS_DOCUMENT.md`, `10_SECURITY_AND_PRIVACY_REQUIREMENTS.md`

---

## 1. Purpose of This Document

This manual defines the day-to-day **human operations** required to run UstadPlace smoothly during the Gulistan-e-Johar pilot. Because you are personally onboarding technicians (`D-007`) and monitoring early bookings, this SOP ensures consistent service quality, fast response times, and fair dispute resolution.

---

## 2. In-Person Technician Onboarding SOP (`D-007`)

Every technician joins UstadPlace through a **face-to-face visit** by the founder/operator. Follow this 10-minute checklist during every visit:

### Step 1 — Identity & Skill Verification
* [ ] Inspect original **CNIC** in person; verify the face matches the CNIC photo.
* [ ] Capture CNIC front, CNIC back, and a clear live profile photo directly into the Admin Console (`kyc-private` bucket). **Delete any temporary copies from your personal phone gallery immediately.**
* [ ] Verify active mobile number (WhatsApp + calls) and record their **shop address** or **local reference** (if independent).
* [ ] Confirm exact **service categories** (`D-006`) they are genuinely skilled in—do not add categories they cannot handle reliably.
* [ ] Confirm their primary **Gulistan-e-Johar operating blocks** (e.g., Block 14, 15, 16, 17).

### Step 2 — Direct App Installation & Setup
* [ ] Create and verify their technician account in **UstadPlace Admin** (`is_verified = true`, `is_suspended = false`).
* [ ] Install **UstadPlace Pro** directly on their Android phone.
* [ ] Log them in via Phone OTP and grant required permissions (**Notifications**, **Microphone** for voice chat, **Location** while using app).
* [ ] Disable battery optimization for **UstadPlace Pro** so incoming job notifications are not delayed by Android.

### Step 3 — 2-Minute Live Training (Before Leaving)
Demonstrate and have the technician practice these 4 actions on their own phone:
1. **Toggle Online / Offline:** Explain that customers **only** see them when they are **Online** (`D-007`). Remind them to toggle **Offline** when busy or done for the day.
2. **Voice Chat & Diagnosis:** Show how to listen to a customer's voice note, view photos, and reply with a voice note (`D-002`).
3. **Structured Quotation:** Show how to enter Labor + Parts + Scope and submit the quote (`D-002`).
4. **Direct Payment & Rules (`D-003`, `D-005`):** Confirm that pilot access is **100% free** (0% commission), customer pays them directly, and **no extra charges** may be demanded without customer approval in-app.

---

## 3. Daily Pilot Operations Routine

### Morning Check (9:00 AM – 10:00 AM)
* Open **UstadPlace Admin Live Monitor**.
* Check how many technicians are **Online** across core categories (Plumbing, Electrical, AC, Appliances, Carpentry).
* Send a brief WhatsApp reminder to 5–10 registered technicians who are still Offline: *"Assalam-o-Alaikum, please toggle Online on UstadPlace Pro if you are free for nearby Johar jobs today."*

### Live Monitoring (During Operating Hours)
* **Zero-Online Alerts:** If a customer submits a request in a category with `0` online technicians:
  1. Admin Console triggers an immediate alert.
  2. Call a registered technician in that category within **3–5 minutes**.
  3. Ask them to toggle **Online** on **UstadPlace Pro** and respond to the request.
  4. If no technician is available within 10 minutes, call/WhatsApp the customer politely with an honest update.
* **Unanswered Requests:** If an open request receives `0` responses after **5 minutes** despite online technicians, call the nearest online technician to verify they received the notification.

### Evening Review (8:00 PM – 9:00 PM)
* Review all completed jobs, ratings, and payment statuses (`paid`, `partially_paid`, `disputed`, `not_confirmed`).
* Follow up with any customer who completed their first job (using the 5-question script in `03_CUSTOMER_AND_TECHNICIAN_RESEARCH.md`).

---

## 4. Booking & Quotation Rules (Enforced by Operations)

1. **No Surprise Charges:** The confirmed structured quotation is the binding price for the agreed scope. If additional parts or work are discovered on-site, the technician **must** submit an Extra Work Request in-app and wait for customer approval.
2. **Arrival & Punctuality:** Once confirmed, the technician must update status to `en_route` and contact the customer if delayed by more than 15 minutes.
3. **Direct Payment Etiquette (`D-003`):** Customer pays the technician directly upon completion (Cash, JazzCash, or Easypaisa). Technicians must never claim UstadPlace is holding payment.

---

## 5. Cancellations & No-Show Policy

| Scenario | Operational Action |
|---|---|
| **Customer cancels before technician departs** | Booking marked `cancelled`; no penalty. |
| **Customer no-show / unreachable after technician arrives** | Admin verifies via call; log incident on customer profile. Repeat offenders (2+ no-shows) are flagged/suspended. |
| **Technician cancels after confirmation (without valid reason)** | Warning logged in Admin. 2 unexcused cancellations in 14 days → 7-day temporary suspension. |
| **Technician no-show after confirming bid** | Immediate Admin call to customer to arrange an alternative online technician; technician receives formal strike. |

---

## 6. Dispute & Complaint Resolution SOP

When a customer or technician logs a dispute (`price`, `quality`, `payment`, `no_show`):

1. **Acknowledge Fast:** Contact the reporting party within **2 hours** (or immediately if urgent/safety-related).
2. **Review Evidence in Admin:** Inspect the **structured quotation**, **extra-work approval logs**, **voice chat history**, and **completion photos**.
3. **Speak to Both Sides:** Call both the customer and the technician to hear their version before deciding.
4. **Resolution Rules:**
   * **Unapproved Price Hike:** If the technician demanded more than the confirmed quotation without in-app extra-work approval, side with the customer and issue a formal strike to the technician.
   * **Work Quality Issue:** Coordinate with the technician to return and fix the fault at no extra labor cost if it falls within the agreed scope.
   * **Payment Dispute:** If a technician reports `paid` but the customer disputes it (or vice versa), mark `disputed` in Admin until verified via receipt/JazzCash screenshot or mutual confirmation.
5. **Log Outcome:** Record final `admin_notes` and mark dispute `resolved`.

---

## 7. Technician Strike & Suspension Policy

* **Strike 1 (Warning):** Minor lateness, forgetting to toggle Offline repeatedly, or minor communication issue.
* **Strike 2 (7-Day Suspension):** Unexcused cancellation after confirmation, demanding unapproved extra charges, or confirmed poor conduct.
* **Immediate Permanent Ban:** Fraud, theft, harassment, safety threat, or sharing fake identity/CNIC details. Force-offline and set `is_suspended = true` immediately in Admin Console.