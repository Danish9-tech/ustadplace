# Document 07 — UX Research & Design System (Modern Edition)

**Project:** UstadPlace  
**Version:** 2.0 (Modern UI/UX Upgrade)  
**Status:** Draft — Modern Design System Baseline  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `05_PRODUCT_REQUIREMENTS_DOCUMENT.md`, `06_PRODUCT_SCOPE_AND_MVP_DEFINITION.md`, `DECISIONS.md` (`D-001` through `D-007`)

---

## 1. Modern Design Philosophy

UstadPlace should look and feel like a **flagship, high-trust 2026 consumer app** (on par with Careem, Airbnb, and Uber)—not a generic or basic utility app. Even though the underlying workflows are focused and fast, the visual presentation must communicate **trust, speed, and modern polish**.

### Core UX Pillars
1. **Live & Effortless (`D-007`):** Real-time presence indicators (pulsing emerald dots, live "Pros Online Nearby" pills) make the marketplace feel alive the moment the app opens.
2. **Voice-First with Modern Feedback (`D-002`):** Replace plain record buttons with interactive **live audio waveforms**, smooth press-and-hold bottom sheets, and inline audio players inside chat and request cards.
3. **Bento & Card-Driven Hierarchy:** Clean, airy spacing, rounded geometry (`16px–24px`), subtle `1px` borders, and soft frosted-glass overlays (glassmorphism) on map headers and floating action bars.
4. **Zero-Friction Clarity (`D-002`, `D-003`):** Structured quotations use crisp tabular numerals (`PKR 2,500`) and clear visual separation so prices feel transparent and trustworthy.
5. **Bilingual-Friendly Modernity:** Clean English UI paired with optional Urdu / Roman Urdu microcopy that fits naturally inside modern pills and badges without cluttering the layout.

---

## 2. Modern Visual Design System (Tokens)

### 2.1 Color Palette (High-Trust Modern)
Designed for crisp daylight readability in Karachi with a refined, contemporary aesthetic:

| Role | Token | Hex | Usage |
|---|---|---|---|
| **Primary Brand** | `brand-ink` | `#0F172A` (Deep Midnight Slate) | Primary CTAs, headings, high-trust contrast |
| **Brand Accent** | `brand-teal` | `#0D9488` (Modern Electric Teal) | Active tabs, voice waveforms, key highlights |
| **Live / Online** | `status-online` | `#10B981` (Vibrant Emerald) | Pulsing Online dot, verified badges, confirmed bid |
| **Online Soft Bg** | `status-online-bg` | `#ECFDF5` | Soft pill backgrounds for `4 Online` badges |
| **Quote / Pending** | `status-amber` | `#F59E0B` (Warm Amber) | Pending quotes, extra-work approval banners |
| **Offline / Muted** | `status-offline` | `#64748B` (Cool Slate) | Offline toggle state, closed/expired requests |
| **Dispute / Alert** | `status-danger` | `#EF4444` (Crisp Coral Red) | Complaints, payment disputes, zero-online alerts |
| **App Canvas** | `surface-bg` | `#F8FAFC` (Porcelain Tint) | Main screen background |
| **Card Surface** | `surface-card` | `#FFFFFF` (Pure White) | Bento cards, quote cards, bottom sheets |
| **Subtle Border** | `border-hairline` | `#E2E8F0` | Crisp `1px` card borders (preferred over heavy shadows) |

### 2.2 Typography & Numerals
* **Primary Font:** `Plus Jakarta Sans` (headings/UI) or `Inter` (body) — geometric, modern, and sharp on Android/iOS.
* **Urdu Support:** `Noto Sans Arabic` or `Noto Nastaliq Urdu` for Urdu script labels.
* **Tabular Numerals (`fontFeatureSettings: 'tnum'`):** Mandatory for all `PKR` prices, timers, and ratings so numbers align cleanly in quotation cards.
* **Type Scale:**
  * Screen Title: `24px / Bold / -0.5 tracking`
  * Section Header: `18px / SemiBold`
  * Card Title / Price Total: `16px–20px / Bold`
  * Body / Scope Text: `14px / Regular / 1.5 line-height`
  * Micro-badges (`4 Online`, `Verified`): `12px / SemiBold`

### 2.3 Geometry, Elevation & Motion
* **Spacing Grid:** Strict `4px` / `8px` spacing system (`16px` screen padding, `12px–16px` card gaps).
* **Border Radii:**
  * Cards & Quote Sheets: `20px`
  * Buttons & Inputs: `14px`
  * Status Pills & Online Badges: `999px` (full pill)
  * Bottom Sheets: `28px` top corners
* **Elevation & Glass:** Use `1px` `#E2E8F0` borders + ultra-soft ambient shadows (`0 8px 24px rgba(15, 23, 42, 0.06)`). Apply `backdrop-filter: blur(12px)` on floating map bars and bottom navigation.
* **Micro-Interactions (Flutter):**
  * Subtle pulsing ring animation around the green dot on **Online** technicians.
  * Animated live sound-wave bars during voice recording and playback.
  * Smooth spring-physics bottom sheets (`DraggableScrollableSheet`) for request creation and quotation review.
  * Light haptic feedback (`HapticFeedback.lightImpact()`) on Online/Offline toggle and Bid Confirmation.

---

## 3. Modern Screen Architecture

### 3.1 UstadPlace Customer App

#### 1. Home Screen (Live Neighbourhood Hub)
* **Top Location Bar:** Floating pill showing `Gulistan-e-Johar, Block 15 ▾` + live neighbourhood pulse badge (`18 Pros Online Now`).
* **Smart Search Pill:** Rounded search bar (*"What needs fixing? Plumber, AC, Electrician..."*).
* **Modern Bento Category Grid (`D-006`, `D-007`):**
  * All categories displayed as sleek white cards with custom duotone icons.
  * Top-right corner of each card shows a **live pulsing green pill** (e.g., `● 4 Online`) or a subtle grey pill (`0 Online`).
  * Categories with active online pros naturally stand out without hiding other categories.

