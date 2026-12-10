import type { RealtimeChannel } from '@supabase/supabase-js';
import type {
  AdminAuditLog,
  AppUserAccount,
  JobBid,
  JobRequest,
  JobStatus,
  JobUrgency,
  KycApplication,
  KycStatus,
  NeighborhoodZoneConfig,
  PassTransaction,
  PlatformSettings,
  Review,
  SupportTicket,
  TradeCategory,
  UserRole,
  WorkerProfile,
} from '../types';
import { DEFAULT_NEIGHBORHOOD_ID, getNeighborhoodById } from './i18n';
import { supabase } from './supabase';

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export function isUuid(value?: string | null): value is string {
  return typeof value === 'string' && UUID_REGEX.test(value.trim());
}

export function toPostGisPoint(lat: number, lng: number): string {
  const safeLat = Number.isFinite(lat) ? lat : 24.918;
  const safeLng = Number.isFinite(lng) ? lng : 67.1245;
  return `SRID=4326;POINT(${safeLng} ${safeLat})`;
}

export function mergeRecordsById<T extends { id: string }>(
  liveRows: T[],
  existingRows: T[]
): T[] {
  const seen = new Set(liveRows.map((r) => r.id));
  // Preserve non-UUID local demo/seed items alongside authoritative live UUID rows
  const remainingLocal = existingRows.filter(
    (r) => !seen.has(r.id) && !isUuid(r.id)
  );
  return [...liveRows, ...remainingLocal];
}

export function mapJobRowToJobRequest(
  row: Record<string, unknown>
): JobRequest {
  const neighborhoodId =
    typeof row.neighborhood_id === 'string' && row.neighborhood_id
      ? row.neighborhood_id
      : DEFAULT_NEIGHBORHOOD_ID;
  const area = getNeighborhoodById(neighborhoodId);

  return {
    id: String(row.id),
    customerName:
      typeof row.customer_name === 'string' && row.customer_name
        ? row.customer_name
        : 'Karachi Homeowner',
    customerPhone:
      typeof row.customer_phone === 'string' ? row.customer_phone : '',
    trade: (row.trade as TradeCategory) || 'plumber',
    titleEn: String(row.title_en || 'Home Repair Service'),
    titleUr: String(row.title_ur || row.title_en || 'گھریلو مرمت'),
    description: String(row.description || ''),
    aiSummaryEn:
      typeof row.ai_summary_en === 'string' ? row.ai_summary_en : undefined,
    aiSummaryUr:
      typeof row.ai_summary_ur === 'string' ? row.ai_summary_ur : undefined,
    urgency: (row.urgency as JobUrgency) || 'same_day',
    neighborhoodId,
    addressNote:
      typeof row.address_note === 'string' ? row.address_note : '',
    lat: typeof row.lat === 'number' ? row.lat : area.lat,
    lng: typeof row.lng === 'number' ? row.lng : area.lng,
    offerPricePkr:
      typeof row.offer_price_pkr === 'number' ? row.offer_price_pkr : null,
    estimatedMinPkr:
      typeof row.estimated_min_pkr === 'number'
        ? row.estimated_min_pkr
        : undefined,
    estimatedMaxPkr:
      typeof row.estimated_max_pkr === 'number'
        ? row.estimated_max_pkr
        : undefined,
    photos: Array.isArray(row.photo_urls)
      ? row.photo_urls.filter((x): x is string => typeof x === 'string')
      : [],
    voiceNoteDataUrl:
      typeof row.voice_note_url === 'string' ? row.voice_note_url : undefined,
    voiceNoteTranscript:
      typeof row.voice_note_transcript === 'string'
        ? row.voice_note_transcript
        : undefined,
    status: (row.status as JobStatus) || 'open',
    acceptedBidId:
      typeof row.accepted_bid_id === 'string' ? row.accepted_bid_id : undefined,
    assignedWorkerId:
      typeof row.assigned_worker_id === 'string'
        ? row.assigned_worker_id
        : undefined,
    directWorkerId:
      typeof row.direct_worker_id === 'string'
        ? row.direct_worker_id
        : undefined,
    workerProgressPct:
      typeof row.worker_progress_pct === 'number'
        ? row.worker_progress_pct
        : undefined,
    startPin: typeof row.start_pin === 'string' ? row.start_pin : undefined,
    pinVerifiedAt:
      typeof row.pin_verified_at === 'string' ? row.pin_verified_at : undefined,
    cancelledReason:
      typeof row.cancelled_reason === 'string'
        ? row.cancelled_reason
        : undefined,
    createdAt:
      typeof row.created_at === 'string'
        ? row.created_at
        : new Date().toISOString(),
    completedAt:
      typeof row.completed_at === 'string' ? row.completed_at : undefined,
  };
}

export function mapBidRowToJobBid(row: Record<string, unknown>): JobBid {
  return {
    id: String(row.id),
    jobId: String(row.job_id),
    workerId: String(row.worker_id),
    amountPkr: Number(row.amount_pkr) || 500,
    etaMinutes: Number(row.eta_minutes) || 20,
    note: typeof row.note === 'string' ? row.note : undefined,
    status: (row.status as JobBid['status']) || 'pending',
    createdAt:
      typeof row.created_at === 'string'
        ? row.created_at
        : new Date().toISOString(),
  };
}

