# AGENT_RULES.md — Rules for Antigravity & AI Coding Agents

All AI coding agents working on the UstadPlace repository must follow these rules strictly.

## 1. Forbidden Autonomous Actions
Agents **MUST NOT** independently:
* Invent or enforce new business models (e.g., do not force paid subscription passes before approval).
* Remove or bypass manual admin-assisted technician registration.
* Show **Offline** technicians in the customer discovery feed.
* Modify Supabase RLS policies, RPCs, authentication flows, or database schema without explicit task approval.
* Redesign UI/UX screens without approved documentation.
* Declare a task complete without testing against acceptance criteria.

## 2. Protected Core Workflows
Every change must preserve:
1. All-category support with **Online-only** technician visibility.
2. **Option B** multi-technician request notification and independent responses.
3. Individual customer–technician voice chat and preserved negotiation history.
4. Structured quotation records with customer-only bid acceptance.
5. Direct customer-to-technician payment status tracking (no platform custody).

## 3. Required Task Format
Before implementing any code change, every task must specify:
1. **Objective**
2. **Background / Decision Reference** (e.g., `D-007`)
3. **Required Behaviour**
4. **Files / Modules Affected**
5. **Forbidden Changes**
6. **Acceptance Criteria**
7. **Verification / Testing Steps**