#### 2. Voice-First Request Composer (Bottom Sheet)
* Opens smoothly as a modern rounded bottom sheet over the map.
* **Centerpiece Voice Recorder:** Large, tactile teal microphone button with animated circular ripple + live waveform bars while recording (*"Hold to explain your problem in Urdu or English"*).
* **Media Strip:** Horizontal scrollable photo/video thumbnails with `+ Add Photo` card.
* **Location Card:** Compact map preview with editable Block / Street / Flat details.
* **Primary CTA:** Full-width Midnight Slate button — **Find Online Technicians**.

#### 3. Multi-Technician Responses & Quote Comparison (`D-001`, `D-002`)
* **Live Status Header:** Animated radar/pulse header showing *"3 Online Technicians Responded"*.
* **Modern Pro Cards:** Each responding technician appears as a clean card with:
  * Avatar + **Verified** emerald checkmark + star rating pill (`★ 4.9`).
  * Latest voice note preview (playable inline with waveform) or unread message badge.
  * Dual action bar: **Voice Chat** (outlined pill) + **View Quote** (filled primary pill when quote is sent).

#### 4. Structured Quotation Bottom Sheet (`D-002`)
* Clean fintech-style receipt card:
  * Header: Technician avatar, category, and **Agreed Scope** summary.
  * Itemized Breakdown: `Labor` · `Parts / Materials` · `Additional` · Divider · **Total (`PKR 2,000`)**.
  * Optional Warranty tag (only shown if technician specified one).
  * Direct Payment info chip: *"Pay directly to technician after work (Cash / JazzCash / Easypaisa)"* (`D-003`).
  * Primary CTA: **Confirm Bid & Book Ustad**.

#### 5. Active Job & Completion Screen
* **Modern Horizontal Progress Stepper:** `Confirmed` → `En Route` → `In Progress` → `Completed`.
* **Pinned Quotation Summary:** Collapsible card showing the locked price.
* **Extra Work Approval Modal:** If technician requests an add-on, an amber highlight card slides in with itemized cost and **Approve / Decline** buttons.
* **Completion & Rating Sheet:** Clean 5-star tap selector, quick-tag feedback chips (*"On Time"*, *"Fair Price"*, *"Clean Work"*), and a discreet **Report an Issue** link.

---

### 3.2 UstadPlace Pro (Technician App — Modern Driver-Cockpit Style)

Designed to feel as sharp and effortless as the **Uber / Careem Captain** app:

#### 1. Pro Home Cockpit (`D-007`)
* **Top Live Status Bar:** Shows technician's verified badge, category tags, and today's completed jobs count.
* **Hero Online / Offline Switch:** A sleek, high-contrast pill toggle (or slide-to-go-online bar) anchored prominently:
  * **ONLINE:** Vibrant Emerald glow with subtle animated radar pulse — *"You are Online • Visible to nearby customers"*.
  * **OFFLINE:** Calm Cool Slate — *"You are Offline • Hidden from customers"*.
* **Live Incoming Requests Feed:** Clean stacked cards with category tag, distance/block (e.g., *Block 14 • 1.2 km*), photo preview, and inline **Play Voice Note** button.

#### 2. Voice Chat + One-Tap Quotation Drawer
* Modern WhatsApp-grade chat interface with crisp audio waveform bubbles and photo zoom.
* Sticky floating action bar at top: **Send Price Quote (Qeemat Bhejein)**.
* Tapping it opens a fast numeric-keypad bottom sheet for Labor, Parts, Additional, auto-calculated Total, and 1-line Scope.

#### 3. Active Job Cockpit
* Customer location card with one-tap **Navigate / Call / Voice Chat** pills.
* Locked quotation total displayed clearly in bold tabular numerals.
* Bottom docked **Primary Action Bar** that smoothly advances the job (`Start Travel` → `Arrived` → `Start Work` → `Complete Job`), plus a clean secondary pill for **Request Extra Work**.

---

## 4. Bilingual Microcopy Table

| UI Element | English | Urdu / Roman Urdu Companion |
|---|---|---|
| Pro Online State | **Online — Ready for Jobs** | **Online (Kaam ke liye tayyar)** |
| Pro Offline State | **Offline — Hidden** | **Offline (Band)** |
| Voice Recorder | **Hold to Explain Problem** | **Bol kar masla batayein** |
| Submit Quote CTA | **Send Price Quote** | **Qeemat bhejein** |
| Confirm Bid CTA | **Confirm This Bid** | **Ustad confirm karein** |
| Direct Pay Notice | **Pay Technician Directly** | **Ustad ko seedha payment karein** |
| Extra Charge Rule | **Customer Approval Required** | **Extra kharch ke liye manzoori zaroori hai** |

---

## 5. Strict UI/UX Rules for Antigravity & Coding Agents

1. **No Legacy / Basic Widgets:** Replace default unstyled Material/Flutter widgets with the modern tokens above (`20px` card radii, `1px` `#E2E8F0` borders, `Plus Jakarta Sans`/`Inter`, tabular numerals, and bottom-sheet flows).
2. **No Pilot Clutter (`D-005`):** Do not render locked subscription banners, paywall modals, or disabled AI widgets in the Pilot MVP.
3. **Consistent Online-Only Visuals (`D-007`):** Always use the pulsing emerald pill for live online counts and never display Offline technicians in customer feeds.
4. **Touch Ergonomics:** Maintain minimum `48dp` tap targets and generous padding so the modern UI stays effortless to use outdoors.