export function mapWorkerRowToWorkerProfile(
  row: Record<string, unknown>
): WorkerProfile {
  const neighborhoodId =
    typeof row.neighborhood_id === 'string' && row.neighborhood_id
      ? row.neighborhood_id
      : DEFAULT_NEIGHBORHOOD_ID;
  const area = getNeighborhoodById(neighborhoodId);

  return {
    id: String(row.id),
    fullName:
      typeof row.full_name === 'string' && row.full_name
        ? row.full_name
        : 'Karachi Technician',
    fullNameUr:
      typeof row.full_name_ur === 'string' && row.full_name_ur
        ? row.full_name_ur
        : typeof row.full_name === 'string'
        ? row.full_name
        : 'استاد',
    phone:
      typeof row.phone === 'string' && row.phone ? row.phone : '+92 300-0000000',
    trade: (row.trade as TradeCategory) || 'plumber',
    experienceYears: Number(row.experience_years) || 1,
    cnicNumber:
      typeof row.cnic_number === 'string'
        ? row.cnic_number
        : '42101-0000000-0',
    kycStatus: (row.kyc_status as KycStatus) || 'verified',
    isOnline: typeof row.is_online === 'boolean' ? row.is_online : true,
    isBusy: typeof row.is_busy === 'boolean' ? row.is_busy : false,
    isSuspended:
      typeof row.is_suspended === 'boolean' ? row.is_suspended : false,
    suspensionReason:
      typeof row.suspension_reason === 'string'
        ? row.suspension_reason
        : undefined,
    lastRqcAt:
      typeof row.last_rqc_at === 'string' ? row.last_rqc_at : undefined,
    rating: Number(row.rating) || 5.0,
    reviewCount: Number(row.review_count) || 0,
    completedJobs: Number(row.completed_jobs) || 0,
    startingRatePkr: Number(row.starting_rate_pkr) || 700,
    neighborhoodId,
    lat: typeof row.lat === 'number' ? row.lat : area.lat,
    lng: typeof row.lng === 'number' ? row.lng : area.lng,
    avatarUrl:
      typeof row.avatar_url === 'string' ? row.avatar_url : undefined,
    passExpiresAt:
      typeof row.pass_expires_at === 'string'
        ? row.pass_expires_at
        : new Date(Date.now() + 7 * 24 * 60 * 60 * 1000).toISOString(),
    bioEn:
      typeof row.bio_en === 'string' && row.bio_en
        ? row.bio_en
        : 'CNIC-verified Karachi technician on UstadPlace.',
    bioUr:
      typeof row.bio_ur === 'string' && row.bio_ur
        ? row.bio_ur
        : 'استاد پلیس پر تصدیق شدہ ماہر۔',
  };
}

export function mapWorkerRowToKycApplication(
  row: Record<string, unknown>
): KycApplication {
  return {
    id: String(row.id),
    workerId: String(row.id),
    fullName:
      typeof row.full_name === 'string' && row.full_name
        ? row.full_name
        : 'Technician Applicant',
    phone:
      typeof row.phone === 'string' && row.phone ? row.phone : '+92 300-0000000',
    trade: (row.trade as TradeCategory) || 'plumber',
    experienceYears: Number(row.experience_years) || 1,
    cnicNumber: String(row.cnic_number || ''),
    neighborhoodId:
      typeof row.neighborhood_id === 'string'
        ? row.neighborhood_id
        : DEFAULT_NEIGHBORHOOD_ID,
    cnicFrontUrl: String(row.cnic_front_url || ''),
    cnicBackUrl: String(row.cnic_back_url || ''),
    selfieUrl: String(row.selfie_url || ''),
    status: (row.kyc_status as KycStatus) || 'pending',
    submittedAt:
      typeof row.updated_at === 'string'
        ? row.updated_at
        : new Date().toISOString(),
  };
}

function formatReviewerDisplayName(raw: unknown): string {
  if (typeof raw !== 'string') return 'Verified Customer';
  const trimmed = raw.trim();
  if (!trimmed) return 'Verified Customer';
  if (trimmed.includes('@')) {
    const local = trimmed.split('@')[0]?.trim();
    return local || 'Verified Customer';
  }
  return trimmed;
}

export function mapReviewRowToReview(row: Record<string, unknown>): Review {
  return {
    id: String(row.id),
    jobId: String(row.job_id),
    workerId: String(row.worker_id),
    customerName: formatReviewerDisplayName(row.customer_name),
    rating: Number(row.rating) || 5,
    tags: Array.isArray(row.tags)
      ? row.tags.filter((x): x is string => typeof x === 'string')
      : [],
    comment: typeof row.comment === 'string' ? row.comment : '',
    createdAt:
      typeof row.created_at === 'string'
        ? row.created_at
        : new Date().toISOString(),
  };
}

