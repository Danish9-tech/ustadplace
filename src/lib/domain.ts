import type {
  AuthUser,
  JobBid,
  JobRequest,
  KycApplication,
  MarketplaceState,
  TradeCategory,
  WorkerProfile,
} from '../types';

const EARTH_RADIUS_KM = 6371;

export function haversineDistanceKm(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLng / 2) *
      Math.sin(dLng / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return Math.round(EARTH_RADIUS_KM * c * 10) / 10;
}

function sanitizeDisplayName(raw?: string): string | undefined {
  const trimmed = raw?.trim();
  if (!trimmed) return undefined;
  if (trimmed.includes('@')) {
    const cleaned = trimmed
      .split('@')[0]
      ?.replace(/[0-9._-]+/g, ' ')
      .trim();
    if (!cleaned) return undefined;
    return cleaned.replace(/\b\w/g, (ch) => ch.toUpperCase());
  }
  return trimmed;
}

export function resolveAccountDisplayName(
  user: Pick<AuthUser, 'id' | 'name' | 'role' | 'email' | 'phone'>,
  workers: Pick<WorkerProfile, 'id' | 'fullName'>[] = [],
  kycApplications: Pick<KycApplication, 'id' | 'workerId' | 'fullName'>[] = []
): string {
  if (user.role === 'worker') {
    const workerMatch = sanitizeDisplayName(
      workers.find((w) => w.id === user.id)?.fullName
    );
    if (workerMatch) return workerMatch;
    const kycMatch = sanitizeDisplayName(
      kycApplications.find((a) => a.workerId === user.id || a.id === user.id)
        ?.fullName
    );
    if (kycMatch) return kycMatch;
  }
  const cleanName = sanitizeDisplayName(user.name);
  if (cleanName) return cleanName;
  return user.role === 'worker' ? 'Technician' : 'Customer';
}

export function formatPkr(amount: number | null | undefined): string {
  if (amount == null || Number.isNaN(amount)) return 'Ask for Bids';
  return `Rs. ${Math.round(amount).toLocaleString('en-PK')}`;
}

export function normalizePakistaniPhone(raw: string): string {
  const digits = raw.replace(/\D/g, '');
  let local = digits;
  if (digits.startsWith('92') && digits.length === 12) {
    local = digits.slice(2);
  } else if (digits.startsWith('03') && digits.length === 11) {
    local = digits.slice(1);
  } else if (digits.startsWith('3') && digits.length === 10) {
    local = digits;
  } else {
    return raw.trim();
  }
  return `+92 ${local.slice(0, 3)}-${local.slice(3)}`;
}

export function toE164PakistaniPhone(raw: string): string | null {
  const digits = raw.replace(/\D/g, '');
  if (digits.startsWith('923') && digits.length === 12) {
    return `+${digits}`;
  }
  if (digits.startsWith('03') && digits.length === 11) {
    return `+92${digits.slice(1)}`;
  }
  if (digits.startsWith('3') && digits.length === 10) {
    return `+92${digits}`;
  }
  return null;
}

export function validatePakistaniPhone(raw: string): boolean {
  const digits = raw.replace(/\D/g, '');
  if (digits.startsWith('923') && digits.length === 12) return true;
  if (digits.startsWith('03') && digits.length === 11) return true;
  if (digits.startsWith('3') && digits.length === 10) return true;
  return false;
}

export function formatCnic(raw: string): string {
  const digits = raw.replace(/\D/g, '').slice(0, 13);
  if (digits.length <= 5) return digits;
  if (digits.length <= 12) return `${digits.slice(0, 5)}-${digits.slice(5)}`;
  return `${digits.slice(0, 5)}-${digits.slice(5, 12)}-${digits.slice(12)}`;
}

export function validateCnic(raw: string): boolean {
  return /^\d{5}-\d{7}-\d$/.test(formatCnic(raw));
}

