import { useEffect, useState } from 'react';
import type {
  AdminAuditLog,
  AuthUser,
  JobBid,
  JobRequest,
  KycApplication,
  Language,
  MarketplaceState,
  NeighborhoodZoneConfig,
  PassTransaction,
  PlatformSettings,
  SupportTicket,
  TradeCategory,
  UserRole,
} from '../types';
import {
  acceptBidAtomically,
  approveKycApplication,
  completeJobAndRate,
  declineBid,
  extendPassExpiry,
  rejectKycApplication,
} from './domain';
import {
  DEFAULT_NEIGHBORHOOD_ID,
  getNeighborhoodById,
  KARACHI_NEIGHBORHOODS,
} from './i18n';
import { createInitialSeedState } from './seedData';
import { isSupabaseConfigured, SUPABASE_CONFIG } from './supabase';
import {
  acceptBidInSupabase,
  adminDeleteReviewRpc,
  adminGrantWorkerPassRpc,
  adminOverrideJobRpc,
  adminReviewKycRpc,
  adminSetWorkerSuspensionRpc,
  adminUpdatePlatformSettingsRpc,
  adminUpdateWorkerDetailsRpc,
  adminUpdateZoneConfigInSupabase,
  adminUpsertZoneRpc,
  adminVerifyPassTransactionRpc,
  createJobInSupabase,
  createSupportTicketInSupabase,
  declineBidInSupabase,
  fetchMarketplaceSnapshot,
  isUuid,
  markJobCompletedInSupabase,
  resolveSupportTicketInSupabase,
  submitBidInSupabase,
  submitKycApplicationInSupabase,
  submitPassTransactionInSupabase,
  submitReviewInSupabase,
  toggleWorkerOnlineInSupabase,
  updateJobLocationInSupabase,
  updateJobProgressInSupabase,
  updateWorkerLocationInSupabase,
  updateWorkerProfileInSupabase,
  verifyJobStartPinInSupabase,
} from './supabaseMarketplace';

export { SUPABASE_CONFIG };

export interface SyncMeta {
  status: 'idle' | 'syncing' | 'synced' | 'error';
  lastSyncedAt?: string;
  error: string | null;
}

function generateLocalId(prefix: string): string {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return `${prefix}_${crypto.randomUUID()}`;
  }
  return `${prefix}_${Date.now()}`;
}

function createEmptyLiveState(
  base?: Partial<MarketplaceState>
): MarketplaceState {
  return {
    language: base?.language ?? 'en',
    selectedNeighborhoodId:
      base?.selectedNeighborhoodId &&
      KARACHI_NEIGHBORHOODS.some((n) => n.id === base.selectedNeighborhoodId)
        ? base.selectedNeighborhoodId
        : DEFAULT_NEIGHBORHOOD_ID,
    activeWorkerId: isUuid(base?.activeWorkerId) ? base!.activeWorkerId! : '',
    authUser: base?.authUser ?? null,
    workers: Array.isArray(base?.workers)
      ? base!.workers.filter((w) => isUuid(w.id))
      : [],
    jobs: Array.isArray(base?.jobs) ? base!.jobs.filter((j) => isUuid(j.id)) : [],
    bids: Array.isArray(base?.bids) ? base!.bids.filter((b) => isUuid(b.id)) : [],
    reviews: Array.isArray(base?.reviews)
      ? base!.reviews.filter((r) => isUuid(r.id))
      : [],
    kycApplications: Array.isArray(base?.kycApplications)
      ? base!.kycApplications.filter((k) => isUuid(k.id))
      : [],
    supportTickets: Array.isArray(base?.supportTickets)
      ? base!.supportTickets.filter((t) => isUuid(t.id))
      : [],
    passTransactions: Array.isArray(base?.passTransactions)
      ? base!.passTransactions.filter((tx) => isUuid(tx.id))
      : [],
    adminAuditLogs: Array.isArray(base?.adminAuditLogs)
      ? base!.adminAuditLogs.filter((l) => isUuid(l.id))
      : [],
    neighborhoodZones:
      Array.isArray(base?.neighborhoodZones) && base!.neighborhoodZones.length > 0
        ? base!.neighborhoodZones
        : KARACHI_NEIGHBORHOODS.map((n) => ({
            ...n,
            isActive: true,
            surgeMultiplier: 1.0,
          })),
  };
}

const STORAGE_KEY = 'karachiustad_marketplace_state_v1';
const CHANNEL_NAME = 'karachiustad_realtime_sync_v1';

type Listener = () => void;

class KarachiUstadStore {
  private state: MarketplaceState;
  private syncMeta: SyncMeta = { status: 'idle', error: null };
  private listeners = new Set<Listener>();
  private channel: BroadcastChannel | null = null;

  constructor() {
    this.state = this.loadState();

    if (typeof window !== 'undefined') {
      if ('BroadcastChannel' in window) {
        this.channel = new BroadcastChannel(CHANNEL_NAME);
        this.channel.onmessage = (event) => {
          if (event.data && event.data.type === 'STATE_SYNC' && event.data.payload) {
            this.state = event.data.payload;
            this.emit();
          }
        };
      }

      window.addEventListener('storage', (event) => {
        if (event.key === STORAGE_KEY && event.newValue) {
          try {
            this.state = JSON.parse(event.newValue);
            this.emit();
          } catch {
            // ignore corrupted cross-tab payload
          }
        }
      });
    }
  }

