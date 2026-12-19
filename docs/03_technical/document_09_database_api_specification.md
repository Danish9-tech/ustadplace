# Document 09 — Database & API Specification

**Project:** UstadPlace  
**Version:** 1.0  
**Status:** Draft — Aligned with Pilot MVP & Locked Decisions (`D-001` through `D-007`)  
**Pilot Market:** Gulistan-e-Johar, Karachi, Pakistan  
**Depends On:** `05_PRODUCT_REQUIREMENTS_DOCUMENT.md`, `08_SYSTEM_ARCHITECTURE_DOCUMENT.md`

---

## 1. Purpose of This Document

This document specifies the **PostgreSQL + PostGIS database schema**, **Row-Level Security (RLS)** rules, **atomic RPCs**, **Storage buckets**, and **Express API endpoints** required to run UstadPlace cleanly. Use this as the reference when auditing your existing Supabase schema and instructing AI coding agents (`AGENT_RULES.md`).

---

## 2. Entity Relationship Overview

```text
profiles (customers, technicians, admins)
  ├── technician_profiles (1:1 for pros — online status, heartbeat, CNIC, PostGIS location)
  │     └── technician_categories (M:N with service_categories)
  │
  └── booking_requests (1:N from customer)
        ├── chat_threads (1 per [booking_request, technician] — isolated private voice chat)
        │     └── chat_messages (text, voice_note_url, image_url)
        ├── quotations (structured price proposals per [booking_request, technician])
        ├── extra_work_requests (add-on charges requiring customer approval)
        ├── ratings_reviews (1 per completed booking)
        └── disputes (complaints / payment disputes)
```

---

## 3. Core Database Schema (Supabase PostgreSQL + PostGIS)

### 3.1 `profiles`
| Column | Type | Notes |
|---|---|---|
| `id` | `uuid` (PK, FK `auth.users.id`) | Unique user ID |
| `role` | `text` | `'customer'`, `'technician'`, `'admin'` |
| `full_name` | `text` | Display name |
| `phone` | `text` (UNIQUE) | Verified phone number |
| `avatar_url` | `text` | Optional profile photo |
| `fcm_token` | `text` | Push notification token |
| `created_at` | `timestamptz` | Default `NOW()` |

### 3.2 `technician_profiles` (`D-007`)
| Column | Type | Notes |
|---|---|---|
| `user_id` | `uuid` (PK, FK `profiles.id`) | Links to `profiles` |
| `is_verified` | `boolean` | Set `true` only by Admin after in-person onboarding |
| `is_suspended` | `boolean` | Default `false` |
| `is_online` | `boolean` | Default `false`; controls customer-app visibility |
| `last_heartbeat_at` | `timestamptz` | Updated every 60–120s while Online |
| `location` | `geography(Point, 4326)` | Pilot operating point (never updated/exposed while Offline) |
| `operating_blocks` | `text[]` | e.g., `['Block 14', 'Block 15', 'Block 16']` |
| `cnic_number` | `text` | Admin-only visibility |
| `cnic_front_path` | `text` | Private storage path (Admin-only) |
| `cnic_back_path` | `text` | Private storage path (Admin-only) |
| `onboarded_by` | `uuid` (FK `profiles.id`) | Admin who registered technician in person |
| `rating_avg` | `numeric(3,2)` | Cached average rating |
| `completed_jobs_count` | `integer` | Default `0` |

### 3.3 `service_categories` & `technician_categories` (`D-006`)
* **`service_categories`:** `id (uuid)`, `slug (text)`, `name_en (text)`, `name_ur (text)`, `icon_key (text)`, `is_active (boolean, default true)`, `sort_order (int)`.
* **`technician_categories`:** Composite PK `(technician_id, category_id)`.