export function getPassDaysRemaining(
  passExpiresAt: string | undefined,
  nowMs: number = Date.now()
): number {
  if (!passExpiresAt) return 0;
  const expiry = new Date(passExpiresAt).getTime();
  if (Number.isNaN(expiry) || expiry <= nowMs) return 0;
  return Math.ceil((expiry - nowMs) / (1000 * 60 * 60 * 24));
}

export function extendPassExpiry(
  currentExpiresAt: string | undefined,
  daysToAdd: number,
  nowMs: number = Date.now()
): string {
  const currentMs = currentExpiresAt ? new Date(currentExpiresAt).getTime() : 0;
  const baseMs = Number.isNaN(currentMs) || currentMs < nowMs ? nowMs : currentMs;
  return new Date(baseMs + daysToAdd * 24 * 60 * 60 * 1000).toISOString();
}

export interface NearbyWorkerResult extends WorkerProfile {
  distanceKm: number;
}

export function getBusyWorkerIds(jobs: JobRequest[]): Set<string> {
  const busy = new Set<string>();
  for (const j of jobs) {
    if (
      j.assignedWorkerId &&
      (j.status === 'assigned' || j.status === 'arriving')
    ) {
      busy.add(j.assignedWorkerId);
    }
  }
  return busy;
}

export function getNearbyWorkers(
  workers: WorkerProfile[],
  centerLat: number,
  centerLng: number,
  maxRadiusKm: number = 15,
  tradeFilter?: TradeCategory | 'all'
): NearbyWorkerResult[] {
  return workers
    .filter((w) => {
      if (!w.isOnline || w.isSuspended || w.isBusy) return false;
      if (tradeFilter && tradeFilter !== 'all' && w.trade !== tradeFilter) return false;
      return true;
    })
    .map((w) => ({
      ...w,
      distanceKm: haversineDistanceKm(centerLat, centerLng, w.lat, w.lng),
    }))
    .filter((w) => w.distanceKm <= maxRadiusKm)
    .sort((a, b) => a.distanceKm - b.distanceKm);
}

export function generateFourDigitPin(): string {
  if (typeof crypto !== 'undefined' && typeof crypto.getRandomValues === 'function') {
    const arr = new Uint32Array(1);
    crypto.getRandomValues(arr);
    return String(1000 + (arr[0] % 9000));
  }
  return '4829';
}

export function acceptBidAtomically(
  state: MarketplaceState,
  jobId: string,
  bidId: string
): MarketplaceState {
  const job = state.jobs.find((j) => j.id === jobId);
  const targetBid = state.bids.find((b) => b.id === bidId && b.jobId === jobId);
  if (!job || !targetBid) return state;
  if (job.status !== 'open') return state;

  const busyIds = getBusyWorkerIds(state.jobs);
  const targetWorker = state.workers.find((w) => w.id === targetBid.workerId);
  if (targetWorker?.isBusy || busyIds.has(targetBid.workerId)) {
    return state;
  }

  const startPin = job.startPin || generateFourDigitPin();

  const updatedJobs = state.jobs.map((j) =>
    j.id === jobId
      ? {
          ...j,
          status: 'arriving' as const,
          acceptedBidId: bidId,
          assignedWorkerId: targetBid.workerId,
          workerProgressPct: 25,
          startPin,
        }
      : j
  );

  const updatedWorkers = state.workers.map((w) =>
    w.id === targetBid.workerId ? { ...w, isBusy: true } : w
  );

  const updatedBids: JobBid[] = state.bids.map((b) => {
    if (b.jobId !== jobId) return b;
    if (b.id === bidId) return { ...b, status: 'accepted' };
    return { ...b, status: 'rejected' };
  });

  return {
    ...state,
    jobs: updatedJobs,
    workers: updatedWorkers,
    bids: updatedBids,
  };
}

export function declineBid(
  state: MarketplaceState,
  bidId: string
): MarketplaceState {
  return {
    ...state,
    bids: state.bids.map((b) =>
      b.id === bidId && b.status === 'pending' ? { ...b, status: 'rejected' } : b
    ),
  };
}

