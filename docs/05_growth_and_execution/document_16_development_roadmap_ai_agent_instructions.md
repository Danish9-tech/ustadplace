# Document 16 — Development Roadmap & AI Agent Instructions

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Active — Execution Playbook for Antigravity & Coding Agents  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** All Blueprint Documents (`01` through `15`) and `docs/AGENT_RULES.md`

---

## 1. Purpose of This Document

This document turns your entire 16-document blueprint into **ordered, ready-to-assign development milestones and strict AI agent instructions**. From this point forward, Antigravity (or any other coding agent) must **never** make independent product decisions—it executes only one approved task at a time from this roadmap.

---

## 2. Mandatory Pre-Task Prompt for AI Coding Agents

Copy and paste this header at the start of **every** prompt you give to Antigravity or any coding agent:

```text
BEFORE WRITING ANY CODE:
1. Read `docs/AGENT_RULES.md` and `docs/DECISIONS.md`.
2. Read the specific blueprint document(s) referenced in this task.
3. Confirm you will NOT modify unrelated modules, enable postponed feature flags, or alter Supabase RLS/auth policies without explicit instruction.
4. Execute ONLY the single task below and provide verification steps against the Acceptance Criteria.
```

---

## 3. Execution Milestones (Pilot Launch Path)

### Milestone M1 — Codebase Audit & Feature-Flag Freeze (Days 1–2)
**Goal:** Inspect the existing running repository and disable anything that conflicts with Pilot MVP (`Document 06`).

* **Task M1.1 — Repository & Feature-Flag Audit**
  * **Objective:** Map existing screens, API routes, and Supabase tables against `Document 06` and `Document 09`.
  * **Required Behaviour:** Set `ENABLE_TECH_PASS_PAYWALL = false`, `ENABLE_AI_PRICE_ESTIMATE = false`, `ENABLE_LIVE_GPS_TRACKING = false`, `ENABLE_START_PIN = false`, `ENABLE_SOS_FAMILY_SHARE = false`, and `ALLOW_TECH_SELF_SIGNUP = false`.
  * **Forbidden Changes:** Do not delete database tables or rewrite working auth/storage modules.
  * **Acceptance Criteria:** Technicians can log in and go Online with zero paywall prompts; postponed UI widgets are cleanly hidden.

### Milestone M2 — Presence-Gated Supply & Security Lock (Days 3–4)
**Goal:** Enforce Online-only visibility (`D-007`) and pre-launch security (`Document 10`).

* **Task M2.1 — Online-Only Visibility & Heartbeat Cleanup**
  * **Objective:** Ensure Offline technicians never appear in Customer App queries and stale Online sessions auto-expire after 5 minutes (`Document 08`, `Document 09`).
  * **Acceptance Criteria:** Passes **TC-01** and **TC-02** (`Document 13`).
* **Task M2.2 — RLS, CNIC Isolation & Address Masking**
  * **Objective:** Lock `kyc-private` bucket to Admin-only, mask exact customer flat/house address until bid confirmation, and isolate technician chat/quotation threads (`Document 10`).
  * **Acceptance Criteria:** Passes **TC-10** and all 8 items in the **Pre-Launch Security Audit Checklist** (`Document 10`).

### Milestone M3 — Core Multi-Tech Voice & Quotation Loop (Days 5–7)
**Goal:** Guarantee the end-to-end booking workflow (`D-001`, `D-002`, `D-003`).

* **Task M3.1 — Multi-Technician Fan-Out & Zero-Online Admin Alert**
  * **Objective:** Broadcast requests to all matching nearby **Online** technicians; trigger immediate Admin Alert when `0` technicians are Online.
  * **Acceptance Criteria:** Passes **TC-03** and **TC-04** (`Document 13`).
* **Task M3.2 — Isolated Voice Chat, Structured Quotation & Atomic Bid Lock**
  * **Objective:** Verify private per-technician voice threads, structured quotation submission, atomic `confirm_quotation` RPC, and automatic closure notifications to non-selected technicians.
  * **Acceptance Criteria:** Passes **TC-05** and **TC-06** (`Document 13`).
* **Task M3.3 — Extra Work Approval, Direct Payment Status & Disputes**
  * **Objective:** Verify in-app extra-work approval modal, direct payment wording/statuses (`unpaid`, `paid`, `partially_paid`, `disputed`, `not_confirmed`), ratings, and Admin dispute view.
  * **Acceptance Criteria:** Passes **TC-07**, **TC-08**, and **TC-09** (`Document 13`).

### Milestone M4 — Modern UI/UX Polish (Days 8–10)
**Goal:** Apply the modern 2026 design tokens (`Document 07 v2.0`) to high-impact screens without breaking backend logic.

* **Task M4.1 — Customer App Modern Polish**
  * **Objective:** Upgrade Home Bento Category Grid (live pulsing emerald `● Online` pills), Voice-First Request Bottom Sheet (waveform bars), and Fintech-Style Structured Quotation Sheet.
  * **Forbidden Changes:** Do not alter API payloads or RPC contracts.
* **Task M4.2 — UstadPlace Pro Cockpit Polish**
  * **Objective:** Upgrade Pro Home Cockpit (hero Online/Offline switch, clean incoming request cards with inline voice playback) and sticky **Send Price Quote** bar.

### Milestone M5 — Staging Sign-Off & Gulistan-e-Johar Pilot Launch (Days 11–30)
**Goal:** Pass all 10 QA test cases on real Android phones, onboard 15–20 technicians in person (`Document 11`), complete 3–5 dry-run bookings, and achieve your first **10–30 real completed jobs** (`Document 14`).

---

## 4. Release Gates (Definition of Done)

No code may be merged to `main` or deployed to `production` unless:
1. It maps to a specific Task ID (e.g., `M2.1`).
2. It passes all listed Acceptance Criteria on **staging**.
3. `docs/CHANGELOG.md` is updated with what changed.
4. Any new business decision is logged in `docs/DECISIONS.md`.