### 3.4 `booking_requests` (`D-001`, `D-003`)
| Column | Type | Notes |
|---|---|---|
| `id` | `uuid` (PK) | Booking ID |
| `customer_id` | `uuid` (FK `profiles.id`) | Request creator |
| `category_id` | `uuid` (FK `service_categories.id`) | Selected trade |
| `confirmed_technician_id` | `uuid` (nullable, FK `profiles.id`) | Set when customer accepts 1 bid |
| `confirmed_quotation_id` | `uuid` (nullable, FK `quotations.id`) | Locked quotation record |
| `status` | `text` | `created`, `open_for_quotes`, `confirmed`, `en_route`, `arrived`, `in_progress`, `completed`, `cancelled`, `expired`, `disputed` |
| `problem_text` | `text` | Optional written description |
| `problem_voice_url` | `text` | Private storage path for customer voice note |
| `problem_media_urls` | `text[]` | Array of photo/video storage paths |
| `location` | `geography(Point, 4326)` | Customer pinned location |
| `address_text` | `text` | Block, Street, Flat/House, Landmark |
| `zero_online_flagged` | `boolean` | `true` if 0 online technicians matched at creation |
| `payment_method_expected` | `text` | `cash`, `jazzcash`, `easypaisa`, `other` |
| `payment_status` | `text` | `unpaid`, `paid`, `partially_paid`, `disputed`, `not_confirmed` |
| `expires_at` | `timestamptz` | Auto-expiry timestamp for open requests |
| `created_at` | `timestamptz` | Default `NOW()` |

### 3.5 `chat_threads` & `chat_messages` (`D-002`)
* **`chat_threads`:** `id (uuid)`, `booking_request_id (uuid)`, `customer_id (uuid)`, `technician_id (uuid)`, `created_at (timestamptz)`. Unique constraint on `(booking_request_id, technician_id)`.
* **`chat_messages`:** `id (uuid)`, `thread_id (uuid)`, `sender_id (uuid)`, `message_type ('text' | 'voice' | 'image' | 'system')`, `body (text)`, `media_path (text)`, `duration_sec (int)`, `created_at (timestamptz)`.

### 3.6 `quotations` (`D-002`)
| Column | Type | Notes |
|---|---|---|
| `id` | `uuid` (PK) | Quotation ID |
| `booking_request_id` | `uuid` (FK) | Parent booking |
| `technician_id` | `uuid` (FK) | Quoting technician |
| `labor_pkr` | `integer` | Labor charge |
| `parts_pkr` | `integer` | Parts/materials estimate |
| `additional_pkr` | `integer` | Default `0` |
| `total_pkr` | `integer` | Generated / validated sum (`labor + parts + additional`) |
| `work_scope` | `text` | Short description of agreed work |
| `warranty_terms` | `text` (nullable) | Only populated if technician offers warranty |
| `status` | `text` | `pending`, `accepted`, `rejected`, `closed`, `withdrawn` |
| `created_at` | `timestamptz` | Default `NOW()` |

### 3.7 `extra_work_requests`, `ratings_reviews`, `disputes`
* **`extra_work_requests`:** `id`, `booking_request_id`, `technician_id`, `description`, `amount_pkr`, `status ('pending' | 'approved' | 'rejected')`, `responded_at`.
* **`ratings_reviews`:** `id`, `booking_request_id (UNIQUE)`, `customer_id`, `technician_id`, `rating (1–5)`, `tags (text[])`, `comment (text)`, `created_at`.
* **`disputes`:** `id`, `booking_request_id`, `raised_by`, `category ('price' | 'quality' | 'payment' | 'no_show' | 'other')`, `description`, `status ('open' | 'investigating' | 'resolved')`, `admin_notes`, `resolved_at`.

---

## 4. Key PostgreSQL RPCs (Atomic Operations)

1. **`confirm_quotation(p_booking_id uuid, p_quotation_id uuid)`**
   * Verifies `auth.uid()` is the booking's `customer_id` and booking status is `open_for_quotes`.
   * Atomically sets selected quotation to `accepted`, all other quotations on that booking to `closed`, and updates `booking_requests` (`status = 'confirmed'`, `confirmed_technician_id`, `confirmed_quotation_id`).