export function completeJobAndRate(
  state: MarketplaceState,
  jobId: string,
  rating: number,
  tags: string[],
  comment: string,
  nowIso: string = new Date().toISOString()
): MarketplaceState {
  const job = state.jobs.find((j) => j.id === jobId);
  if (!job || !job.assignedWorkerId) return state;

  const clampedRating = Math.max(1, Math.min(5, Math.round(rating)));
  const reviewId = `rev_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`;

  const updatedJobs = state.jobs.map((j) =>
    j.id === jobId
      ? {
          ...j,
          status: 'completed' as const,
          workerProgressPct: 100,
          completedAt: j.completedAt ?? nowIso,
          reviewed: true,
        }
      : j
  );

  const remainingBusyIds = getBusyWorkerIds(updatedJobs);
  const updatedWorkers = state.workers.map((w) => {
    if (w.id !== job.assignedWorkerId) return w;
    const prevTotal = w.rating * w.reviewCount;
    const nextCount = w.reviewCount + 1;
    const nextRating = Math.round(((prevTotal + clampedRating) / nextCount) * 10) / 10;
    return {
      ...w,
      rating: nextRating,
      reviewCount: nextCount,
      completedJobs: job.status === 'completed' ? w.completedJobs : w.completedJobs + 1,
      isBusy: remainingBusyIds.has(w.id),
    };
  });

  const newReview = {
    id: reviewId,
    jobId,
    workerId: job.assignedWorkerId,
    customerName: job.customerName,
    rating: clampedRating,
    tags,
    comment: comment.trim(),
    createdAt: nowIso,
  };

  return {
    ...state,
    jobs: updatedJobs,
    workers: updatedWorkers,
    reviews: [newReview, ...state.reviews],
  };
}

export function approveKycApplication(
  state: MarketplaceState,
  applicationId: string,
  neighborhoodCoords: { lat: number; lng: number },
  nowMs: number = Date.now()
): MarketplaceState {
  const app = state.kycApplications.find((a) => a.id === applicationId);
  if (!app) return state;

  const trialExpiry = extendPassExpiry(undefined, 30, nowMs);
  const nowIso = new Date(nowMs).toISOString();

  const existingWorker = app.workerId
    ? state.workers.find((w) => w.id === app.workerId)
    : state.workers.find((w) => w.cnicNumber === app.cnicNumber);

  let updatedWorkers: WorkerProfile[];
  let linkedWorkerId: string;

  if (existingWorker) {
    linkedWorkerId = existingWorker.id;
    updatedWorkers = state.workers.map((w) =>
      w.id === existingWorker.id
        ? {
            ...w,
            fullName: app.fullName,
            trade: app.trade,
            experienceYears: app.experienceYears,
            cnicNumber: app.cnicNumber,
            kycStatus: 'verified',
            isOnline: true,
            passExpiresAt: extendPassExpiry(w.passExpiresAt, 30, nowMs),
          }
        : w
    );
  } else {
    linkedWorkerId = `wrk_${Date.now()}_${Math.random().toString(36).slice(2, 5)}`;
    const newWorker: WorkerProfile = {
      id: linkedWorkerId,
      fullName: app.fullName,
      fullNameUr: app.fullName,
      phone: app.phone,
      trade: app.trade,
      experienceYears: app.experienceYears,
      cnicNumber: app.cnicNumber,
      kycStatus: 'verified',
      isOnline: true,
      rating: 5.0,
      reviewCount: 1,
      completedJobs: 0,
      startingRatePkr: 700,
      neighborhoodId: app.neighborhoodId,
      lat: neighborhoodCoords.lat + 0.004,
      lng: neighborhoodCoords.lng - 0.003,
      avatarUrl: app.selfieUrl.startsWith('data:image/') || app.selfieUrl.startsWith('/src/')
        ? app.selfieUrl
        : undefined,
      passExpiresAt: trialExpiry,
      bioEn: `${app.experienceYears} years experience in Karachi home repairs.`,
      bioUr: `کراچی میں ${app.experienceYears} سال کا تجربہ۔`,
    };
    updatedWorkers = [newWorker, ...state.workers];
  }

  const updatedApps = state.kycApplications.map((a) =>
    a.id === applicationId
      ? {
          ...a,
          workerId: linkedWorkerId,
          status: 'verified' as const,
          reviewedAt: nowIso,
          reviewNote: 'CNIC verified — 30-Day Free Zero-Commission Trial granted.',
        }
      : a
  );

  return {
    ...state,
    workers: updatedWorkers,
    kycApplications: updatedApps,
  };
}

