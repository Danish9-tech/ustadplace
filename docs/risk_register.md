# RISK_REGISTER.md — Business & Technical Risks

| ID | Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|---|
| **R-01** | **Empty Categories:** Customer requests a trade with 0 online technicians | High | High | Show live online technician count per category; send zero-online requests as Admin alerts so you can contact a registered pro. |
| **R-02** | **Stale Online Status:** Phone loses internet/battery while set to Online, showing unavailable techs | High | Medium | Implement server-side heartbeat timeout to auto-toggle inactive technicians Offline. |
| **R-03** | **Verbal Price Disputes:** Customer and technician disagree on what was agreed in voice chat | High | Medium | Require a structured quotation record (labor, parts, total, scope) confirmed by the customer before work begins. |
| **R-04** | **Platform Bypass:** Technicians and customers deal off-app on future jobs | Medium | Medium | Keep pilot zero-commission, lightweight, and incentivize staying on-app via verified work history and ratings. |
| **R-05** | **Uncontrolled AI Agent Edits:** Coding agents alter database schemas, auth, or business logic | High | Medium | Strictly enforce `AGENT_RULES.md` on every development task. |