export function mapSupportTicketRow(
  row: Record<string, unknown>
): SupportTicket {
  return {
    id: String(row.id),
    jobId: typeof row.job_id === 'string' ? row.job_id : undefined,
    reporterId:
      typeof row.reporter_id === 'string' ? row.reporter_id : undefined,
    reporterRole: (row.reporter_role as UserRole) || 'customer',
    category: (row.category as SupportTicket['category']) || 'dispute',
    priority: (row.priority as SupportTicket['priority']) || 'normal',
    subject: String(row.subject || 'Support Request'),
    description: String(row.description || ''),
    status: (row.status as SupportTicket['status']) || 'open',
    resolutionNote:
      typeof row.resolution_note === 'string' ? row.resolution_note : undefined,
    createdAt:
      typeof row.created_at === 'string'
        ? row.created_at
        : new Date().toISOString(),
    resolvedAt:
      typeof row.resolved_at === 'string' ? row.resolved_at : undefined,
  };
}

export function mapPassTransactionRow(
  row: Record<string, unknown>
): PassTransaction {
  const days = Number(row.plan_days);
  return {
    id: String(row.id),
    workerId: String(row.worker_id),
    planDays: days === 30 ? 30 : days === 14 ? 14 : 7,
    amountPkr: Number(row.amount_pkr) || 0,
    provider: String(row.provider || 'NayaPay'),
    walletPhone:
      typeof row.wallet_phone === 'string' ? row.wallet_phone : undefined,
    referenceCode:
      typeof row.reference_code === 'string' ? row.reference_code : undefined,
    proofUrl: typeof row.proof_url === 'string' ? row.proof_url : undefined,
    status: (row.status as PassTransaction['status']) || 'pending',
    note: typeof row.note === 'string' ? row.note : undefined,
    createdAt:
      typeof row.created_at === 'string'
        ? row.created_at
        : new Date().toISOString(),
    verifiedAt:
      typeof row.verified_at === 'string' ? row.verified_at : undefined,
  };
}

export function mapAuditLogRow(row: Record<string, unknown>): AdminAuditLog {
  return {
    id: String(row.id),
    actorId: String(row.actor_id),
    action: String(row.action),
    targetType: String(row.target_type),
    targetId: String(row.target_id),
    details:
      row.details && typeof row.details === 'object'
        ? (row.details as Record<string, unknown>)
        : {},
    createdAt:
      typeof row.created_at === 'string'
        ? row.created_at
        : new Date().toISOString(),
  };
}

export function mapNeighborhoodZoneRow(
  row: Record<string, unknown>
): NeighborhoodZoneConfig {
  return {
    id: String(row.id),
    nameEn: String(row.name_en || ''),
    nameUr: String(row.name_ur || ''),
    zone: String(row.zone || 'Karachi'),
    lat: Number(row.lat) || 24.9182,
    lng: Number(row.lng) || 67.0872,
    isActive: typeof row.is_active === 'boolean' ? row.is_active : true,
    surgeMultiplier: Number(row.surge_multiplier) || 1.0,
    updatedAt:
      typeof row.updated_at === 'string' ? row.updated_at : undefined,
  };
}

export interface MarketplaceSnapshot {
  workers: WorkerProfile[];
  jobs: JobRequest[];
  bids: JobBid[];
  reviews: Review[];
  kycApplications: KycApplication[];
  supportTickets: SupportTicket[];
  passTransactions: PassTransaction[];
  adminAuditLogs: AdminAuditLog[];
  neighborhoodZones: NeighborhoodZoneConfig[];
  platformSettings?: PlatformSettings;
  userAccounts: AppUserAccount[];
}

export function mapPlatformSettingsRow(
  row: Record<string, unknown>
): PlatformSettings {
  return {
    id: String(row.id || 'default'),
    autoDispatchEnabled: row.auto_dispatch_enabled !== false,
    dispatchTurnSeconds: Number(row.dispatch_turn_seconds) || 10,
    requireKycForBidding: row.require_kyc_for_bidding !== false,
    requirePassForBidding: row.require_pass_for_bidding === true,
    maintenanceMode: row.maintenance_mode === true,
    weeklyPassPricePkr: Number(row.weekly_pass_price_pkr) || 499,
    monthlyPassPricePkr: Number(row.monthly_pass_price_pkr) || 1499,
    trialPassDays: Number(row.trial_pass_days) || 30,
    pilotBannerText: String(
      row.pilot_banner_text || 'Active in Karachi Pilot Blocks · 0% Commission'
    ),
    nayapayNumber: String(row.nayapay_number || '03362377416'),
    supportWhatsapp: String(row.support_whatsapp || '+92 336-2377416'),
    updatedAt: typeof row.updated_at === 'string' ? row.updated_at : undefined,
  };
}

export function mapProfileRowToUserAccount(
  row: Record<string, unknown>
): AppUserAccount {
  return {
    id: String(row.id),
    fullName: String(row.full_name || 'UstadPlace User'),
    phone: String(row.phone || ''),
    role: (row.role as UserRole) || 'customer',
    preferredLanguage: row.preferred_language === 'ur' ? 'ur' : 'en',
    createdAt:
      typeof row.created_at === 'string'
        ? row.created_at
        : new Date().toISOString(),
  };
}