export function rejectKycApplication(
  state: MarketplaceState,
  applicationId: string,
  reason: string = 'CNIC photo unclear — please re-submit clear front/back images.',
  nowIso: string = new Date().toISOString()
): MarketplaceState {
  const app = state.kycApplications.find((a) => a.id === applicationId);
  if (!app) return state;

  const updatedApps = state.kycApplications.map((a) =>
    a.id === applicationId
      ? {
          ...a,
          status: 'rejected' as const,
          reviewedAt: nowIso,
          reviewNote: reason,
        }
      : a
  );

  const updatedWorkers = app.workerId
    ? state.workers.map((w) =>
        w.id === app.workerId ? { ...w, kycStatus: 'rejected' as const, isOnline: false } : w
      )
    : state.workers;

  return {
    ...state,
    workers: updatedWorkers,
    kycApplications: updatedApps,
  };
}

export function toTelHref(phone: string): string {
  const digits = phone.replace(/[^\d+]/g, '');
  return `tel:${digits}`;
}

export function buildDirectWhatsAppUrl(phone: string, message: string): string {
  const digits = phone.replace(/\D/g, '');
  const international = digits.startsWith('0') ? `92${digits.slice(1)}` : digits;
  return `https://wa.me/${international}?text=${encodeURIComponent(message)}`;
}

export function buildFamilySafetyCardText(
  job: JobRequest,
  worker: WorkerProfile,
  neighborhoodName: string,
  acceptedAmountPkr?: number
): string {
  const cnicMask = worker.cnicNumber
    ? `${worker.cnicNumber.slice(0, 6)}*****-${worker.cnicNumber.slice(-1)}`
    : 'Verified';
  return [
    'UstadPlace Family Safety Card',
    `Technician: ${worker.fullName}`,
    `Trade: ${worker.trade.replace('_', ' ').toUpperCase()}`,
    `CNIC Status: ${worker.kycStatus === 'verified' ? 'NADRA CNIC Verified' : 'Pending'} (${cnicMask})`,
    `Phone: ${worker.phone}`,
    `Job: ${job.titleEn}`,
    `Location: ${neighborhoodName}${job.addressNote ? ` — ${job.addressNote}` : ''}`,
    acceptedAmountPkr ? `Agreed Cash Fare: Rs. ${acceptedAmountPkr.toLocaleString('en-PK')}` : '',
    `Live Map Pin: https://www.google.com/maps/search/?api=1&query=${job.lat},${job.lng}`,
  ]
    .filter(Boolean)
    .join('\n');
}

export function buildFamilySafetyWhatsAppUrl(
  job: JobRequest,
  worker: WorkerProfile,
  neighborhoodName: string,
  acceptedAmountPkr?: number
): string {
  const text = buildFamilySafetyCardText(job, worker, neighborhoodName, acceptedAmountPkr);
  return `https://wa.me/?text=${encodeURIComponent(text)}`;
}

export function buildGoogleMapsUrl(lat: number, lng: number): string {
  const safeLat = Number(lat) || 24.9056;
  const safeLng = Number(lng) || 67.0822;
  return `https://www.google.com/maps/dir/?api=1&destination=${safeLat},${safeLng}`;
}