  private loadState(): MarketplaceState {
    const liveMode = isSupabaseConfigured();
    if (typeof window === 'undefined') {
      return liveMode ? createEmptyLiveState() : createInitialSeedState();
    }
    try {
      const raw = window.localStorage.getItem(STORAGE_KEY);
      if (!raw) {
        const initial = liveMode
          ? createEmptyLiveState()
          : createInitialSeedState();
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify(initial));
        return initial;
      }
      const parsed = JSON.parse(raw) as MarketplaceState;
      if (!Array.isArray(parsed.workers) || !Array.isArray(parsed.jobs)) {
        const initial = liveMode
          ? createEmptyLiveState()
          : createInitialSeedState();
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify(initial));
        return initial;
      }
      if (liveMode) {
        const sanitized = createEmptyLiveState(parsed);
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify(sanitized));
        return sanitized;
      }
      if (
        !Array.isArray(parsed.supportTickets) ||
        !Array.isArray(parsed.passTransactions) ||
        !Array.isArray(parsed.adminAuditLogs) ||
        !Array.isArray(parsed.neighborhoodZones)
      ) {
        const seed = createInitialSeedState();
        const patched: MarketplaceState = {
          ...parsed,
          supportTickets: Array.isArray(parsed.supportTickets)
            ? parsed.supportTickets
            : seed.supportTickets,
          passTransactions: Array.isArray(parsed.passTransactions)
            ? parsed.passTransactions
            : seed.passTransactions,
          adminAuditLogs: Array.isArray(parsed.adminAuditLogs)
            ? parsed.adminAuditLogs
            : seed.adminAuditLogs,
          neighborhoodZones: Array.isArray(parsed.neighborhoodZones)
            ? parsed.neighborhoodZones
            : seed.neighborhoodZones,
        };
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify(patched));
        return patched;
      }
      return parsed;
    } catch {
      return liveMode ? createEmptyLiveState() : createInitialSeedState();
    }
  }

  private persist(next: MarketplaceState) {
    this.state = next;
    if (typeof window !== 'undefined') {
      try {
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify(next));
      } catch {
        // quota exceeded with large photos — keep in-memory state responsive
      }
      try {
        this.channel?.postMessage({ type: 'STATE_SYNC', payload: next });
      } catch {
        // ignore channel errors
      }
    }
    this.emit();
  }

  private emit() {
    this.listeners.forEach((fn) => fn());
  }

  subscribe = (listener: Listener) => {
    this.listeners.add(listener);
    return () => {
      this.listeners.delete(listener);
    };
  };

  getState = (): MarketplaceState => this.state;

  getSyncMeta = (): SyncMeta => this.syncMeta;

  private setSyncMeta(next: SyncMeta) {
    this.syncMeta = next;
    this.emit();
  }

  syncFromSupabase = async (options?: {
    userId?: string;
    role?: UserRole;
  }): Promise<void> => {
    if (!isSupabaseConfigured()) return;
    const userId = options?.userId ?? this.state.authUser?.id;
    const role = options?.role ?? this.state.authUser?.role;
    const area = getNeighborhoodById(this.state.selectedNeighborhoodId);

    this.setSyncMeta({
      ...this.syncMeta,
      status: 'syncing',
      error: null,
    });

    try {
      const snapshot = await fetchMarketplaceSnapshot({
        centerLat: area.lat,
        centerLng: area.lng,
        userId: isUuid(userId) ? userId : undefined,
        role,
      });

      if (!snapshot) {
        this.setSyncMeta({ status: 'idle', error: null });
        return;
      }

      const workers = snapshot.workers;
      const jobs = snapshot.jobs;
      const bids = snapshot.bids;
      const reviews = snapshot.reviews;
      const kycApplications = snapshot.kycApplications;
      const supportTickets = snapshot.supportTickets;
      const passTransactions = snapshot.passTransactions;
      const adminAuditLogs = snapshot.adminAuditLogs;
      const neighborhoodZones =
        snapshot.neighborhoodZones.length > 0
          ? snapshot.neighborhoodZones
          : this.state.neighborhoodZones;
      const platformSettings =
        snapshot.platformSettings ?? this.state.platformSettings;
      const userAccounts = snapshot.userAccounts;

      const hasOwnWorkerProfile =
        isUuid(userId) && snapshot.workers.some((w) => w.id === userId);

      this.persist({
        ...this.state,
        activeWorkerId:
          role === 'worker' && hasOwnWorkerProfile && userId
            ? userId
            : this.state.activeWorkerId,
        workers,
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
      });

      this.setSyncMeta({
        status: 'synced',
        lastSyncedAt: new Date().toISOString(),
        error: null,
      });
    } catch (err) {
      this.setSyncMeta({
        ...this.syncMeta,
        status: 'error',
        error:
          err instanceof Error ? err.message : 'Unable to sync with Supabase.',
      });
    }
  };

  setLanguage = (language: Language) => {
    this.persist({ ...this.state, language });
  };

  toggleLanguage = () => {
    this.setLanguage(this.state.language === 'en' ? 'ur' : 'en');
  };

  setAuthUser = (authUser: AuthUser | null) => {
    this.persist({ ...this.state, authUser });
  };

  setSelectedNeighborhood = (neighborhoodId: string) => {
    this.persist({ ...this.state, selectedNeighborhoodId: neighborhoodId });
  };

  setActiveWorkerId = (workerId: string) => {
    this.persist({ ...this.state, activeWorkerId: workerId });
  };

  private reportSyncResult(res: { ok: boolean; error?: string }) {
    if (!res.ok && res.error) {
      this.setSyncMeta({
        ...this.syncMeta,
        status: 'error',
        error: res.error,
      });
    } else if (res.ok) {
      this.setSyncMeta({
        status: 'synced',
        lastSyncedAt: new Date().toISOString(),
        error: null,
      });
    }
  }

  toggleWorkerOnline = (workerId: string, forceState?: boolean) => {
    let nextOnline = false;
    let nextLat: number | undefined;
    let nextLng: number | undefined;
    const workers = this.state.workers.map((w) => {
      if (w.id !== workerId) return w;
      nextOnline = forceState !== undefined ? forceState : !w.isOnline;
      nextLat = w.lat;
      nextLng = w.lng;
      return { ...w, isOnline: nextOnline };
    });
    this.persist({ ...this.state, workers });

    if (isSupabaseConfigured() && isUuid(workerId)) {
      void toggleWorkerOnlineInSupabase(workerId, nextOnline, nextLat, nextLng).then(
        (res) => this.reportSyncResult(res)
      );
    }
  };

  updateWorkerLocation = (workerId: string, lat: number, lng: number) => {
    const workers = this.state.workers.map((w) =>
      w.id === workerId ? { ...w, lat, lng } : w
    );
    this.persist({ ...this.state, workers });

    if (isSupabaseConfigured() && isUuid(workerId)) {
      void updateWorkerLocationInSupabase(workerId, lat, lng).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  updateWorkerProfile = (
    workerId: string,
    patch: {
      fullName?: string;
      fullNameUr?: string;
      neighborhoodId?: string;
      startingRatePkr?: number;
      experienceYears?: number;
      bioEn?: string;
      bioUr?: string;
    }
  ) => {
    const nextArea = patch.neighborhoodId
      ? getNeighborhoodById(patch.neighborhoodId)
      : null;

    const workers = this.state.workers.map((w) => {
      if (w.id !== workerId) return w;
      return {
        ...w,
        ...(patch.fullName?.trim() ? { fullName: patch.fullName.trim() } : {}),
        ...(patch.fullNameUr?.trim()
          ? { fullNameUr: patch.fullNameUr.trim() }
          : {}),
        ...(patch.neighborhoodId ? { neighborhoodId: patch.neighborhoodId } : {}),
        ...(nextArea ? { lat: nextArea.lat, lng: nextArea.lng } : {}),
        ...(typeof patch.startingRatePkr === 'number' &&
        patch.startingRatePkr >= 300
          ? { startingRatePkr: Math.round(patch.startingRatePkr) }
          : {}),
        ...(typeof patch.experienceYears === 'number' &&
        patch.experienceYears >= 0
          ? { experienceYears: Math.round(patch.experienceYears) }
          : {}),
        ...(typeof patch.bioEn === 'string' ? { bioEn: patch.bioEn.trim() } : {}),
        ...(typeof patch.bioUr === 'string' ? { bioUr: patch.bioUr.trim() } : {}),
      };
    });
    this.persist({ ...this.state, workers });

    if (isSupabaseConfigured() && isUuid(workerId)) {
      void updateWorkerProfileInSupabase(workerId, {
        ...patch,
        ...(nextArea ? { lat: nextArea.lat, lng: nextArea.lng } : {}),
      }).then((res) => this.reportSyncResult(res));
    }
  };

  nudgeOnlineWorkerPositions = () => {
    if (isSupabaseConfigured()) return;
    const workers = this.state.workers.map((w, idx) => {
      if (!w.isOnline) return w;
      const angle = (Date.now() / 6000 + idx * 1.7) % (Math.PI * 2);
      const dLat = Math.sin(angle) * 0.00045;
      const dLng = Math.cos(angle) * 0.00045;
      return {
        ...w,
        lat: Number((w.lat + dLat).toFixed(5)),
        lng: Number((w.lng + dLng).toFixed(5)),
      };
    });
    this.state = { ...this.state, workers };
    this.emit();
  };

  createJob = (
    input: Omit<JobRequest, 'id' | 'status' | 'createdAt' | 'lat' | 'lng'> & {
      lat?: number;
      lng?: number;
    }
  ): JobRequest => {
    const area = getNeighborhoodById(input.neighborhoodId);
    const hasExactCoords =
      typeof input.lat === 'number' && typeof input.lng === 'number';
    const newJob: JobRequest = {
      ...input,
      id: generateLocalId('job'),
      lat: hasExactCoords ? input.lat! : area.lat + (Math.random() - 0.5) * 0.003,
      lng: hasExactCoords ? input.lng! : area.lng + (Math.random() - 0.5) * 0.003,
      status: 'open',
      createdAt: new Date().toISOString(),
    };
    this.persist({
      ...this.state,
      selectedNeighborhoodId: input.neighborhoodId,
      jobs: [newJob, ...this.state.jobs],
    });
    return newJob;
  };

  createJobAsync = async (
    input: Omit<JobRequest, 'id' | 'status' | 'createdAt' | 'lat' | 'lng'> & {
      lat?: number;
      lng?: number;
    }
  ): Promise<JobRequest> => {
    const area = getNeighborhoodById(input.neighborhoodId);
    const hasExactCoords =
      typeof input.lat === 'number' && typeof input.lng === 'number';
    const draftJob: JobRequest = {
      ...input,
      id: generateLocalId('job'),
      lat: hasExactCoords ? input.lat! : area.lat + (Math.random() - 0.5) * 0.003,
      lng: hasExactCoords ? input.lng! : area.lng + (Math.random() - 0.5) * 0.003,
      status: 'open',
      createdAt: new Date().toISOString(),
    };

    const userId = this.state.authUser?.id;
    if (isSupabaseConfigured() && isUuid(userId)) {
      const res = await createJobInSupabase(draftJob, userId);
      if (res.ok && res.job) {
        this.persist({
          ...this.state,
          selectedNeighborhoodId: input.neighborhoodId,
          jobs: [
            res.job,
            ...this.state.jobs.filter((j) => j.id !== res.job!.id),
          ],
        });
        this.reportSyncResult({ ok: true });
        return res.job;
      }
      this.reportSyncResult(res);
    }

    this.persist({
      ...this.state,
      selectedNeighborhoodId: input.neighborhoodId,
      jobs: [draftJob, ...this.state.jobs],
    });
    return draftJob;
  };

  submitBid = (input: {
    jobId: string;
    workerId: string;
    amountPkr: number;
    etaMinutes: number;
    note?: string;
  }): JobBid | null => {
    const job = this.state.jobs.find((j) => j.id === input.jobId);
    if (!job || job.status !== 'open') return null;

    const existing = this.state.bids.find(
      (b) =>
        b.jobId === input.jobId &&
        b.workerId === input.workerId &&
        b.status === 'pending'
    );

    if (existing) {
      const updatedBids = this.state.bids.map((b) =>
        b.id === existing.id
          ? {
              ...b,
              amountPkr: input.amountPkr,
              etaMinutes: input.etaMinutes,
              note: input.note,
              createdAt: new Date().toISOString(),
            }
          : b
      );
      this.persist({ ...this.state, bids: updatedBids });
      if (isSupabaseConfigured() && isUuid(input.jobId) && isUuid(input.workerId)) {
        void submitBidInSupabase(input).then((res) => this.reportSyncResult(res));
      }
      return { ...existing, amountPkr: input.amountPkr, etaMinutes: input.etaMinutes };
    }

    const newBid: JobBid = {
      id: generateLocalId('bid'),
      jobId: input.jobId,
      workerId: input.workerId,
      amountPkr: Math.max(300, Math.round(input.amountPkr)),
      etaMinutes: input.etaMinutes,
      note: input.note?.trim(),
      status: 'pending',
      createdAt: new Date().toISOString(),
    };

    this.persist({
      ...this.state,
      bids: [newBid, ...this.state.bids],
    });

    if (isSupabaseConfigured() && isUuid(input.jobId) && isUuid(input.workerId)) {
      void submitBidInSupabase(input).then((res) => {
        if (res.ok && res.bid) {
          this.persist({
            ...this.state,
            bids: this.state.bids.map((b) => (b.id === newBid.id ? res.bid! : b)),
          });
        }
        this.reportSyncResult(res);
      });
    }
    return newBid;
  };

  simulateIncomingBid = (jobId: string): JobBid | null => {
    const job = this.state.jobs.find((j) => j.id === jobId);
    if (!job || job.status !== 'open') return null;

    const existingWorkerIds = new Set(
      this.state.bids.filter((b) => b.jobId === jobId).map((b) => b.workerId)
    );

    const matchingTrade = this.state.workers.filter(
      (w) => w.isOnline && w.trade === job.trade && !existingWorkerIds.has(w.id)
    );
    const anyOnline = this.state.workers.filter(
      (w) => w.isOnline && !existingWorkerIds.has(w.id)
    );
    const pool =
      matchingTrade.length > 0
        ? matchingTrade
        : anyOnline.length > 0
        ? anyOnline
        : this.state.workers;

    const chosen = pool[Math.floor(Math.random() * pool.length)];
    if (!chosen) return null;

    const baseOffer = job.offerPricePkr ?? job.estimatedMinPkr ?? chosen.startingRatePkr;
    const varianceOptions = [0, 100, 200, -100, 300];
    const variance =
      varianceOptions[Math.floor(Math.random() * varianceOptions.length)];
    const amountPkr = Math.max(500, Math.round((baseOffer + variance) / 50) * 50);
    const etaChoices = [12, 15, 20, 25, 30];
    const etaMinutes = etaChoices[Math.floor(Math.random() * etaChoices.length)];

    const notes = [
      'Nearby with full toolkit, can start immediately.',
      'CNIC verified ustad — transparent rate, no hidden charges.',
      'Free inspection on arrival, quality parts available.',
      'Just finished a job 1 km away, heading right over.',
    ];

    return this.submitBid({
      jobId,
      workerId: chosen.id,
      amountPkr,
      etaMinutes,
      note: notes[Math.floor(Math.random() * notes.length)],
    });
  };

  acceptBid = (jobId: string, bidId: string) => {
    const next = acceptBidAtomically(this.state, jobId, bidId);
    this.persist(next);
    if (isSupabaseConfigured() && isUuid(jobId) && isUuid(bidId)) {
      void acceptBidInSupabase(jobId, bidId).then((res) => {
        this.reportSyncResult(res);
        if (res.ok && res.startPin) {
          this.persist({
            ...this.state,
            jobs: this.state.jobs.map((j) =>
              j.id === jobId ? { ...j, startPin: res.startPin } : j
            ),
          });
        }
      });
    }
  };

  acceptBidAsync = async (jobId: string, bidId: string): Promise<boolean> => {
    let serverStartPin: string | undefined;
    if (isSupabaseConfigured() && isUuid(jobId) && isUuid(bidId)) {
      const res = await acceptBidInSupabase(jobId, bidId);
      this.reportSyncResult(res);
      if (!res.ok) return false;
      serverStartPin = res.startPin;
    }
    const next = acceptBidAtomically(this.state, jobId, bidId);
    if (serverStartPin) {
      next.jobs = next.jobs.map((j) =>
        j.id === jobId ? { ...j, startPin: serverStartPin } : j
      );
    }
    this.persist(next);
    return true;
  };

  declineBid = (bidId: string) => {
    const next = declineBid(this.state, bidId);
    this.persist(next);
    if (isSupabaseConfigured() && isUuid(bidId)) {
      void declineBidInSupabase(bidId).then((res) => this.reportSyncResult(res));
    }
  };

  advanceWorkerArrival = (jobId: string) => {
    let nextPctValue = 25;
    const jobs = this.state.jobs.map((j) => {
      if (j.id !== jobId || j.status !== 'arriving') return j;
      nextPctValue = Math.min(100, (j.workerProgressPct ?? 25) + 25);
      return { ...j, workerProgressPct: nextPctValue };
    });
    this.persist({ ...this.state, jobs });
    if (isSupabaseConfigured() && isUuid(jobId)) {
      void updateJobProgressInSupabase(jobId, nextPctValue).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  updateJobLocation = (jobId: string, lat: number, lng: number) => {
    const jobs = this.state.jobs.map((j) =>
      j.id === jobId ? { ...j, lat, lng } : j
    );
    this.persist({ ...this.state, jobs });
    if (isSupabaseConfigured() && isUuid(jobId)) {
      void updateJobLocationInSupabase(jobId, lat, lng).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  markJobCompletedByWorker = (jobId: string) => {
    const job = this.state.jobs.find((j) => j.id === jobId);
    if (!job || !job.assignedWorkerId) return;
    const alreadyCompleted = job.status === 'completed';
    const jobs = this.state.jobs.map((j) =>
      j.id === jobId
        ? {
            ...j,
            status: 'completed' as const,
            workerProgressPct: 100,
            completedAt: j.completedAt ?? new Date().toISOString(),
          }
        : j
    );
    const workers = this.state.workers.map((w) =>
      w.id === job.assignedWorkerId
        ? {
            ...w,
            isBusy: false,
            completedJobs: alreadyCompleted ? w.completedJobs : w.completedJobs + 1,
          }
        : w
    );
    this.persist({ ...this.state, jobs, workers });

    if (isSupabaseConfigured() && isUuid(jobId)) {
      void markJobCompletedInSupabase(jobId).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  completeAndRateJob = (
    jobId: string,
    rating: number,
    tags: string[],
    comment: string
  ) => {
    const targetJob = this.state.jobs.find((j) => j.id === jobId);
    const next = completeJobAndRate(this.state, jobId, rating, tags, comment);
    this.persist(next);

    const customerId = this.state.authUser?.id;
    if (
      isSupabaseConfigured() &&
      isUuid(jobId) &&
      targetJob?.assignedWorkerId &&
      isUuid(targetJob.assignedWorkerId) &&
      isUuid(customerId)
    ) {
      void submitReviewInSupabase({
        jobId,
        workerId: targetJob.assignedWorkerId,
        customerId,
        customerName: targetJob.customerName,
        rating,
        tags,
        comment,
      }).then((res) => this.reportSyncResult(res));
    }
  };

  private appendLocalAuditLog(
    action: string,
    targetType: string,
    targetId: string,
    details: Record<string, unknown>
  ) {
    const entry: AdminAuditLog = {
      id: generateLocalId('aud'),
      actorId: this.state.authUser?.id || 'local-admin',
      action,
      targetType,
      targetId,
      details,
      createdAt: new Date().toISOString(),
    };
    this.persist({
      ...this.state,
      adminAuditLogs: [entry, ...(this.state.adminAuditLogs ?? [])].slice(0, 100),
    });
  }

  purchaseWorkerPass = (
    workerId: string,
    days: 7 | 30,
    options?: {
      provider?: string;
      walletPhone?: string;
      referenceCode?: string;
      proofUrl?: string;
    }
  ) => {
    const amountPkr = days === 30 ? 1499 : 499;
    if (isSupabaseConfigured() && isUuid(workerId)) {
      const refCode =
        options?.referenceCode?.trim() || `TX-${Date.now().toString().slice(-6)}`;
      const txDraft: PassTransaction = {
        id: generateLocalId('tx'),
        workerId,
        planDays: days,
        amountPkr,
        provider: options?.provider || 'NayaPay',
        walletPhone: options?.walletPhone,
        referenceCode: refCode,
        proofUrl: options?.proofUrl,
        status: 'pending',
        createdAt: new Date().toISOString(),
      };
      this.persist({
        ...this.state,
        passTransactions: [txDraft, ...(this.state.passTransactions ?? [])],
      });
      void submitPassTransactionInSupabase({
        workerId,
        planDays: days,
        amountPkr,
        provider: txDraft.provider,
        walletPhone: options?.walletPhone || '',
        referenceCode: refCode,
        proofUrl: options?.proofUrl,
      }).then((res) => {
        if (res.ok && res.tx) {
          this.persist({
            ...this.state,
            passTransactions: (this.state.passTransactions ?? []).map((t) =>
              t.id === txDraft.id ? res.tx! : t
            ),
          });
        }
        this.reportSyncResult(res);
      });
      return;
    }

    // Demo fallback: instant local pass extension + verified ledger entry
    const workers = this.state.workers.map((w) =>
      w.id === workerId
        ? { ...w, passExpiresAt: extendPassExpiry(w.passExpiresAt, days) }
        : w
    );
    const tx: PassTransaction = {
      id: generateLocalId('tx'),
      workerId,
      planDays: days,
      amountPkr,
      provider: options?.provider || 'NayaPay',
      walletPhone: options?.walletPhone,
      referenceCode: options?.referenceCode || `DEMO-${Date.now().toString().slice(-6)}`,
      proofUrl: options?.proofUrl,
      status: 'verified',
      createdAt: new Date().toISOString(),
      verifiedAt: new Date().toISOString(),
    };
    this.persist({
      ...this.state,
      workers,
      passTransactions: [tx, ...(this.state.passTransactions ?? [])],
    });
  };

  verifyJobStartPinAsync = async (
    jobId: string,
    pin: string
  ): Promise<{ ok: boolean; error?: string }> => {
    const job = this.state.jobs.find((j) => j.id === jobId);
    if (!job) return { ok: false, error: 'Job not found.' };

    if (isSupabaseConfigured() && isUuid(jobId)) {
      const res = await verifyJobStartPinInSupabase(jobId, pin);
      this.reportSyncResult(res);
      if (!res.ok) return res;
    } else if (job.startPin && pin.trim() !== job.startPin) {
      return { ok: false, error: 'Invalid 4-digit Job-Start PIN.' };
    }

    const nowIso = new Date().toISOString();
    this.persist({
      ...this.state,
      jobs: this.state.jobs.map((j) =>
        j.id === jobId
          ? { ...j, pinVerifiedAt: nowIso, workerProgressPct: 100 }
          : j
      ),
    });
    return { ok: true };
  };

  submitSupportTicketAsync = async (input: {
    jobId?: string;
    category: SupportTicket['category'];
    priority: SupportTicket['priority'];
    subject: string;
    description: string;
  }): Promise<SupportTicket> => {
    const reporterId = this.state.authUser?.id;
    const reporterRole = this.state.authUser?.role ?? 'customer';
    const draft: SupportTicket = {
      id: generateLocalId('tkt'),
      jobId: input.jobId,
      reporterId,
      reporterName: this.state.authUser?.name || 'UstadPlace User',
      reporterRole,
      category: input.category,
      priority: input.priority,
      subject: input.subject.trim(),
      description: input.description.trim(),
      status: 'open',
      createdAt: new Date().toISOString(),
    };

    if (isSupabaseConfigured() && isUuid(reporterId)) {
      const res = await createSupportTicketInSupabase({
        ...input,
        reporterId,
        reporterRole,
      });
      this.reportSyncResult(res);
      if (res.ok && res.ticket) {
        const saved = { ...res.ticket, reporterName: draft.reporterName };
        this.persist({
          ...this.state,
          supportTickets: [saved, ...(this.state.supportTickets ?? [])],
        });
        return saved;
      }
    }

    this.persist({
      ...this.state,
      supportTickets: [draft, ...(this.state.supportTickets ?? [])],
    });
    return draft;
  };

  submitKycApplication = (input: {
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
  }): KycApplication => {
    const app: KycApplication = {
      id: generateLocalId('kyc'),
      fullName: input.fullName,
      phone: input.phone,
      trade: input.trade,
      experienceYears: input.experienceYears,
      cnicNumber: input.cnicNumber,
      neighborhoodId: input.neighborhoodId,
      cnicFrontUrl: input.cnicFrontUrl,
      cnicBackUrl: input.cnicBackUrl,
      selfieUrl: input.selfieUrl,
      status: 'pending',
      submittedAt: new Date().toISOString(),
    };
    this.persist({
      ...this.state,
      kycApplications: [app, ...this.state.kycApplications],
    });
    return app;
  };

  submitKycApplicationAsync = async (input: {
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
  }): Promise<{ ok: boolean; app?: KycApplication; error?: string }> => {
    const userId = this.state.authUser?.id;
    const app: KycApplication = {
      id: isUuid(userId) ? userId : generateLocalId('kyc'),
      workerId: isUuid(userId) ? userId : undefined,
      fullName: input.fullName,
      phone: input.phone,
      trade: input.trade,
      experienceYears: input.experienceYears,
      cnicNumber: input.cnicNumber,
      neighborhoodId: input.neighborhoodId,
      cnicFrontUrl: input.cnicFrontUrl,
      cnicBackUrl: input.cnicBackUrl,
      selfieUrl: input.selfieUrl,
      status: 'pending',
      submittedAt: new Date().toISOString(),
    };

    if (isSupabaseConfigured() && isUuid(userId)) {
      const res = await submitKycApplicationInSupabase(userId, input);
      this.reportSyncResult(res);
      if (!res.ok) {
        return { ok: false, error: res.error || 'Failed to save technician profile.' };
      }
      await this.syncFromSupabase({
        userId,
        role: this.state.authUser?.role,
      });
      return { ok: true, app };
    }

    this.persist({
      ...this.state,
      kycApplications: [app, ...this.state.kycApplications],
    });
    return { ok: true, app };
  };

  approveKyc = (applicationId: string) => {
    const app = this.state.kycApplications.find((a) => a.id === applicationId);
    const area = getNeighborhoodById(app?.neighborhoodId ?? DEFAULT_NEIGHBORHOOD_ID);
    const next = approveKycApplication(this.state, applicationId, {
      lat: area.lat,
      lng: area.lng,
    });
    this.persist(next);
    this.appendLocalAuditLog('kyc_verified', 'worker_profile', applicationId, {
      name: app?.fullName || applicationId,
    });

    const targetId = app?.workerId ?? applicationId;
    if (isSupabaseConfigured() && isUuid(targetId)) {
      void adminReviewKycRpc(targetId, 'verified').then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  rejectKyc = (applicationId: string, reason?: string) => {
    const app = this.state.kycApplications.find((a) => a.id === applicationId);
    const next = rejectKycApplication(this.state, applicationId, reason);
    this.persist(next);
    this.appendLocalAuditLog('kyc_rejected', 'worker_profile', applicationId, {
      name: app?.fullName || applicationId,
      reason: reason || '',
    });

    const targetId = app?.workerId ?? applicationId;
    if (isSupabaseConfigured() && isUuid(targetId)) {
      void adminReviewKycRpc(targetId, 'rejected', reason).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  adminSetWorkerSuspension = (
    workerId: string,
    suspended: boolean,
    reason?: string
  ) => {
    const workers = this.state.workers.map((w) =>
      w.id === workerId
        ? {
            ...w,
            isSuspended: suspended,
            suspensionReason: suspended ? reason : undefined,
            isOnline: suspended ? false : w.isOnline,
          }
        : w
    );
    this.persist({ ...this.state, workers });
    this.appendLocalAuditLog(
      suspended ? 'worker_suspended' : 'worker_reinstated',
      'worker_profile',
      workerId,
      { reason: reason || '' }
    );

    if (isSupabaseConfigured() && isUuid(workerId)) {
      void adminSetWorkerSuspensionRpc(workerId, suspended, reason).then(
        (res) => this.reportSyncResult(res)
      );
    }
  };

  adminGrantWorkerPass = (workerId: string, days: 7 | 14 | 30) => {
    const workers = this.state.workers.map((w) =>
      w.id === workerId
        ? { ...w, passExpiresAt: extendPassExpiry(w.passExpiresAt, days) }
        : w
    );
    const tx: PassTransaction = {
      id: generateLocalId('tx'),
      workerId,
      planDays: days,
      amountPkr: days === 30 ? 1499 : days === 7 ? 499 : 0,
      provider: 'Admin Grant',
      referenceCode: `ADM-${Date.now().toString().slice(-6)}`,
      status: 'verified',
      createdAt: new Date().toISOString(),
      verifiedAt: new Date().toISOString(),
    };
    this.persist({
      ...this.state,
      workers,
      passTransactions: [tx, ...(this.state.passTransactions ?? [])],
    });
    this.appendLocalAuditLog('pass_granted', 'worker_profile', workerId, {
      days,
    });

    if (isSupabaseConfigured() && isUuid(workerId)) {
      void adminGrantWorkerPassRpc(workerId, days).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  adminVerifyPassTransaction = (
    txId: string,
    approve: boolean,
    note?: string
  ) => {
    const target = (this.state.passTransactions ?? []).find(
      (t) => t.id === txId
    );
    if (!target || target.status !== 'pending') return;

    const passTransactions = (this.state.passTransactions ?? []).map((t) =>
      t.id === txId
        ? {
            ...t,
            status: (approve ? 'verified' : 'rejected') as PassTransaction['status'],
            note,
            verifiedAt: new Date().toISOString(),
          }
        : t
    );

    const workers = approve
      ? this.state.workers.map((w) =>
          w.id === target.workerId
            ? {
                ...w,
                passExpiresAt: extendPassExpiry(w.passExpiresAt, target.planDays),
              }
            : w
        )
      : this.state.workers;

    this.persist({ ...this.state, workers, passTransactions });
    this.appendLocalAuditLog(
      approve ? 'pass_tx_verified' : 'pass_tx_rejected',
      'pass_transaction',
      txId,
      { workerId: target.workerId, days: target.planDays }
    );

    if (isSupabaseConfigured() && isUuid(txId)) {
      void adminVerifyPassTransactionRpc(txId, approve, note).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  adminOverrideJob = (
    jobId: string,
    action: 'cancel' | 'reassign' | 'force_complete',
    options?: { workerId?: string; reason?: string }
  ) => {
    const jobs = this.state.jobs.map((j) => {
      if (j.id !== jobId) return j;
      if (action === 'cancel') {
        return {
          ...j,
          status: 'cancelled' as const,
          cancelledReason: options?.reason,
        };
      }
      if (action === 'reassign' && options?.workerId) {
        return {
          ...j,
          status: 'arriving' as const,
          assignedWorkerId: options.workerId,
          workerProgressPct: 25,
        };
      }
      if (action === 'force_complete') {
        return {
          ...j,
          status: 'completed' as const,
          workerProgressPct: 100,
          completedAt: j.completedAt ?? new Date().toISOString(),
        };
      }
      return j;
    });
    this.persist({ ...this.state, jobs });
    this.appendLocalAuditLog(`job_${action}`, 'job_request', jobId, {
      workerId: options?.workerId,
      reason: options?.reason,
    });

    if (isSupabaseConfigured() && isUuid(jobId)) {
      void adminOverrideJobRpc(
        jobId,
        action,
        options?.workerId,
        options?.reason
      ).then((res) => this.reportSyncResult(res));
    }
  };

  adminResolveTicket = (
    ticketId: string,
    status: 'investigating' | 'resolved',
    resolutionNote?: string
  ) => {
    const supportTickets = (this.state.supportTickets ?? []).map((t) =>
      t.id === ticketId
        ? {
            ...t,
            status,
            resolutionNote: resolutionNote ?? t.resolutionNote,
            resolvedAt:
              status === 'resolved' ? new Date().toISOString() : t.resolvedAt,
          }
        : t
    );
    this.persist({ ...this.state, supportTickets });
    this.appendLocalAuditLog(`ticket_${status}`, 'support_ticket', ticketId, {
      resolutionNote: resolutionNote || '',
    });

    if (isSupabaseConfigured() && isUuid(ticketId)) {
      void resolveSupportTicketInSupabase(ticketId, status, resolutionNote).then(
        (res) => this.reportSyncResult(res)
      );
    }
  };

  adminUpdateZoneConfig = (
    zoneId: string,
    patch: { isActive?: boolean; surgeMultiplier?: number }
  ) => {
    const zones = (this.state.neighborhoodZones ?? []).map((z) =>
      z.id === zoneId
        ? {
            ...z,
            isActive: patch.isActive ?? z.isActive,
            surgeMultiplier: patch.surgeMultiplier ?? z.surgeMultiplier,
            updatedAt: new Date().toISOString(),
          }
        : z
    );
    this.persist({ ...this.state, neighborhoodZones: zones });
    this.appendLocalAuditLog('zone_updated', 'neighborhood_zone', zoneId, patch);

    if (isSupabaseConfigured()) {
      void adminUpdateZoneConfigInSupabase(zoneId, patch).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  adminUpdateWorkerDetails = (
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
  ) => {
    const workers = this.state.workers.map((w) =>
      w.id === workerId
        ? {
            ...w,
            fullName: patch.fullName?.trim() || w.fullName,
            trade: patch.trade ?? w.trade,
            startingRatePkr: patch.startingRatePkr ?? w.startingRatePkr,
            experienceYears: patch.experienceYears ?? w.experienceYears,
            neighborhoodId: patch.neighborhoodId ?? w.neighborhoodId,
            isOnline: patch.isOnline ?? w.isOnline,
            bioEn: patch.bioEn ?? w.bioEn,
          }
        : w
    );
    this.persist({ ...this.state, workers });
    this.appendLocalAuditLog('worker_updated', 'worker_profile', workerId, patch);
    if (isSupabaseConfigured() && isUuid(workerId)) {
      void adminUpdateWorkerDetailsRpc(workerId, patch).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  adminUpsertZone = (input: NeighborhoodZoneConfig) => {
    const existing = this.state.neighborhoodZones ?? [];
    const next = existing.some((z) => z.id === input.id)
      ? existing.map((z) => (z.id === input.id ? input : z))
      : [...existing, input];
    this.persist({ ...this.state, neighborhoodZones: next });
    this.appendLocalAuditLog('zone_upserted', 'neighborhood_zone', input.id, {
      nameEn: input.nameEn,
    });
    if (isSupabaseConfigured()) {
      void adminUpsertZoneRpc(input).then((res) => this.reportSyncResult(res));
    }
  };

  adminDeleteReview = (reviewId: string, reason?: string) => {
    const reviews = this.state.reviews.filter((r) => r.id !== reviewId);
    this.persist({ ...this.state, reviews });
    this.appendLocalAuditLog('review_deleted', 'review', reviewId, {
      reason: reason || '',
    });
    if (isSupabaseConfigured() && isUuid(reviewId)) {
      void adminDeleteReviewRpc(reviewId, reason).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  adminUpdatePlatformSettings = (settings: PlatformSettings) => {
    this.persist({ ...this.state, platformSettings: settings });
    this.appendLocalAuditLog(
      'platform_settings_updated',
      'platform_settings',
      'default',
      { autoDispatchEnabled: settings.autoDispatchEnabled }
    );
    if (isSupabaseConfigured()) {
      void adminUpdatePlatformSettingsRpc(settings).then((res) =>
        this.reportSyncResult(res)
      );
    }
  };

  resetDemoData = () => {
    if (isSupabaseConfigured()) {
      const fresh = createEmptyLiveState({
        authUser: this.state.authUser,
        language: this.state.language,
      });
      this.persist(fresh);
      void this.syncFromSupabase({
        userId: this.state.authUser?.id,
        role: this.state.authUser?.role,
      });
      return;
    }
    const fresh = createInitialSeedState();
    this.persist(fresh);
  };
}

export const marketplaceStore = new KarachiUstadStore();

export function useMarketplaceStore(): MarketplaceState {
  const [state, setState] = useState<MarketplaceState>(() =>
    marketplaceStore.getState()
  );

  useEffect(() => {
    return marketplaceStore.subscribe(() => {
      setState(marketplaceStore.getState());
    });
  }, []);

  return state;
}

export function useMarketplaceSyncMeta(): SyncMeta {
  const [meta, setMeta] = useState<SyncMeta>(() =>
    marketplaceStore.getSyncMeta()
  );

  useEffect(() => {
    return marketplaceStore.subscribe(() => {
      setMeta(marketplaceStore.getSyncMeta());
    });
  }, []);

  return meta;
}