export async function fetchMarketplaceSnapshot(params: {
  centerLat: number;
  centerLng: number;
  userId?: string;
  role?: UserRole;
}): Promise<MarketplaceSnapshot | null> {
  if (!supabase) return null;

  const workerMap = new Map<string, WorkerProfile>();

  // 1. Public spatial discovery + reviews + active zones + platform settings
  const [
    { data: nearbyRows },
    { data: reviewRows },
    { data: zoneRows },
    { data: settingsRow },
  ] = await Promise.all([
    supabase.rpc('get_nearby_workers', {
      user_lat: params.centerLat,
      user_lng: params.centerLng,
      radius_km: 50.0,
      trade_filter: null,
    }),
    supabase
      .from('reviews')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(200),
    supabase.from('neighborhood_zones').select('*').order('id'),
    supabase
      .from('platform_settings')
      .select('*')
      .eq('id', 'default')
      .maybeSingle(),
  ]);

  if (Array.isArray(nearbyRows)) {
    for (const r of nearbyRows) {
      const mapped = mapWorkerRowToWorkerProfile(r as Record<string, unknown>);
      workerMap.set(mapped.id, mapped);
    }
  }

  const reviews = Array.isArray(reviewRows)
    ? reviewRows.map((r) => mapReviewRowToReview(r as Record<string, unknown>))
    : [];

  const neighborhoodZones = Array.isArray(zoneRows)
    ? zoneRows.map((r) =>
        mapNeighborhoodZoneRow(r as Record<string, unknown>)
      )
    : [];

  const platformSettings = settingsRow
    ? mapPlatformSettingsRow(settingsRow as Record<string, unknown>)
    : undefined;

  if (!params.userId) {
    return {
      workers: Array.from(workerMap.values()),
      jobs: [],
      bids: [],
      reviews,
      kycApplications: [],
      supportTickets: [],
      passTransactions: [],
      adminAuditLogs: [],
      neighborhoodZones,
      platformSettings,
      userAccounts: [],
    };
  }

  // 2. Authenticated RLS-scoped fetches
  const [
    { data: jobRows },
    { data: bidRows },
    { data: wpRows },
    { data: ticketRows },
    { data: txRows },
    { data: auditRows },
    { data: accountRows },
  ] = await Promise.all([
    supabase
      .from('job_requests')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(150),
    supabase
      .from('job_bids')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(250),
    supabase
      .from('worker_profiles')
      .select('*, profile:profiles(full_name, phone)')
      .limit(150),
    supabase
      .from('support_tickets')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(100),
    supabase
      .from('pass_transactions')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(100),
    params.role === 'admin'
      ? supabase
          .from('admin_audit_logs')
          .select('*')
          .order('created_at', { ascending: false })
          .limit(100)
      : Promise.resolve({ data: [] as Record<string, unknown>[] }),
    params.role === 'admin'
      ? supabase
          .from('profiles')
          .select('*')
          .order('created_at', { ascending: false })
          .limit(200)
      : Promise.resolve({ data: [] as Record<string, unknown>[] }),
  ]);

  const reviewedJobIds = new Set(reviews.map((r) => r.jobId));
  const jobs = Array.isArray(jobRows)
    ? jobRows.map((r) => {
        const mapped = mapJobRowToJobRequest(r as Record<string, unknown>);
        return reviewedJobIds.has(mapped.id)
          ? { ...mapped, reviewed: true }
          : mapped;
      })
    : [];
  const bids = Array.isArray(bidRows)
    ? bidRows.map((r) => mapBidRowToJobBid(r as Record<string, unknown>))
    : [];
  const supportTickets = Array.isArray(ticketRows)
    ? ticketRows.map((r) => mapSupportTicketRow(r as Record<string, unknown>))
    : [];
  const passTransactions = Array.isArray(txRows)
    ? txRows.map((r) => mapPassTransactionRow(r as Record<string, unknown>))
    : [];
  const adminAuditLogs = Array.isArray(auditRows)
    ? auditRows.map((r) => mapAuditLogRow(r as Record<string, unknown>))
    : [];
  const userAccounts = Array.isArray(accountRows)
    ? accountRows.map((r) =>
        mapProfileRowToUserAccount(r as Record<string, unknown>)
      )
    : [];

  const kycApplications: KycApplication[] = [];
  if (Array.isArray(wpRows)) {
    for (const r of wpRows) {
      const rec = r as Record<string, unknown>;
      const existing = workerMap.get(String(rec.id));
      const profileRel = Array.isArray(rec.profile)
        ? (rec.profile[0] as Record<string, unknown> | undefined)
        : (rec.profile as Record<string, unknown> | undefined);
      const resolvedName =
        existing?.fullName ??
        (typeof profileRel?.full_name === 'string'
          ? profileRel.full_name
          : undefined) ??
        (typeof rec.full_name === 'string' ? rec.full_name : undefined);
      const resolvedPhone =
        existing?.phone ??
        (typeof profileRel?.phone === 'string' ? profileRel.phone : undefined) ??
        (typeof rec.phone === 'string' ? rec.phone : undefined);

      const merged = mapWorkerRowToWorkerProfile({
        ...rec,
        full_name: resolvedName,
        phone: resolvedPhone,
      });
      workerMap.set(merged.id, merged);

      if (
        params.role === 'admin' ||
        String(rec.id) === params.userId ||
        rec.kyc_status === 'pending'
      ) {
        kycApplications.push(
          mapWorkerRowToKycApplication({
            ...rec,
            full_name: merged.fullName,
            phone: merged.phone,
          })
        );
      }
    }
  }

  // Enrich assigned workers with verified contact info for active/completed jobs
  const jobsNeedingContact = jobs.filter(
    (j) =>
      j.assignedWorkerId &&
      isUuid(j.id) &&
      (!workerMap.get(j.assignedWorkerId)?.phone ||
        workerMap.get(j.assignedWorkerId)?.phone === '+92 300-0000000')
  );
  if (jobsNeedingContact.length > 0) {
    const contactResults = await Promise.all(
      jobsNeedingContact.slice(0, 10).map((j) =>
        supabase!.rpc('get_assigned_worker_contact', { p_job_id: j.id })
      )
    );
    for (const res of contactResults) {
      const row = Array.isArray(res.data) ? res.data[0] : null;
      if (row && typeof row.worker_id === 'string') {
        const w = workerMap.get(row.worker_id);
        if (w) {
          workerMap.set(row.worker_id, {
            ...w,
            fullName:
              typeof row.full_name === 'string' && row.full_name
                ? row.full_name
                : w.fullName,
            phone:
              typeof row.phone === 'string' && row.phone ? row.phone : w.phone,
          });
        }
      }
    }
  }

  return {
    workers: Array.from(workerMap.values()),
    jobs,
    bids,
    reviews,
    kycApplications,
    supportTickets,
    passTransactions,
    adminAuditLogs,
    neighborhoodZones,
    platformSettings,
    userAccounts,
  };
}