export interface OpsMetricsSummary {
  onlineWorkers: number;
  suspendedWorkers: number;
  activePasses: number;
  openJobs: number;
  arrivingJobs: number;
  completedJobs: number;
  cancelledJobs: number;
  fillRatePct: number;
  gmvPkr: number;
  verifiedPassRevenuePkr: number;
  pendingPassTxCount: number;
  openTicketsCount: number;
  criticalSosCount: number;
  tradeBreakdown: Array<{ trade: TradeCategory; jobs: number; onlineWorkers: number }>;
  zoneBreakdown: Array<{
    neighborhoodId: string;
    openJobs: number;
    onlineWorkers: number;
    supplyRatio: 'shortage' | 'balanced' | 'surplus';
  }>;
}

export function computeOpsMetrics(
  state: MarketplaceState,
  nowMs: number = Date.now()
): OpsMetricsSummary {
  const onlineWorkers = state.workers.filter(
    (w) => w.isOnline && !w.isSuspended
  ).length;
  const suspendedWorkers = state.workers.filter((w) => w.isSuspended).length;
  const activePasses = state.workers.filter(
    (w) => !w.isSuspended && getPassDaysRemaining(w.passExpiresAt, nowMs) > 0
  ).length;

  const openJobs = state.jobs.filter((j) => j.status === 'open').length;
  const arrivingJobs = state.jobs.filter(
    (j) => j.status === 'arriving' || j.status === 'assigned'
  ).length;
  const completedJobs = state.jobs.filter((j) => j.status === 'completed').length;
  const cancelledJobs = state.jobs.filter((j) => j.status === 'cancelled').length;
  const assignedOrDone = arrivingJobs + completedJobs;
  const fillRatePct =
    state.jobs.length > 0
      ? Math.round((assignedOrDone / state.jobs.length) * 100)
      : 0;

  const bidAmountById = new Map(state.bids.map((b) => [b.id, b.amountPkr]));
  const gmvPkr = state.jobs.reduce((sum, job) => {
    if (job.status === 'cancelled') return sum;
    const bidAmt = job.acceptedBidId ? bidAmountById.get(job.acceptedBidId) : undefined;
    return sum + (bidAmt ?? job.offerPricePkr ?? 0);
  }, 0);

  const passTxs = state.passTransactions ?? [];
  const verifiedPassRevenuePkr = passTxs
    .filter((tx) => tx.status === 'verified')
    .reduce((sum, tx) => sum + tx.amountPkr, 0);
  const pendingPassTxCount = passTxs.filter((tx) => tx.status === 'pending').length;

  const tickets = state.supportTickets ?? [];
  const openTickets = tickets.filter((t) => t.status !== 'resolved');
  const criticalSosCount = openTickets.filter((t) => t.category === 'sos').length;

  const trades: TradeCategory[] = [
    'plumber',
    'sanitary',
    'carpenter',
    'electrician',
    'ac_tech',
    'painter',
  ];
  const tradeBreakdown = trades.map((trade) => ({
    trade,
    jobs: state.jobs.filter((j) => j.trade === trade).length,
    onlineWorkers: state.workers.filter(
      (w) => w.trade === trade && w.isOnline && !w.isSuspended
    ).length,
  }));

  const zoneIds = new Set<string>([
    ...state.workers.map((w) => w.neighborhoodId),
    ...state.jobs.map((j) => j.neighborhoodId),
    ...(state.neighborhoodZones ?? []).map((z) => z.id),
  ]);

  const zoneBreakdown = Array.from(zoneIds).map((neighborhoodId) => {
    const zOpen = state.jobs.filter(
      (j) => j.neighborhoodId === neighborhoodId && j.status === 'open'
    ).length;
    const zWorkers = state.workers.filter(
      (w) => w.neighborhoodId === neighborhoodId && w.isOnline && !w.isSuspended
    ).length;
    const supplyRatio: 'shortage' | 'balanced' | 'surplus' =
      zOpen > zWorkers ? 'shortage' : zWorkers > zOpen + 1 ? 'surplus' : 'balanced';
    return {
      neighborhoodId,
      openJobs: zOpen,
      onlineWorkers: zWorkers,
      supplyRatio,
    };
  });

  return {
    onlineWorkers,
    suspendedWorkers,
    activePasses,
    openJobs,
    arrivingJobs,
    completedJobs,
    cancelledJobs,
    fillRatePct,
    gmvPkr,
    verifiedPassRevenuePkr,
    pendingPassTxCount,
    openTicketsCount: openTickets.length,
    criticalSosCount,
    tradeBreakdown,
    zoneBreakdown,
  };
}