2. **`update_technician_heartbeat(p_is_online boolean, p_lat double precision, p_lng double precision)`**
   * Verifies technician is `is_verified = true` and `is_suspended = false`.
   * Updates `is_online` and `last_heartbeat_at = NOW()`. Updates `location` **only** when `p_is_online = true`.
3. **`get_online_category_counts(p_lat double precision, p_lng double precision, p_radius_m integer)`**
   * Returns all active `service_categories` with live `online_count` of verified, non-suspended, currently **Online** technicians within radius.
4. **`cleanup_stale_online_technicians()`**
   * Scheduled job marking `is_online = false` where `is_online = true AND last_heartbeat_at < NOW() - INTERVAL '5 minutes'`.

---

## 5. Row-Level Security (RLS) Policy Matrix

| Table | Customer | Technician | Admin |
|---|---|---|---|
| `technician_profiles` | `SELECT` public fields **only** where `is_online = true AND is_verified = true` (never CNIC fields) | `SELECT` / `UPDATE` own presence & profile | Full CRUD |
| `booking_requests` | `INSERT` / `SELECT` / `UPDATE` own bookings | `SELECT` matched open requests + own confirmed bookings | Full CRUD |
| `chat_threads` / `chat_messages` | `SELECT` / `INSERT` in own booking threads | `SELECT` / `INSERT` **only** in own `(booking, technician)` thread | `SELECT` (audit) |
| `quotations` | `SELECT` all quotes on own bookings | `INSERT` / `SELECT` / `UPDATE` own quotes only | `SELECT` |
| `extra_work_requests` | `SELECT` / `UPDATE` (`approved`/`rejected`) on own bookings | `INSERT` / `SELECT` on own confirmed bookings | `SELECT` |
| `disputes` | `INSERT` / `SELECT` own disputes | `INSERT` / `SELECT` own disputes | Full CRUD |

---

## 6. Express API Endpoints Contract

All endpoints require `Authorization: Bearer <Supabase_JWT>`.

| Method & Path | Actor | Purpose |
|---|---|---|
| `GET /api/v1/categories/live` | Customer | Returns all categories with live **Online** technician counts nearby. |
| `POST /api/v1/bookings` | Customer | Creates booking request, runs PostGIS fan-out (`D-001`), sends FCM alerts, or triggers Admin Zero-Online Alert. |
| `POST /api/v1/bookings/:id/confirm` | Customer | Calls `confirm_quotation` RPC and sends FCM closure notices to non-selected technicians. |
| `POST /api/v1/bookings/:id/extra-work` | Technician | Submits itemized extra-work request; notifies customer for approval. |
| `PATCH /api/v1/extra-work/:id/respond` | Customer | Approves or rejects extra work. |
| `PATCH /api/v1/bookings/:id/status` | Technician | Advances status (`en_route` → `arrived` → `in_progress` → `completed`). |
| `PATCH /api/v1/bookings/:id/payment-status` | Technician / Customer | Reports direct payment status (`D-003`); customer dispute overrides technician `paid` claim. |
| `POST /api/v1/pro/heartbeat` | Technician | Updates `is_online` and `last_heartbeat_at`. |
| `POST /api/v1/admin/technicians` | Admin | Manually registers & verifies a technician (`D-007`). |
| `PATCH /api/v1/admin/technicians/:id/force-offline` | Admin | Forces a technician Offline immediately. |

---

## 7. Supabase Storage Buckets & Retention

| Bucket Name | Access | Contents |
|---|---|---|
| `kyc-private` | **Private (Admin-only)** | Technician CNIC front/back images and in-person verification selfies. |
| `booking-media` | **Private (Signed URLs)** | Customer problem photos, videos, and voice notes; chat voice notes (`.m4a`/`.aac`). |
| `avatars-public` | **Public Read** | Technician and customer display avatars. |