export async function createJobInSupabase(
  job: JobRequest,
  customerId: string
): Promise<{ ok: boolean; job?: JobRequest; error?: string }> {
  if (!supabase || !isUuid(customerId)) {
    return { ok: false, error: 'Authenticated Supabase session required.' };
  }

  const payload = {
    customer_id: customerId,
    customer_name: job.customerName,
    customer_phone: job.customerPhone,
    trade: job.trade,
    title_en: job.titleEn,
    title_ur: job.titleUr,
    description: job.description,
    ai_summary_en: job.aiSummaryEn ?? null,
    ai_summary_ur: job.aiSummaryUr ?? null,
    urgency: job.urgency,
    neighborhood_id: job.neighborhoodId,
    address_note: job.addressNote,
    lat: job.lat,
    lng: job.lng,
    location: toPostGisPoint(job.lat, job.lng),
    offer_price_pkr: job.offerPricePkr,
    estimated_min_pkr: job.estimatedMinPkr ?? null,
    estimated_max_pkr: job.estimatedMaxPkr ?? null,
    photo_urls: job.photos,
    voice_note_url: job.voiceNoteDataUrl ?? null,
    voice_note_transcript: job.voiceNoteTranscript ?? null,
    direct_worker_id: isUuid(job.directWorkerId) ? job.directWorkerId : null,
    status: 'open',
  };

  const { data, error } = await supabase
    .from('job_requests')
    .insert(payload)
    .select('*')
    .single();

  if (error || !data) {
    return { ok: false, error: error?.message || 'Failed to save job.' };
  }

  return {
    ok: true,
    job: mapJobRowToJobRequest(data as Record<string, unknown>),
  };
}

export async function submitBidInSupabase(input: {
  jobId: string;
  workerId: string;
  amountPkr: number;
  etaMinutes: number;
  note?: string;
}): Promise<{ ok: boolean; bid?: JobBid; error?: string }> {
  if (!supabase || !isUuid(input.jobId) || !isUuid(input.workerId)) {
    return { ok: false, error: 'Live job and worker UUIDs required.' };
  }

  const { data, error } = await supabase
    .from('job_bids')
    .upsert(
      {
        job_id: input.jobId,
        worker_id: input.workerId,
        amount_pkr: Math.max(300, Math.round(input.amountPkr)),
        eta_minutes: Math.max(1, Math.min(240, Math.round(input.etaMinutes))),
        note: input.note?.trim() || null,
        status: 'pending',
      },
      { onConflict: 'job_id,worker_id' }
    )
    .select('*')
    .single();

  if (error || !data) {
    return { ok: false, error: error?.message || 'Failed to submit bid.' };
  }

  return {
    ok: true,
    bid: mapBidRowToJobBid(data as Record<string, unknown>),
  };
}

export async function acceptBidInSupabase(
  jobId: string,
  bidId: string
): Promise<{ ok: boolean; startPin?: string; error?: string }> {
  if (!supabase || !isUuid(jobId) || !isUuid(bidId)) {
    return { ok: false, error: 'Live job and bid UUIDs required.' };
  }
  const { data, error } = await supabase.rpc('accept_worker_bid', {
    p_job_id: jobId,
    p_bid_id: bidId,
  });
  if (error) return { ok: false, error: error.message };
  const pin =
    data && typeof data === 'object' && typeof (data as Record<string, unknown>).start_pin === 'string'
      ? String((data as Record<string, unknown>).start_pin)
      : undefined;
  return { ok: true, startPin: pin };
}

