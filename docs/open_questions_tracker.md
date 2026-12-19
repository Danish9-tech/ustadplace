# OPEN_QUESTIONS.md — Unresolved Decisions

Track unresolved business, UX, and operational questions here before assigning implementation tasks.

1. **Request Expiry Timer:** What exact expiry timer should apply when multiple online technicians receive a repair request (e.g., 5, 10, or 15 minutes)?
2. **In-Person Verification Checklist:** What exact items will be verified during each personal technician visit (e.g., CNIC front/back, selfie/photo, phone number, shop/reference check, skill category confirmation)?
3. **Zero-Online-Technician Handling:** When a customer opens a category where 0 technicians are currently **Online**, should the app:
   * (A) Allow them to post/schedule the request for later, OR
   * (B) Trigger an immediate Admin alert so you can personally call a registered technician to toggle Online?
4. **Monetization Experiment:** After completing the first 10–30 real pilot jobs, which revenue model will be tested first (7-day/30-day pass, lead fee, freemium, or listing fee)?
5. **Auto-Offline Timeout:** How many minutes of inactivity or lost heartbeat should automatically set a technician to **Offline** to prevent stale availability?