export const DISPATCH_TURN_SECONDS = 10;
export const DISPATCH_MAX_RADIUS_KM = 15;

export interface JobDispatchState {
  eligibleWorkers: { worker: WorkerProfile; distanceKm: number }[];
  activeTargetWorker: WorkerProfile | null;
  activeDistanceKm: number | null;
  isSingleOnlineContinuous: boolean;
  turnIndex: number;
  turnSecondsRemaining: number;
}

export function getJobDispatchState(
  job: JobRequest,
  workers: WorkerProfile[],
  bids: JobBid[],
  nowMs: number = Date.now(),
  options?: {
    busyWorkerIds?: Set<string>;
    skippedWorkerIds?: Set<string>;
    turnSeconds?: number;
    maxRadiusKm?: number;
  }
): JobDispatchState {
  if (job.status !== 'open') {
    return {
      eligibleWorkers: [],
      activeTargetWorker: null,
      activeDistanceKm: null,
      isSingleOnlineContinuous: false,
      turnIndex: 0,
      turnSecondsRemaining: 0,
    };
  }

  const turnSeconds = options?.turnSeconds ?? DISPATCH_TURN_SECONDS;
  const maxRadiusKm = options?.maxRadiusKm ?? DISPATCH_MAX_RADIUS_KM;
  const busyIds = options?.busyWorkerIds;
  const skippedIds = options?.skippedWorkerIds;
  const alreadyBidWorkerIds = new Set(
    bids.filter((b) => b.jobId === job.id).map((b) => b.workerId)
  );

  const eligibleWorkers = workers
    .filter((w) => {
      if (w.kycStatus !== 'verified') return false;
      if (!w.isOnline || w.isSuspended || w.isBusy || busyIds?.has(w.id)) {
        return false;
      }
      if (getPassDaysRemaining(w.passExpiresAt, nowMs) <= 0) return false;
      if (alreadyBidWorkerIds.has(w.id)) return false;
      if (skippedIds?.has(w.id)) return false;
      if (job.directWorkerId) {
        return w.id === job.directWorkerId;
      }
      if (w.trade !== job.trade) return false;
      return true;
    })
    .map((worker) => ({
      worker,
      distanceKm: haversineDistanceKm(job.lat, job.lng, worker.lat, worker.lng),
    }))
    .filter(
      (entry) => Boolean(job.directWorkerId) || entry.distanceKm <= maxRadiusKm
    )
    .sort((a, b) => {
      if (a.distanceKm !== b.distanceKm) return a.distanceKm - b.distanceKm;
      return a.worker.id.localeCompare(b.worker.id);
    });

  if (eligibleWorkers.length === 0) {
    return {
      eligibleWorkers: [],
      activeTargetWorker: null,
      activeDistanceKm: null,
      isSingleOnlineContinuous: false,
      turnIndex: 0,
      turnSecondsRemaining: 0,
    };
  }

  const isSingleOnlineContinuous = eligibleWorkers.length === 1;
  const createdMs = new Date(job.createdAt).getTime();
  const elapsedSec = Number.isNaN(createdMs)
    ? 0
    : Math.max(0, Math.floor((nowMs - createdMs) / 1000));

  const turnIndex = isSingleOnlineContinuous
    ? 0
    : Math.floor(elapsedSec / turnSeconds) % eligibleWorkers.length;

  const turnSecondsRemaining = isSingleOnlineContinuous
    ? turnSeconds
    : turnSeconds - (elapsedSec % turnSeconds);

  const active = eligibleWorkers[turnIndex];
  return {
    eligibleWorkers,
    activeTargetWorker: active.worker,
    activeDistanceKm: active.distanceKm,
    isSingleOnlineContinuous,
    turnIndex,
    turnSecondsRemaining,
  };
}