export async function declineBidInSupabase(
  bidId: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(bidId)) {
    return { ok: false, error: 'Live bid UUID required.' };
  }
  const { error } = await supabase.rpc('decline_worker_bid', {
    p_bid_id: bidId,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function verifyJobStartPinInSupabase(
  jobId: string,
  pin: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(jobId)) return { ok: false };
  const { error } = await supabase.rpc('verify_job_start_pin', {
    p_job_id: jobId,
    p_pin: pin.trim(),
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function updateJobProgressInSupabase(
  jobId: string,
  workerProgressPct: number
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(jobId)) return { ok: false };
  const { error } = await supabase
    .from('job_requests')
    .update({ worker_progress_pct: Math.min(100, Math.max(0, workerProgressPct)) })
    .eq('id', jobId);
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function updateJobLocationInSupabase(
  jobId: string,
  lat: number,
  lng: number
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(jobId)) return { ok: false };
  const { error } = await supabase
    .from('job_requests')
    .update({
      lat,
      lng,
      location: toPostGisPoint(lat, lng),
    })
    .eq('id', jobId);
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function markJobCompletedInSupabase(
  jobId: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(jobId)) return { ok: false };
  const { error } = await supabase
    .from('job_requests')
    .update({
      status: 'completed',
      worker_progress_pct: 100,
      completed_at: new Date().toISOString(),
    })
    .eq('id', jobId);
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function submitReviewInSupabase(input: {
  jobId: string;
  workerId: string;
  customerId: string;
  customerName?: string;
  rating: number;
  tags: string[];
  comment: string;
}): Promise<{ ok: boolean; error?: string }> {
  if (
    !supabase ||
    !isUuid(input.jobId) ||
    !isUuid(input.workerId) ||
    !isUuid(input.customerId)
  ) {
    return { ok: false };
  }

  const completion = await markJobCompletedInSupabase(input.jobId);
  if (!completion.ok) {
    return completion;
  }

  const { error } = await supabase.from('reviews').insert({
    job_id: input.jobId,
    worker_id: input.workerId,
    customer_id: input.customerId,
    customer_name: formatReviewerDisplayName(input.customerName),
    rating: Math.max(1, Math.min(5, Math.round(input.rating))),
    tags: input.tags,
    comment: input.comment.trim(),
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function toggleWorkerOnlineInSupabase(
  workerId: string,
  isOnline: boolean,
  lat?: number,
  lng?: number
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(workerId)) return { ok: false };
  const patch: Record<string, unknown> = {
    is_online: isOnline,
    updated_at: new Date().toISOString(),
  };
  if (typeof lat === 'number' && typeof lng === 'number') {
    patch.lat = lat;
    patch.lng = lng;
    patch.location = toPostGisPoint(lat, lng);
  }
  const { error } = await supabase
    .from('worker_profiles')
    .update(patch)
    .eq('id', workerId);
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function updateWorkerLocationInSupabase(
  workerId: string,
  lat: number,
  lng: number
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(workerId)) return { ok: false };
  const { error } = await supabase
    .from('worker_profiles')
    .update({
      lat,
      lng,
      location: toPostGisPoint(lat, lng),
      updated_at: new Date().toISOString(),
    })
    .eq('id', workerId);
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function updateWorkerProfileInSupabase(
  workerId: string,
  patch: {
    fullName?: string;
    fullNameUr?: string;
    neighborhoodId?: string;
    startingRatePkr?: number;
    experienceYears?: number;
    bioEn?: string;
    bioUr?: string;
    lat?: number;
    lng?: number;
  }
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(workerId)) return { ok: false };
  const rowPatch: Record<string, unknown> = {
    updated_at: new Date().toISOString(),
  };
  if (typeof patch.fullName === 'string' && patch.fullName.trim()) {
    rowPatch.full_name = patch.fullName.trim();
  }
  if (typeof patch.fullNameUr === 'string' && patch.fullNameUr.trim()) {
    rowPatch.full_name_ur = patch.fullNameUr.trim();
  }
  if (typeof patch.neighborhoodId === 'string' && patch.neighborhoodId) {
    rowPatch.neighborhood_id = patch.neighborhoodId;
  }
  if (typeof patch.startingRatePkr === 'number' && patch.startingRatePkr >= 300) {
    rowPatch.starting_rate_pkr = Math.round(patch.startingRatePkr);
  }
  if (typeof patch.experienceYears === 'number' && patch.experienceYears >= 0) {
    rowPatch.experience_years = Math.round(patch.experienceYears);
  }
  if (typeof patch.bioEn === 'string') {
    rowPatch.bio_en = patch.bioEn.trim();
  }
  if (typeof patch.bioUr === 'string') {
    rowPatch.bio_ur = patch.bioUr.trim();
  }
  if (typeof patch.lat === 'number' && typeof patch.lng === 'number') {
    rowPatch.lat = patch.lat;
    rowPatch.lng = patch.lng;
    rowPatch.location = toPostGisPoint(patch.lat, patch.lng);
  }

  const { error } = await supabase
    .from('worker_profiles')
    .update(rowPatch)
    .eq('id', workerId);
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function submitPassTransactionInSupabase(input: {
  workerId: string;
  planDays: 7 | 30;
  amountPkr: number;
  provider: string;
  walletPhone: string;
  referenceCode: string;
  proofUrl?: string;
}): Promise<{ ok: boolean; tx?: PassTransaction; error?: string }> {
  if (!supabase || !isUuid(input.workerId)) {
    return { ok: false };
  }
  const { data, error } = await supabase
    .from('pass_transactions')
    .insert({
      worker_id: input.workerId,
      plan_days: input.planDays,
      amount_pkr: input.amountPkr,
      provider: input.provider,
      wallet_phone: input.walletPhone,
      reference_code: input.referenceCode,
      proof_url: input.proofUrl ?? null,
      status: 'pending',
    })
    .select('*')
    .single();
  if (error || !data) {
    return { ok: false, error: error?.message || 'Failed to record pass payment.' };
  }
  return {
    ok: true,
    tx: mapPassTransactionRow(data as Record<string, unknown>),
  };
}

export async function createSupportTicketInSupabase(input: {
  jobId?: string;
  reporterId: string;
  reporterRole: UserRole;
  category: SupportTicket['category'];
  priority: SupportTicket['priority'];
  subject: string;
  description: string;
}): Promise<{ ok: boolean; ticket?: SupportTicket; error?: string }> {
  if (!supabase || !isUuid(input.reporterId)) return { ok: false };
  const { data, error } = await supabase
    .from('support_tickets')
    .insert({
      job_id: isUuid(input.jobId) ? input.jobId : null,
      reporter_id: input.reporterId,
      reporter_role: input.reporterRole,
      category: input.category,
      priority: input.priority,
      subject: input.subject.trim(),
      description: input.description.trim(),
      status: 'open',
    })
    .select('*')
    .single();
  if (error || !data) {
    return { ok: false, error: error?.message || 'Failed to submit ticket.' };
  }
  return {
    ok: true,
    ticket: mapSupportTicketRow(data as Record<string, unknown>),
  };
}

export async function resolveSupportTicketInSupabase(
  ticketId: string,
  status: 'investigating' | 'resolved',
  resolutionNote?: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(ticketId)) return { ok: false };
  const { error } = await supabase
    .from('support_tickets')
    .update({
      status,
      resolution_note: resolutionNote?.trim() || null,
      resolved_at: status === 'resolved' ? new Date().toISOString() : null,
    })
    .eq('id', ticketId);
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function submitKycApplicationInSupabase(
  userId: string,
  input: {
    fullName: string;
    phone: string;
    trade: TradeCategory;
    experienceYears: number;
    cnicNumber: string;
    neighborhoodId: string;
    cnicFrontUrl: string;
    cnicBackUrl: string;
    selfieUrl: string;
    startingRatePkr?: number;
    bioEn?: string;
  }
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(userId)) {
    return { ok: false, error: 'Authenticated Supabase session required.' };
  }

  const area = getNeighborhoodById(input.neighborhoodId);

  const { error: profileError } = await supabase
    .from('profiles')
    .update({
      full_name: input.fullName,
      phone: input.phone,
    })
    .eq('id', userId);

  if (profileError) {
    return { ok: false, error: profileError.message };
  }

  const ratePkr = Math.max(300, Number(input.startingRatePkr) || 700);
  const bioText =
    input.bioEn?.trim() ||
    `${input.experienceYears} years experience in Karachi home repairs.`;

  const { error } = await supabase.from('worker_profiles').upsert(
    {
      id: userId,
      full_name_ur: input.fullName,
      trade: input.trade,
      experience_years: input.experienceYears,
      cnic_number: input.cnicNumber,
      cnic_front_url: input.cnicFrontUrl,
      cnic_back_url: input.cnicBackUrl,
      selfie_url: input.selfieUrl,
      avatar_url: input.selfieUrl,
      kyc_status: 'pending',
      neighborhood_id: input.neighborhoodId,
      starting_rate_pkr: ratePkr,
      bio_en: bioText,
      bio_ur: `کراچی میں ${input.experienceYears} سال کا تجربہ۔`,
      lat: area.lat,
      lng: area.lng,
      location: toPostGisPoint(area.lat, area.lng),
      updated_at: new Date().toISOString(),
    },
    { onConflict: 'id' }
  );

  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminReviewKycRpc(
  workerId: string,
  status: 'verified' | 'rejected',
  note?: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(workerId)) return { ok: false };
  const { error } = await supabase.rpc('admin_review_worker_kyc', {
    p_worker_id: workerId,
    p_status: status,
    p_note: note ?? null,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminSetWorkerSuspensionRpc(
  workerId: string,
  suspended: boolean,
  reason?: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(workerId)) return { ok: false };
  const { error } = await supabase.rpc('admin_set_worker_suspension', {
    p_worker_id: workerId,
    p_suspended: suspended,
    p_reason: reason ?? null,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminGrantWorkerPassRpc(
  workerId: string,
  days: 7 | 14 | 30,
  provider = 'Admin Grant',
  reference?: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(workerId)) return { ok: false };
  const { error } = await supabase.rpc('admin_grant_worker_pass', {
    p_worker_id: workerId,
    p_days: days,
    p_provider: provider,
    p_reference: reference ?? null,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminVerifyPassTransactionRpc(
  txId: string,
  approve: boolean,
  note?: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(txId)) return { ok: false };
  const { error } = await supabase.rpc('admin_verify_pass_transaction', {
    p_tx_id: txId,
    p_approve: approve,
    p_note: note ?? null,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminOverrideJobRpc(
  jobId: string,
  action: 'cancel' | 'reassign' | 'force_complete',
  workerId?: string,
  reason?: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(jobId)) return { ok: false };
  const { error } = await supabase.rpc('admin_override_job', {
    p_job_id: jobId,
    p_action: action,
    p_worker_id: isUuid(workerId) ? workerId : null,
    p_reason: reason ?? null,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminUpdateZoneConfigInSupabase(
  zoneId: string,
  patch: { isActive?: boolean; surgeMultiplier?: number }
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !zoneId) return { ok: false };
  const update: Record<string, unknown> = {
    updated_at: new Date().toISOString(),
  };
  if (typeof patch.isActive === 'boolean') update.is_active = patch.isActive;
  if (typeof patch.surgeMultiplier === 'number') {
    update.surge_multiplier = Math.max(1, Math.min(3, patch.surgeMultiplier));
  }
  const { error } = await supabase
    .from('neighborhood_zones')
    .update(update)
    .eq('id', zoneId);
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminUpdateWorkerDetailsRpc(
  workerId: string,
  patch: {
    fullName?: string;
    trade?: TradeCategory;
    startingRatePkr?: number;
    experienceYears?: number;
    neighborhoodId?: string;
    isOnline?: boolean;
    bioEn?: string;
  }
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(workerId)) return { ok: false };
  const { error } = await supabase.rpc('admin_update_worker_details', {
    p_worker_id: workerId,
    p_full_name: patch.fullName ?? null,
    p_trade: patch.trade ?? null,
    p_starting_rate_pkr: patch.startingRatePkr ?? null,
    p_experience_years: patch.experienceYears ?? null,
    p_neighborhood_id: patch.neighborhoodId ?? null,
    p_is_online: patch.isOnline ?? null,
    p_bio_en: patch.bioEn ?? null,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminUpsertZoneRpc(input: {
  id: string;
  nameEn: string;
  nameUr: string;
  zone: string;
  lat: number;
  lng: number;
  isActive?: boolean;
  surgeMultiplier?: number;
}): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !input.id) return { ok: false };
  const { error } = await supabase.rpc('admin_upsert_zone', {
    p_id: input.id,
    p_name_en: input.nameEn,
    p_name_ur: input.nameUr,
    p_zone: input.zone,
    p_lat: input.lat,
    p_lng: input.lng,
    p_is_active: input.isActive ?? true,
    p_surge_multiplier: input.surgeMultiplier ?? 1.0,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminDeleteReviewRpc(
  reviewId: string,
  reason?: string
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase || !isUuid(reviewId)) return { ok: false };
  const { error } = await supabase.rpc('admin_delete_review', {
    p_review_id: reviewId,
    p_reason: reason ?? 'Removed by admin',
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export async function adminUpdatePlatformSettingsRpc(
  settings: PlatformSettings
): Promise<{ ok: boolean; error?: string }> {
  if (!supabase) return { ok: false };
  const { error } = await supabase.rpc('admin_update_platform_settings', {
    p_auto_dispatch_enabled: settings.autoDispatchEnabled,
    p_dispatch_turn_seconds: settings.dispatchTurnSeconds,
    p_require_kyc_for_bidding: settings.requireKycForBidding,
    p_require_pass_for_bidding: settings.requirePassForBidding,
    p_maintenance_mode: settings.maintenanceMode,
    p_weekly_pass_price_pkr: settings.weeklyPassPricePkr,
    p_monthly_pass_price_pkr: settings.monthlyPassPricePkr,
    p_trial_pass_days: settings.trialPassDays,
    p_pilot_banner_text: settings.pilotBannerText,
    p_nayapay_number: settings.nayapayNumber,
    p_support_whatsapp: settings.supportWhatsapp,
  });
  return error ? { ok: false, error: error.message } : { ok: true };
}

export function subscribeToMarketplaceRealtime(
  onChange: () => void
): () => void {
  if (!supabase) return () => {};
  const client = supabase;
  let debounceTimer: ReturnType<typeof setTimeout> | null = null;

  const scheduleSync = () => {
    if (debounceTimer) clearTimeout(debounceTimer);
    debounceTimer = setTimeout(() => {
      onChange();
    }, 250);
  };

  const channel: RealtimeChannel = client
    .channel('ustadplace-marketplace-realtime')
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'job_requests' },
      scheduleSync
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'job_bids' },
      scheduleSync
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'worker_profiles' },
      scheduleSync
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'reviews' },
      scheduleSync
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'support_tickets' },
      scheduleSync
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'pass_transactions' },
      scheduleSync
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'neighborhood_zones' },
      scheduleSync
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'platform_settings' },
      scheduleSync
    )
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'admin_audit_logs' },
      scheduleSync
    )
    .subscribe();

  return () => {
    if (debounceTimer) clearTimeout(debounceTimer);
    void client.removeChannel(channel);
  };
}
