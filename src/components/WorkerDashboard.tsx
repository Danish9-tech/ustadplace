import React, { useEffect, useMemo, useRef, useState } from 'react';
import { motion } from 'motion/react';
import { toast } from 'sonner';
import { Drawer } from 'vaul';
import {
  AlertTriangle,
  BellOff,
  BellRing,
  CheckCircle2,
  Clock,
  CreditCard,
  Gavel,
  LocateFixed,
  LogOut,
  Map as MapIcon,
  MapPin,
  Navigation,
  Phone,
  Radio,
  RefreshCw,
  Save,
  ShieldCheck,
  SlidersHorizontal,
  Star,
  UserCheck,
  Volume2,
  X,
} from 'lucide-react';
import type { JobRequest } from '../types';
import {
  formatPkr,
  getBusyWorkerIds,
  getJobDispatchState,
  getPassDaysRemaining,
  haversineDistanceKm,
} from '../lib/domain';
import {
  DEFAULT_NEIGHBORHOOD_ID,
  getNeighborhoodById,
  KARACHI_NEIGHBORHOODS,
  t,
  TRADE_SKILL_SUGGESTIONS,
  TRADES,
} from '../lib/i18n';
import {
  requestCurrentGpsLocation,
  watchTechnicianGps,
} from '../lib/devicePermissions';
import {
  getAlertAudioState,
  playCustomerRequestBeep,
  startIncomingJobRing,
  unlockAlertAudio,
  type AlertAudioState,
} from '../lib/soundAlert';
import { resolveStorageMediaUrl } from '../lib/storage';
import { useAuth } from '../lib/auth';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import { isSupabaseConfigured } from '../lib/supabase';
import { isUuid } from '../lib/supabaseMarketplace';
import { KarachiRadarMap } from './KarachiRadarMap';
import {
  SafePhoto,
  VerifiedBadge,
  WorkerAvatar,
  WorkerReviewsList,
} from './SharedUi';
import { WorkerKycOnboarding } from './WorkerKycOnboarding';

interface WorkerDashboardProps {
  initialBidJobId?: string | null;
  onNavigate: (path: string) => void;
}

const ETA_OPTIONS = [15, 30, 45, 60];

export function WorkerDashboard({
  initialBidJobId = null,
  onNavigate,
}: WorkerDashboardProps) {
  const state = useMarketplaceStore();
  const auth = useAuth();
  const lang = state.language;
  const copy = t(lang);

  const isLiveWorkerSession =
    isSupabaseConfigured() &&
    isUuid(state.authUser?.id) &&
    state.authUser?.role === 'worker';

  const worker = isLiveWorkerSession
    ? state.workers.find((w) => w.id === state.authUser!.id)
    : (state.workers.find((w) => w.id === state.activeWorkerId) ??
      state.workers[0]);

  const myKyc = isLiveWorkerSession
    ? state.kycApplications.find(
        (a) => a.workerId === state.authUser!.id || a.id === state.authUser!.id
      )
    : undefined;

  const [dashboardTab, setDashboardTab] = useState<'feed' | 'active' | 'account'>(
    'feed'
  );
  const [showRadarMap, setShowRadarMap] = useState(false);
  const [bidJobId, setBidJobId] = useState<string | null>(initialBidJobId);
  const [bidAmount, setBidAmount] = useState<number>(800);
  const [etaMinutes, setEtaMinutes] = useState<number>(15);
  const [bidNote, setBidNote] = useState<string>('');
  const [speakingJobId, setSpeakingJobId] = useState<string | null>(null);
  const [editingOnboarding, setEditingOnboarding] = useState(false);
  const [refreshingStatus, setRefreshingStatus] = useState(false);
  const [gpsUpdating, setGpsUpdating] = useState(false);
  const [soundEnabled, setSoundEnabled] = useState(true);
  const [audioState, setAudioState] = useState<AlertAudioState>(() =>
    getAlertAudioState()
  );
  const [ringingJobId, setRingingJobId] = useState<string | null>(null);
  const [dispatchNowMs, setDispatchNowMs] = useState<number>(() => Date.now());
  const [silencedJobIds, setSilencedJobIds] = useState<Set<string>>(() => new Set());
  const audioRef = useRef<HTMLAudioElement | null>(null);
  const initialStaleJobIdsRef = useRef<Set<string> | null>(null);
  const lastRingingTurnKeyRef = useRef<string | null>(null);
  const stopRingRef = useRef<(() => void) | null>(null);

  // Editable technician account state
  const [profileName, setProfileName] = useState(worker?.fullName ?? '');
  const [profileRate, setProfileRate] = useState<number>(
    worker?.startingRatePkr ?? 700
  );
  const [profileAreaId, setProfileAreaId] = useState<string>(
    worker?.neighborhoodId ?? DEFAULT_NEIGHBORHOOD_ID
  );
  const [profileExp, setProfileExp] = useState<number>(
    worker?.experienceYears ?? 1
  );
  const [profileBio, setProfileBio] = useState<string>(worker?.bioEn ?? '');

  useEffect(() => {
    if (!worker) return;
    setProfileName(worker.fullName);
    setProfileRate(worker.startingRatePkr);
    setProfileAreaId(worker.neighborhoodId);
    setProfileExp(worker.experienceYears);
    setProfileBio(worker.bioEn);
  }, [
    worker?.id,
    worker?.fullName,
    worker?.startingRatePkr,
    worker?.neighborhoodId,
    worker?.experienceYears,
    worker?.bioEn,
  ]);

  const stopIncomingRing = (silenceJobId?: string) => {
    stopRingRef.current?.();
    stopRingRef.current = null;
    lastRingingTurnKeyRef.current = null;
    setRingingJobId(null);
    if (silenceJobId) {
      setSilencedJobIds((prev) => {
        const next = new Set(prev);
        next.add(silenceJobId);
        return next;
      });
    }
  };

  const handleUnlockAudio = async () => {
    const next = await unlockAlertAudio();
    setAudioState(next);
  };

  const handleToggleDuty = async () => {
    if (!worker) return;
    void handleUnlockAudio();
    const goingOnline = !worker.isOnline;
    marketplaceStore.toggleWorkerOnline(worker.id, goingOnline);
    if (goingOnline) {
      toast.success(
        lang === 'ur'
          ? 'آپ اب ACTIVE ON ہیں — قریبی کاموں کی گھنٹی ملے گی'
          : 'You are now ACTIVE ON — receiving live job alerts!'
      );
      const gps = await requestCurrentGpsLocation(lang);
      if (gps.ok && typeof gps.lat === 'number' && typeof gps.lng === 'number') {
        marketplaceStore.updateWorkerLocation(worker.id, gps.lat, gps.lng);
      } else if (!gps.ok && gps.error) {
        toast.error(gps.error);
      }
    } else {
      toast.info(
        lang === 'ur'
          ? 'آپ اب OFFLINE ہیں — نئے کاموں کے الرٹ بند ہیں'
          : 'You are now OFFLINE — paused incoming job alerts.'
      );
    }
  };

  const handleCalibrateGps = async () => {
    if (!worker) return;
    setGpsUpdating(true);
    const gps = await requestCurrentGpsLocation(lang);
    setGpsUpdating(false);
    if (gps.ok && typeof gps.lat === 'number' && typeof gps.lng === 'number') {
      marketplaceStore.updateWorkerLocation(worker.id, gps.lat, gps.lng);
      toast.success(
        lang === 'ur'
          ? 'لائیو GPS لوکیشن اپ ڈیٹ ہو گئی!'
          : 'Live GPS location updated on customer radar!'
      );
    } else {
      toast.error(gps.error || 'Could not detect GPS location.');
    }
  };

  const handleSaveProfile = (e: React.FormEvent) => {
    e.preventDefault();
    if (!worker) return;
    if (!profileName.trim()) {
      toast.error(
        lang === 'ur' ? 'براہ کرم اپنا نام درج کریں۔' : 'Please enter your name.'
      );
      return;
    }
    marketplaceStore.updateWorkerProfile(worker.id, {
      fullName: profileName.trim(),
      startingRatePkr: Math.max(300, Math.round(profileRate || 700)),
      neighborhoodId: profileAreaId,
      experienceYears: Math.max(0, Math.round(profileExp || 1)),
      bioEn: profileBio.trim() || worker.bioEn,
    });
    toast.success(
      lang === 'ur'
        ? 'آپ کا استاد پروفائل محفوظ ہو گیا!'
        : 'Technician profile & rates saved cleanly!'
    );
  };

  useEffect(() => {
    if (!isLiveWorkerSession || !worker?.id || !worker.isOnline) return;
    return watchTechnicianGps({
      lang,
      minIntervalMs: 5000,
      onUpdate: ({ lat, lng }) => {
        marketplaceStore.updateWorkerLocation(worker.id, lat, lng);
      },
      onError: (msg) => toast.error(msg),
    });
  }, [isLiveWorkerSession, worker?.id, worker?.isOnline, lang]);

  const workerId = worker?.id ?? '';
  const workerTrade = worker?.trade;
  const workerLat = worker?.lat ?? 24.9182;
  const workerLng = worker?.lng ?? 67.0872;
  const passDaysLeft = worker ? getPassDaysRemaining(worker.passExpiresAt) : 0;

  const nearbyJobs = useMemo(() => {
    return state.jobs
      .filter((j) => {
        if (j.status !== 'open') return false;
        if (isLiveWorkerSession && !isUuid(j.id)) return false;
        // Never show another technician's exclusive direct request
        if (j.directWorkerId && j.directWorkerId !== workerId) return false;
        // Strict trade matching: Electrician only sees Electrician jobs (etc.)
        if (workerTrade && j.trade !== workerTrade) return false;
        return true;
      })
      .map((job) => ({
        job,
        distanceKm: haversineDistanceKm(
          workerLat,
          workerLng,
          job.lat,
          job.lng
        ),
        myBid: state.bids.find(
          (b) => b.jobId === job.id && b.workerId === workerId
        ),
      }))
      .sort((a, b) => {
        const aDirect = a.job.directWorkerId === workerId ? 0 : 1;
        const bDirect = b.job.directWorkerId === workerId ? 0 : 1;
        if (aDirect !== bDirect) return aDirect - bDirect;
        return a.distanceKm - b.distanceKm;
      });
  }, [
    state.jobs,
    state.bids,
    workerId,
    workerTrade,
    workerLat,
    workerLng,
    isLiveWorkerSession,
  ]);

  const activeAssignedJob = useMemo(
    () =>
      workerId
        ? state.jobs.find(
            (j) =>
              j.assignedWorkerId === workerId &&
              (j.status === 'arriving' || j.status === 'assigned')
          )
        : undefined,
    [state.jobs, workerId]
  );

  const isWorkerBusy = Boolean(activeAssignedJob || worker?.isBusy);
  const isAvailableForAlerts = Boolean(
    worker &&
      worker.kycStatus === 'verified' &&
      worker.isOnline &&
      !worker.isSuspended &&
      !isWorkerBusy &&
      passDaysLeft > 0
  );

  // Unlock Web Audio API on first user interaction in technician dashboard
  useEffect(() => {
    const unlock = () => {
      void unlockAlertAudio().then((s) => setAudioState(s));
    };
    window.addEventListener('pointerdown', unlock, { passive: true });
    window.addEventListener('keydown', unlock, { passive: true });
    return () => {
      window.removeEventListener('pointerdown', unlock);
      window.removeEventListener('keydown', unlock);
      stopRingRef.current?.();
      stopRingRef.current = null;
    };
  }, []);

  // Record jobs older than 10 minutes at initial mount so historical test jobs don't auto-ring
  useEffect(() => {
    if (initialStaleJobIdsRef.current !== null) return;
    const now = Date.now();
    const stale = new Set<string>();
    for (const item of nearbyJobs) {
      const createdMs = new Date(item.job.createdAt).getTime();
      if (!Number.isNaN(createdMs) && now - createdMs > 10 * 60 * 1000) {
        stale.add(item.job.id);
      }
    }
    initialStaleJobIdsRef.current = stale;
  }, [nearbyJobs]);

  // Tick every 1s while open jobs exist so 10-second sequential dispatch escalates immediately
  useEffect(() => {
    if (nearbyJobs.length === 0 || !isAvailableForAlerts) return;
    setDispatchNowMs(Date.now());
    const timer = window.setInterval(() => {
      setDispatchNowMs(Date.now());
    }, 1000);
    return () => window.clearInterval(timer);
  }, [nearbyJobs.length, isAvailableForAlerts]);

  const busyWorkerIds = useMemo(
    () => getBusyWorkerIds(state.jobs),
    [state.jobs]
  );

  const activeDispatchTarget = useMemo(() => {
    if (!isAvailableForAlerts || !workerId) return null;
    const staleSet = initialStaleJobIdsRef.current;
    for (const item of nearbyJobs) {
      if (item.myBid) continue;
      if (silencedJobIds.has(item.job.id)) continue;
      if (staleSet?.has(item.job.id)) continue;

      const dispatch = getJobDispatchState(
        item.job,
        state.workers,
        state.bids,
        dispatchNowMs,
        { busyWorkerIds }
      );
      if (dispatch.activeTargetWorker?.id === workerId) {
        const turnKey = dispatch.isSingleOnlineContinuous
          ? `${item.job.id}:continuous`
          : `${item.job.id}:${dispatch.turnIndex}`;
        return {
          ...item,
          dispatch,
          turnKey,
        };
      }
    }
    return null;
  }, [
    isAvailableForAlerts,
    workerId,
    nearbyJobs,
    silencedJobIds,
    state.workers,
    state.bids,
    dispatchNowMs,
    busyWorkerIds,
  ]);

  const activeTurnKey = activeDispatchTarget?.turnKey ?? null;
  const activeDispatchJobId = activeDispatchTarget?.job.id ?? null;
  const activeIsContinuous =
    activeDispatchTarget?.dispatch.isSingleOnlineContinuous ?? false;

  // Trigger at least 10s ring per turn (or continuous ring if only 1 tech is online)
  useEffect(() => {
    if (!activeTurnKey || !activeDispatchJobId || !isAvailableForAlerts || !soundEnabled) {
      if (stopRingRef.current || lastRingingTurnKeyRef.current) {
        stopRingRef.current?.();
        stopRingRef.current = null;
        lastRingingTurnKeyRef.current = null;
      }
      setRingingJobId(null);
      return;
    }

    if (lastRingingTurnKeyRef.current === activeTurnKey) {
      return;
    }

    lastRingingTurnKeyRef.current = activeTurnKey;
    stopRingRef.current?.();
    setRingingJobId(activeDispatchJobId);

    stopRingRef.current = startIncomingJobRing({
      continuous: activeIsContinuous,
      durationMs: 10_500,
      intervalMs: 1400,
      onBlocked: () => setAudioState('suspended'),
      onEnded: () => {
        stopRingRef.current = null;
      },
    });
  }, [
    activeTurnKey,
    activeDispatchJobId,
    activeIsContinuous,
    isAvailableForAlerts,
    soundEnabled,
  ]);

  const ringingJobItem = useMemo(
    () =>
      ringingJobId
        ? activeDispatchTarget?.job.id === ringingJobId
          ? activeDispatchTarget
          : nearbyJobs.find((item) => item.job.id === ringingJobId) ?? null
        : null,
    [activeDispatchTarget, nearbyJobs, ringingJobId]
  );

  const ringingDispatch =
    ringingJobItem && activeDispatchTarget?.job.id === ringingJobItem.job.id
      ? activeDispatchTarget.dispatch
      : undefined;

  const selectedBidJob: JobRequest | null = useMemo(
    () => state.jobs.find((j) => j.id === bidJobId) ?? null,
    [state.jobs, bidJobId]
  );

  const openBidSheet = (job: JobRequest) => {
    if (!worker || isWorkerBusy) return;
    stopIncomingRing(job.id);
    void handleUnlockAudio();
    const base = job.offerPricePkr ?? job.estimatedMinPkr ?? worker.startingRatePkr;
    setBidJobId(job.id);
    setBidAmount(base);
    setEtaMinutes(15);
    setBidNote('');
  };

  const handleAcceptCustomerOffer = (job: JobRequest) => {
    if (!worker || isWorkerBusy) return;
    stopIncomingRing(job.id);
    void handleUnlockAudio();
    const acceptedAmount =
      job.offerPricePkr ?? job.estimatedMinPkr ?? worker.startingRatePkr;
    marketplaceStore.submitBid({
      jobId: job.id,
      workerId: worker.id,
      amountPkr: acceptedAmount,
      etaMinutes: 15,
      note: `${worker.fullName} accepted your offer and can reach in 15 mins.`,
    });
    toast.success(
      lang === 'ur'
        ? `${formatPkr(acceptedAmount)} کی آفر قبول کر لی گئی!`
        : `Accepted customer offer of ${formatPkr(acceptedAmount)} (15 min ETA)!`
    );
  };

  const handlePlayVoice = async (job: JobRequest) => {
    if (job.voiceNoteDataUrl) {
      if (audioRef.current) {
        audioRef.current.pause();
      }
      const playableUrl = await resolveStorageMediaUrl(job.voiceNoteDataUrl);
      if (playableUrl) {
        const audio = new Audio(playableUrl);
        audioRef.current = audio;
        setSpeakingJobId(job.id);
        audio.onended = () => setSpeakingJobId(null);
        audio.onerror = () => setSpeakingJobId(null);
        audio.play().catch(() => setSpeakingJobId(null));
        return;
      }
    }

    if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
      window.speechSynthesis.cancel();
      const text =
        job.voiceNoteTranscript ||
        (lang === 'ur' ? job.titleUr : `${job.titleEn}. ${job.description}`);
      const utter = new SpeechSynthesisUtterance(text);
      utter.rate = 0.95;
      setSpeakingJobId(job.id);
      utter.onend = () => setSpeakingJobId(null);
      utter.onerror = () => setSpeakingJobId(null);
      window.speechSynthesis.speak(utter);
    }
  };

  const handleSubmitBid = (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedBidJob || !worker) return;
    marketplaceStore.submitBid({
      jobId: selectedBidJob.id,
      workerId: worker.id,
      amountPkr: bidAmount,
      etaMinutes,
      note:
        bidNote.trim() ||
        `${worker.fullName} can reach in ${etaMinutes} mins with tools.`,
    });
    toast.success(
      lang === 'ur'
        ? `${formatPkr(bidAmount)} کی بولی کامیابی سے بھیج دی گئی!`
        : `Bid of ${formatPkr(bidAmount)} (${etaMinutes} min ETA) sent to customer!`
    );
    setBidJobId(null);
  };

  if (isLiveWorkerSession && (!worker || worker.kycStatus !== 'verified')) {
    const kycStatus = worker?.kycStatus ?? myKyc?.status;
    const needsForm =
      editingOnboarding || (!worker && !myKyc) || kycStatus === 'rejected';

    if (needsForm) {
      return (
        <div className="space-y-4">
          {kycStatus === 'rejected' && (
            <div className="max-w-3xl mx-auto rounded-2xl bg-rose-500/15 border border-rose-500/35 px-4 py-3 text-xs font-semibold text-rose-900 dark:text-rose-200 flex items-center gap-2">
              <AlertTriangle className="w-4 h-4 text-rose-500 shrink-0" />
              <span>
                Your previous KYC submission was rejected
                {myKyc?.reviewNote ? `: ${myKyc.reviewNote}` : ''}. Please update your details and re-submit.
              </span>
            </div>
          )}
          <WorkerKycOnboarding
            embeddedMode
            onBack={() => setEditingOnboarding(false)}
            onGoToAdmin={() => onNavigate('/admin')}
            onSubmitted={() => setEditingOnboarding(false)}
          />
        </div>
      );
    }

    const displayName = myKyc?.fullName || worker?.fullName || state.authUser?.name || 'Technician';
    const displayPhone = myKyc?.phone || worker?.phone || state.authUser?.phone || '';
    const displayTrade = myKyc?.trade || worker?.trade || 'electrician';
    const displayArea = getNeighborhoodById(
      myKyc?.neighborhoodId || worker?.neighborhoodId || DEFAULT_NEIGHBORHOOD_ID
    );
    const displayExp = myKyc?.experienceYears ?? worker?.experienceYears ?? 1;
    const displayCnic = myKyc?.cnicNumber || worker?.cnicNumber || 'Pending';
    const displayRate = worker?.startingRatePkr ?? 700;
    const displayBio = worker?.bioEn || '';

    return (
      <div className="max-w-2xl mx-auto space-y-6">
        <div className="liquid-glass-strong rounded-[32px] border-amber-500/35 p-6 sm:p-8 space-y-5">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-3">
              {worker ? (
                <WorkerAvatar worker={worker} size="lg" />
              ) : (
                <div className="w-12 h-12 rounded-2xl bg-amber-500/15 text-amber-600 flex items-center justify-center">
                  <Clock className="w-6 h-6" />
                </div>
              )}
              <div>
                <p className="text-xs font-extrabold uppercase tracking-wider text-amber-600 dark:text-amber-400">
                  KYC Verification Pending
                </p>
                <h1 className="text-xl font-extrabold text-zinc-950 dark:text-white">
                  {displayName}
                </h1>
              </div>
            </div>
            <span className="px-3 py-1 rounded-full bg-amber-500/15 border border-amber-500/35 text-xs font-bold text-amber-700 dark:text-amber-300">
              Awaiting Verification Review
            </span>
          </div>

          <p className="text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
            {lang === 'ur'
              ? 'آپ کی پروفائل اور شناختی کارڈ کی تفصیلات محفوظ ہو چکی ہیں۔ تصدیق کے فوراً بعد آپ کو 30 دن کا مفت پاس اور قریبی کام مل جائیں گے۔'
              : 'Your complete profile, CNIC documents, live selfie, area, and trade skills are saved. Once approved by the UstadPlace Verification Team, your 30-Day Free Zero-Commission Pass and live neighborhood jobs unlock automatically.'}
          </p>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
            <div className="bento-tile rounded-2xl p-3.5">
              <p className="text-zinc-500 dark:text-slate-400">Mobile Number</p>
              <p className="font-mono-num font-bold text-zinc-950 dark:text-white mt-0.5">
                {displayPhone}
              </p>
            </div>
            <div className="bento-tile rounded-2xl p-3.5">
              <p className="text-zinc-500 dark:text-slate-400">CNIC Number</p>
              <p className="font-mono-num font-bold text-zinc-950 dark:text-white mt-0.5">
                {displayCnic}
              </p>
            </div>
            <div className="bento-tile rounded-2xl p-3.5">
              <p className="text-zinc-500 dark:text-slate-400">Skill &amp; Experience</p>
              <p className="font-bold text-zinc-950 dark:text-white mt-0.5">
                {TRADES[displayTrade].labelEn} · {displayExp} yrs · {formatPkr(displayRate)} base
              </p>
            </div>
            <div className="bento-tile rounded-2xl p-3.5">
              <p className="text-zinc-500 dark:text-slate-400">Karachi Base Area</p>
              <p className="font-bold text-zinc-950 dark:text-white mt-0.5">
                {displayArea.nameEn}
              </p>
            </div>
            {displayBio && (
              <div className="bento-tile rounded-2xl p-3.5 sm:col-span-2">
                <p className="text-zinc-500 dark:text-slate-400">Skills &amp; Tools</p>
                <p className="font-semibold text-zinc-900 dark:text-slate-100 mt-0.5">
                  {displayBio}
                </p>
              </div>
            )}
          </div>

          <div className="flex flex-wrap gap-3 pt-1">
            <button
              type="button"
              disabled={refreshingStatus}
              onClick={async () => {
                setRefreshingStatus(true);
                await marketplaceStore.syncFromSupabase({
                  userId: state.authUser?.id,
                  role: 'worker',
                });
                setRefreshingStatus(false);
              }}
              className="min-h-[46px] px-5 rounded-2xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-extrabold inline-flex items-center gap-2 cursor-pointer"
            >
              <RefreshCw
                className={`w-4 h-4 ${refreshingStatus ? 'animate-spin' : ''}`}
              />
              <span>Refresh Approval Status</span>
            </button>
            <button
              type="button"
              onClick={() => setEditingOnboarding(true)}
              className="min-h-[46px] px-5 rounded-2xl bento-tile text-xs font-bold text-zinc-800 dark:text-slate-200 cursor-pointer"
            >
              Edit Profile / Update Docs
            </button>
          </div>
        </div>
      </div>
    );
  }

  if (!worker) return null;

  const workerReviews = state.reviews.filter((r) => r.workerId === worker.id);
  const workerBaseArea = getNeighborhoodById(worker.neighborhoodId);
  const isDarkTheme =
    typeof document !== 'undefined' &&
    document.documentElement.classList.contains('dark');

  return (
    <div className="max-w-5xl mx-auto pb-28 space-y-5">
      {/* 1. Modern Yango-Style Command Header + Segmented Workspace Tabs */}
      <div className="liquid-glass-strong rounded-[32px] p-5 sm:p-6 space-y-5">
        <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
          <div className="flex items-center gap-4">
            <WorkerAvatar worker={worker} size="lg" showOnlineRing />
            <div className="min-w-0">
              <div className="flex flex-wrap items-center gap-2">
                {isLiveWorkerSession ? (
                  <h1 className="text-xl font-extrabold text-zinc-950 dark:text-white tracking-tight">
                    {worker.fullName}
                  </h1>
                ) : (
                  <>
                    <label className="sr-only" htmlFor="worker-profile-switch">
                      Active Technician Profile
                    </label>
                    <select
                      id="worker-profile-switch"
                      value={worker.id}
                      onChange={(e) =>
                        marketplaceStore.setActiveWorkerId(e.target.value)
                      }
                      className="bg-transparent text-xl font-extrabold text-zinc-950 dark:text-white focus:outline-none cursor-pointer pr-1"
                    >
                      {state.workers.map((w) => (
                        <option
                          key={w.id}
                          value={w.id}
                          className="bg-white dark:bg-[#111827] text-zinc-950 dark:text-white"
                        >
                          {lang === 'ur' ? w.fullNameUr : w.fullName} (
                          {TRADES[w.trade].labelEn})
                        </option>
                      ))}
                    </select>
                  </>
                )}
                <span
                  className={`px-2.5 py-0.5 rounded-full text-xs font-bold ${TRADES[worker.trade].accentBg} ${TRADES[worker.trade].accentText}`}
                >
                  {lang === 'ur'
                    ? TRADES[worker.trade].labelUr
                    : TRADES[worker.trade].labelEn}
                </span>
                <VerifiedBadge
                  verified={worker.kycStatus === 'verified'}
                  lang={lang}
                />
              </div>
              <p className="text-xs text-zinc-600 dark:text-slate-400 mt-1 flex flex-wrap items-center gap-2">
                <span className="inline-flex items-center gap-1">
                  <MapPin className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                  {lang === 'ur' ? workerBaseArea.nameUr : workerBaseArea.nameEn}
                </span>
                <span aria-hidden="true">·</span>
                <span className="font-mono-num text-amber-600 dark:text-amber-400 font-bold inline-flex items-center gap-0.5">
                  <Star className="w-3.5 h-3.5 fill-amber-500 text-amber-500" />
                  {worker.rating.toFixed(1)}
                </span>
                <span aria-hidden="true">·</span>
                <span className="font-mono-num font-semibold">
                  {worker.completedJobs} {copy.completedJobs}
                </span>
              </p>
            </div>
          </div>

          {/* Segmented Workspace Tabs */}
          <div
            role="tablist"
            aria-label="Technician Workspace Tabs"
            className="flex items-center gap-1.5 p-1.5 rounded-2xl bg-zinc-900/5 dark:bg-white/5 self-start lg:self-auto overflow-x-auto max-w-full no-scrollbar"
          >
            <button
              type="button"
              role="tab"
              aria-selected={dashboardTab === 'feed'}
              onClick={() => setDashboardTab('feed')}
              className={`min-h-[42px] px-4 rounded-xl text-xs font-extrabold inline-flex items-center gap-1.5 whitespace-nowrap cursor-pointer transition-all ${
                dashboardTab === 'feed'
                  ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                  : 'text-zinc-600 dark:text-slate-300 hover:text-zinc-950 dark:hover:text-white'
              }`}
            >
              <Radio className="w-3.5 h-3.5" />
              <span>
                {lang === 'ur'
                  ? `کام کی درخواستیں (${nearbyJobs.length})`
                  : `Live Jobs (${nearbyJobs.length})`}
              </span>
            </button>

            <button
              type="button"
              role="tab"
              aria-selected={dashboardTab === 'active'}
              onClick={() => setDashboardTab('active')}
              className={`min-h-[42px] px-4 rounded-xl text-xs font-extrabold inline-flex items-center gap-1.5 whitespace-nowrap cursor-pointer transition-all ${
                dashboardTab === 'active'
                  ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                  : 'text-zinc-600 dark:text-slate-300 hover:text-zinc-950 dark:hover:text-white'
              }`}
            >
              <Navigation className="w-3.5 h-3.5" />
              <span>{lang === 'ur' ? 'جاری کام' : 'Active Job'}</span>
              {activeAssignedJob && (
                <span className="w-2 h-2 rounded-full bg-amber-400 animate-pulse" />
              )}
            </button>

            <button
              type="button"
              role="tab"
              aria-selected={dashboardTab === 'account'}
              onClick={() => setDashboardTab('account')}
              className={`min-h-[42px] px-4 rounded-xl text-xs font-extrabold inline-flex items-center gap-1.5 whitespace-nowrap cursor-pointer transition-all ${
                dashboardTab === 'account'
                  ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                  : 'text-zinc-600 dark:text-slate-300 hover:text-zinc-950 dark:hover:text-white'
              }`}
            >
              <SlidersHorizontal className="w-3.5 h-3.5" />
              <span>{lang === 'ur' ? 'اکاؤنٹ اور سیٹنگز' : 'Manage Account'}</span>
            </button>
          </div>
        </div>

        {/* Clean 4-Card Bento Telemetry Strip */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 pt-1">
          <div
            className={`rounded-2xl p-3.5 border ${
              isWorkerBusy
                ? 'bg-amber-500/12 border-amber-500/35'
                : worker.isOnline
                  ? 'bg-emerald-500/12 border-emerald-500/35'
                  : 'bg-zinc-900/5 dark:bg-white/5 border-zinc-200 dark:border-white/10'
            }`}
          >
            <p className="text-[11px] font-bold uppercase tracking-wider text-zinc-500 dark:text-slate-400">
              {lang === 'ur' ? 'ڈیوٹی اسٹیٹس' : 'Duty Status'}
            </p>
            <p className="text-base font-extrabold text-zinc-950 dark:text-white mt-0.5 flex items-center gap-1.5">
              <span
                className={`w-2.5 h-2.5 rounded-full ${
                  isWorkerBusy
                    ? 'bg-amber-500 animate-pulse'
                    : worker.isOnline
                      ? 'bg-emerald-500 animate-pulse'
                      : 'bg-zinc-400'
                }`}
              />
              <span>
                {isWorkerBusy
                  ? lang === 'ur'
                    ? 'مصروف'
                    : 'Busy on Job'
                  : worker.isOnline
                    ? lang === 'ur'
                      ? 'آن لائن (ACTIVE)'
                      : 'Active ON'
                    : lang === 'ur'
                      ? 'آف لائن'
                      : 'Offline'}
              </span>
            </p>
          </div>

          <button
            type="button"
            onClick={() => onNavigate('/worker/wallet')}
            className="rounded-2xl p-3.5 bento-tile hover:border-amber-500/50 text-left transition-colors cursor-pointer"
          >
            <p className="text-[11px] font-bold uppercase tracking-wider text-amber-700 dark:text-amber-400 flex items-center justify-between">
              <span>{lang === 'ur' ? 'پاس والٹ' : '0% Pass'}</span>
              <CreditCard className="w-3.5 h-3.5" />
            </p>
            <p className="text-base font-extrabold font-mono-num text-zinc-950 dark:text-white mt-0.5">
              {passDaysLeft > 0 ? `${passDaysLeft} Days Left` : copy.passExpired}
            </p>
          </button>

          <button
            type="button"
            onClick={() => setDashboardTab('account')}
            className="rounded-2xl p-3.5 bento-tile hover:border-emerald-500/50 text-left transition-colors cursor-pointer"
          >
            <p className="text-[11px] font-bold uppercase tracking-wider text-zinc-500 dark:text-slate-400">
              {lang === 'ur' ? 'ابتدائی ریٹ' : 'Starting Rate'}
            </p>
            <p className="text-base font-extrabold font-mono-num text-emerald-700 dark:text-emerald-400 mt-0.5">
              {formatPkr(worker.startingRatePkr)}{' '}
              <span className="text-[11px] font-sans font-bold text-zinc-500">
                · Edit
              </span>
            </p>
          </button>

          <button
            type="button"
            onClick={() => onNavigate('/worker/kyc')}
            className="rounded-2xl p-3.5 bento-tile hover:border-emerald-500/50 text-left transition-colors cursor-pointer"
          >
            <p className="text-[11px] font-bold uppercase tracking-wider text-zinc-500 dark:text-slate-400 flex items-center justify-between">
              <span>{lang === 'ur' ? 'تصدیق' : 'Verification'}</span>
              <ShieldCheck className="w-3.5 h-3.5 text-emerald-500" />
            </p>
            <p className="text-base font-extrabold text-zinc-950 dark:text-white mt-0.5">
              {worker.kycStatus === 'verified' ? 'CNIC Verified' : 'Pending KYC'}
            </p>
          </button>
        </div>
      </div>

      {/* TAB 1: LIVE FEED & RADAR */}
      {dashboardTab === 'feed' && (
        <div className="space-y-5">
          {/* Active Assigned Job Quick Banner */}
          {activeAssignedJob && (
            <div className="rounded-[28px] bg-gradient-to-r from-emerald-500/18 to-emerald-500/8 border border-emerald-500/45 p-5 flex flex-col md:flex-row md:items-center justify-between gap-4 shadow-md">
              <div className="space-y-1">
                <p className="text-xs font-extrabold uppercase tracking-wider text-emerald-800 dark:text-emerald-300 flex items-center gap-1.5">
                  <Navigation className="w-3.5 h-3.5" />
                  <span>
                    {lang === 'ur'
                      ? 'آپ کا جاری کام — مکمل ہونے پر نئی بولیاں کھل جائیں گی'
                      : 'Active Job In Progress · Complete to unlock new bids'}
                  </span>
                </p>
                <p className="text-lg font-extrabold text-zinc-950 dark:text-white">
                  {lang === 'ur'
                    ? activeAssignedJob.titleUr
                    : activeAssignedJob.titleEn}
                </p>
                <p className="text-xs text-zinc-700 dark:text-slate-300">
                  {activeAssignedJob.customerName} · {activeAssignedJob.addressNote}
                </p>
              </div>
              <div className="flex flex-wrap items-center gap-2.5 shrink-0">
                <a
                  href={`tel:${activeAssignedJob.customerPhone.replace(/\s+/g, '')}`}
                  className="min-h-[44px] px-4 rounded-2xl bento-tile text-xs font-bold text-zinc-900 dark:text-white inline-flex items-center gap-1.5"
                >
                  <Phone className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                  <span>{lang === 'ur' ? 'کال' : 'Call'}</span>
                </a>
                <button
                  type="button"
                  onClick={() => onNavigate('/worker/active')}
                  className="min-h-[46px] px-5 py-2.5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-xs sm:text-sm whitespace-nowrap cursor-pointer shadow-lg"
                >
                  {lang === 'ur'
                    ? 'راستہ اور کیش اسکرین کھولیں'
                    : 'Open Navigation & Collect Cash'}
                </button>
              </div>
            </div>
          )}

          {/* Ringing Incoming Job Banner */}
          {ringingJobItem && (
            <div
              role="alert"
              className="rounded-[28px] bg-amber-500/20 border-2 border-amber-500 p-4 sm:p-5 flex flex-col lg:flex-row lg:items-center justify-between gap-3 shadow-lg shadow-amber-500/15"
            >
              <div className="flex items-start gap-3 min-w-0">
                <div className="w-11 h-11 rounded-2xl bg-amber-500 text-[#181002] flex items-center justify-center shrink-0 animate-bounce">
                  <BellRing className="w-6 h-6" />
                </div>
                <div className="min-w-0 space-y-0.5">
                  <p className="text-xs font-extrabold uppercase tracking-wider text-amber-800 dark:text-amber-300">
                    {ringingDispatch?.isSingleOnlineContinuous
                      ? lang === 'ur'
                        ? 'مسلسل گھنٹی — آپ واحد قریبی آن لائن استاد ہیں!'
                        : 'Continuous Ring — Only Online Technician Nearby!'
                      : lang === 'ur'
                        ? `نیا قریبی کسٹمر کام — گھنٹی بج رہی ہے (${
                            ringingDispatch?.turnSecondsRemaining ?? 10
                          }s)`
                        : `Incoming Request — Ringing (${
                            ringingDispatch
                              ? `${ringingDispatch.turnSecondsRemaining}s before next tech`
                              : '10s'
                          })`}
                  </p>
                  <p className="text-base font-extrabold text-zinc-950 dark:text-white truncate">
                    {lang === 'ur'
                      ? ringingJobItem.job.titleUr
                      : ringingJobItem.job.titleEn}
                  </p>
                  <p className="text-xs font-mono-num text-zinc-700 dark:text-slate-300">
                    {ringingJobItem.distanceKm} km away ·{' '}
                    {formatPkr(ringingJobItem.job.offerPricePkr)}
                  </p>
                </div>
              </div>
              <div className="flex flex-wrap items-center gap-2 shrink-0">
                <button
                  type="button"
                  onClick={() => stopIncomingRing(ringingJobItem.job.id)}
                  className="min-h-[44px] px-4 rounded-2xl bento-tile text-xs font-bold text-zinc-800 dark:text-slate-200 cursor-pointer"
                >
                  {lang === 'ur' ? 'خاموش / چھوڑیں' : 'Silence'}
                </button>
                {ringingJobItem.job.offerPricePkr !== null && (
                  <button
                    type="button"
                    onClick={() => handleAcceptCustomerOffer(ringingJobItem.job)}
                    className="min-h-[44px] px-4 rounded-2xl bg-emerald-500 hover:bg-emerald-400 text-[#05140E] text-xs font-extrabold cursor-pointer shadow-md"
                  >
                    {lang === 'ur'
                      ? `منظور ${formatPkr(ringingJobItem.job.offerPricePkr)}`
                      : `Accept ${formatPkr(ringingJobItem.job.offerPricePkr)}`}
                  </button>
                )}
                <button
                  type="button"
                  onClick={() => openBidSheet(ringingJobItem.job)}
                  className="min-h-[44px] px-5 rounded-2xl bg-[#09090B] dark:bg-white/15 text-white text-xs font-extrabold cursor-pointer"
                >
                  {copy.quickBid}
                </button>
              </div>
            </div>
          )}

          {/* Optional Expandable Technician Radar Map */}
          {showRadarMap && (
            <div className="liquid-glass-strong rounded-[28px] overflow-hidden p-3 space-y-2.5">
              <div className="flex items-center justify-between px-2">
                <p className="text-xs font-extrabold text-zinc-900 dark:text-white inline-flex items-center gap-1.5">
                  <MapPin className="w-3.5 h-3.5 text-emerald-500" />
                  <span>
                    {lang === 'ur'
                      ? 'آپ کی موجودہ لائیو ریڈار لوکیشن'
                      : 'Your Live Technician Position on Radar'}
                  </span>
                </p>
                <button
                  type="button"
                  onClick={() => void handleCalibrateGps()}
                  disabled={gpsUpdating}
                  className="px-3 py-1 rounded-full bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 text-xs font-bold inline-flex items-center gap-1 cursor-pointer"
                >
                  <LocateFixed
                    className={`w-3.5 h-3.5 ${gpsUpdating ? 'animate-spin' : ''}`}
                  />
                  <span>{lang === 'ur' ? 'GPS ریفریش' : 'Refresh GPS'}</span>
                </button>
              </div>
              <KarachiRadarMap
                center={workerBaseArea}
                workers={[{ ...worker, distanceKm: 0 }]}
                selectedWorkerId={worker.id}
                lang={lang}
                theme={isDarkTheme ? 'obsidian' : 'daylight'}
                className="h-[250px] rounded-2xl overflow-hidden"
              />
            </div>
          )}

          {/* Nearby Job Requests Feed */}
          <section className="space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="flex items-center gap-2.5">
                <h2 className="text-lg sm:text-xl font-extrabold text-zinc-950 dark:text-white">
                  {copy.nearbyRequests}
                </h2>
                <span className="px-2.5 py-0.5 rounded-full bento-tile text-[11px] font-bold text-zinc-700 dark:text-slate-300">
                  {lang === 'ur'
                    ? TRADES[worker.trade].labelUr
                    : TRADES[worker.trade].labelEn}
                </span>
              </div>

              <div className="flex flex-wrap items-center gap-2">
                <button
                  type="button"
                  onClick={() => setShowRadarMap((v) => !v)}
                  className={`min-h-[36px] px-3.5 py-1 rounded-full border text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer transition-colors ${
                    showRadarMap
                      ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] border-transparent'
                      : 'bento-tile text-zinc-700 dark:text-slate-200'
                  }`}
                >
                  <MapIcon className="w-3.5 h-3.5" />
                  <span>{showRadarMap ? 'Hide Map' : 'My Radar Map'}</span>
                </button>

                <button
                  type="button"
                  onClick={async () => {
                    if (soundEnabled && audioState === 'suspended') {
                      await handleUnlockAudio();
                      void playCustomerRequestBeep();
                      return;
                    }
                    const next = !soundEnabled;
                    setSoundEnabled(next);
                    if (next) {
                      await handleUnlockAudio();
                      void playCustomerRequestBeep();
                    } else {
                      stopIncomingRing();
                    }
                  }}
                  className={`min-h-[36px] px-3 py-1 rounded-full border text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer transition-colors ${
                    !soundEnabled
                      ? 'bento-tile text-zinc-500 dark:text-slate-400'
                      : audioState === 'suspended'
                        ? 'bg-amber-500/15 border-amber-500/45 text-amber-800 dark:text-amber-300'
                        : 'bg-emerald-500/12 border-emerald-500/35 text-emerald-700 dark:text-emerald-300'
                  }`}
                >
                  {soundEnabled ? (
                    <BellRing className="w-3.5 h-3.5" />
                  ) : (
                    <BellOff className="w-3.5 h-3.5" />
                  )}
                  <span>
                    {!soundEnabled
                      ? lang === 'ur'
                        ? 'رنگ بند ہے'
                        : 'Muted'
                      : audioState === 'suspended'
                        ? lang === 'ur'
                          ? 'رنگ آن کریں'
                          : 'Tap to Enable Ring'
                        : lang === 'ur'
                          ? 'آٹو رنگ آن'
                          : 'Auto Ring ON'}
                  </span>
                </button>
              </div>
            </div>

            {nearbyJobs.length === 0 ? (
              <div className="liquid-glass-strong rounded-[28px] p-10 text-center space-y-3">
                <p className="text-base font-extrabold text-zinc-900 dark:text-slate-100">
                  {lang === 'ur'
                    ? 'اس وقت کوئی نیا کام موجود نہیں۔ آن لائن رہیں!'
                    : 'No open job requests nearby right now.'}
                </p>
                <p className="text-xs text-zinc-600 dark:text-slate-400 max-w-md mx-auto">
                  {lang === 'ur'
                    ? 'یقینی بنائیں کہ نیچے بائیں جانب موجود ACTIVE بٹن آن ہے تاکہ نیا کام آتے ہی گھنٹی بجے۔'
                    : 'Keep your bottom-left ACTIVE switch ON so nearby customer requests ring immediately.'}
                </p>
              </div>
            ) : (
              <div className="grid grid-cols-1 gap-4">
                {nearbyJobs.map(({ job, distanceKm, myBid }) => {
                  const area = getNeighborhoodById(job.neighborhoodId);
                  const tradeMeta = TRADES[job.trade];
                  const isSpeaking = speakingJobId === job.id;

                  return (
                    <article
                      key={job.id}
                      className="liquid-glass-strong rounded-[28px] p-5 flex flex-col md:flex-row gap-5"
                    >
                      {job.photos.length > 0 && (
                        <div className="w-full md:w-44 aspect-[4/3] rounded-2xl overflow-hidden border border-zinc-900/10 dark:border-white/10 shrink-0">
                          <SafePhoto src={job.photos[0]} alt={job.titleEn} />
                        </div>
                      )}

                      <div className="flex-1 min-w-0 space-y-2.5">
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <div className="flex items-center gap-2 text-xs">
                            <span className={`font-bold ${tradeMeta.accentText}`}>
                              {lang === 'ur' ? tradeMeta.labelUr : tradeMeta.labelEn}
                            </span>
                            <span aria-hidden="true" className="text-zinc-400">
                              ·
                            </span>
                            <span className="font-mono-num text-emerald-700 dark:text-emerald-400 font-bold">
                              {distanceKm} km
                            </span>
                            <span aria-hidden="true" className="text-zinc-400">
                              ·
                            </span>
                            <span className="text-zinc-700 dark:text-slate-300 inline-flex items-center gap-1 font-medium">
                              <MapPin className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                              {lang === 'ur' ? area.nameUr : area.nameEn}
                            </span>
                            {job.directWorkerId === worker.id && (
                              <span className="px-2 py-0.5 rounded-full bg-amber-500/15 border border-amber-500/35 text-[10px] font-extrabold uppercase text-amber-700 dark:text-amber-300">
                                Direct Request
                              </span>
                            )}
                          </div>

                          <span className="text-xl font-extrabold font-mono-num text-amber-600 dark:text-amber-400">
                            {formatPkr(job.offerPricePkr)}
                          </span>
                        </div>

                        <h3 className="text-lg font-extrabold text-zinc-950 dark:text-white leading-snug">
                          {lang === 'ur' ? job.titleUr : job.titleEn}
                        </h3>

                        <p className="text-sm text-zinc-700 dark:text-slate-300">
                          {lang === 'ur'
                            ? job.aiSummaryUr || job.description
                            : job.aiSummaryEn || job.description}
                        </p>

                        <div className="pt-2 flex flex-wrap items-center gap-3">
                          <button
                            type="button"
                            onClick={() => handlePlayVoice(job)}
                            className={`min-h-[46px] px-4 py-2 rounded-2xl border text-xs sm:text-sm font-bold flex items-center gap-2 transition-colors cursor-pointer ${
                              isSpeaking
                                ? 'bg-emerald-500/15 border-emerald-500 text-emerald-800 dark:text-emerald-300'
                                : 'bento-tile text-zinc-800 dark:text-slate-200 hover:border-emerald-500/50'
                            }`}
                          >
                            <Volume2 className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
                            <span>
                              {isSpeaking
                                ? lang === 'ur'
                                  ? 'وائس نوٹ چل رہا ہے...'
                                  : 'Playing Voice...'
                                : `${copy.listenVoice} (${job.voiceNoteDurationSec ?? 8}s)`}
                            </span>
                          </button>

                          {isWorkerBusy ? (
                            <button
                              type="button"
                              onClick={() => onNavigate('/worker/active')}
                              className="min-h-[46px] px-5 py-2 rounded-2xl bg-amber-500 hover:bg-amber-400 text-[#181002] font-extrabold text-xs sm:text-sm inline-flex items-center gap-2 cursor-pointer"
                            >
                              <Navigation className="w-4 h-4" />
                              <span>
                                {lang === 'ur'
                                  ? 'پہلے جاری کام مکمل کریں →'
                                  : 'Finish Active Job First →'}
                              </span>
                            </button>
                          ) : (
                            <button
                              type="button"
                              onClick={() => openBidSheet(job)}
                              disabled={passDaysLeft <= 0}
                              className="min-h-[46px] px-5 py-2 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 disabled:bg-zinc-400 disabled:text-zinc-200 text-white dark:text-[#05140E] font-extrabold text-xs sm:text-sm flex items-center gap-2 transition-colors shadow-md cursor-pointer"
                            >
                              <Gavel className="w-4 h-4" />
                              <span>
                                {myBid
                                  ? `${lang === 'ur' ? 'بولی تبدیل کریں' : 'Update Bid'} (${formatPkr(
                                      myBid.amountPkr
                                    )})`
                                  : copy.quickBid}
                              </span>
                            </button>
                          )}
                        </div>
                      </div>
                    </article>
                  );
                })}
              </div>
            )}
          </section>
        </div>
      )}

      {/* TAB 2: ACTIVE JOB COMMAND */}
      {dashboardTab === 'active' && (
        <section className="liquid-glass-strong rounded-[32px] p-6 sm:p-8 space-y-6">
          {activeAssignedJob ? (
            <>
              <div className="flex flex-wrap items-start justify-between gap-4 border-b border-zinc-200 dark:border-white/10 pb-5">
                <div className="space-y-1">
                  <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 text-xs font-extrabold">
                    <CheckCircle2 className="w-3.5 h-3.5" />
                    <span>
                      {activeAssignedJob.status === 'arriving'
                        ? 'En Route to Customer'
                        : 'Assigned — Ready to Start'}
                    </span>
                  </span>
                  <h2 className="text-2xl font-extrabold text-zinc-950 dark:text-white mt-2">
                    {lang === 'ur'
                      ? activeAssignedJob.titleUr
                      : activeAssignedJob.titleEn}
                  </h2>
                  <p className="text-sm text-zinc-600 dark:text-slate-300">
                    {activeAssignedJob.description}
                  </p>
                </div>
                <span className="text-2xl font-extrabold font-mono-num text-amber-600 dark:text-amber-400">
                  {formatPkr(activeAssignedJob.offerPricePkr)}
                </span>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 text-xs">
                <div className="bento-tile rounded-2xl p-4">
                  <p className="text-zinc-500 dark:text-slate-400">Customer</p>
                  <p className="text-sm font-extrabold text-zinc-950 dark:text-white mt-1">
                    {activeAssignedJob.customerName}
                  </p>
                </div>
                <div className="bento-tile rounded-2xl p-4">
                  <p className="text-zinc-500 dark:text-slate-400">Location Note</p>
                  <p className="text-sm font-bold text-zinc-950 dark:text-white mt-1">
                    {activeAssignedJob.addressNote}
                  </p>
                </div>
                <div className="bento-tile rounded-2xl p-4">
                  <p className="text-zinc-500 dark:text-slate-400">4-PIN Arrival</p>
                  <p className="text-sm font-extrabold text-emerald-700 dark:text-emerald-400 mt-1">
                    {activeAssignedJob.pinVerifiedAt
                      ? 'Verified on Arrival'
                      : 'Ask Customer PIN on Arrival'}
                  </p>
                </div>
              </div>

              <div className="flex flex-wrap items-center gap-3">
                <a
                  href={`tel:${activeAssignedJob.customerPhone.replace(/\s+/g, '')}`}
                  className="min-h-[48px] px-5 rounded-2xl bento-tile text-sm font-bold text-zinc-900 dark:text-white inline-flex items-center gap-2"
                >
                  <Phone className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
                  <span>Call Customer</span>
                </a>
                <button
                  type="button"
                  onClick={() => onNavigate('/worker/active')}
                  className="min-h-[48px] px-6 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] text-sm font-extrabold inline-flex items-center gap-2 cursor-pointer shadow-lg"
                >
                  <Navigation className="w-4 h-4" />
                  <span>Open Live Route &amp; Collect Cash</span>
                </button>
              </div>
            </>
          ) : (
            <div className="py-8 text-center space-y-3">
              <Navigation className="w-10 h-10 text-emerald-500 mx-auto" />
              <h2 className="text-xl font-extrabold text-zinc-950 dark:text-white">
                {lang === 'ur' ? 'کوئی جاری کام نہیں ہے' : 'No Active Job Right Now'}
              </h2>
              <p className="text-sm text-zinc-600 dark:text-slate-400 max-w-md mx-auto">
                {lang === 'ur'
                  ? 'نئے کاموں پر بولی لگائیں۔ کسٹمر کے منظور کرتے ہی کام کی تفصیل یہاں آ جائے گی۔'
                  : 'Place bids on nearby customer requests in Live Jobs. Once accepted, your route and cash collection panel appears here.'}
              </p>
              <button
                type="button"
                onClick={() => setDashboardTab('feed')}
                className="min-h-[44px] px-5 rounded-full bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-extrabold cursor-pointer"
              >
                {lang === 'ur' ? 'کام دیکھیں' : 'Browse Live Jobs'}
              </button>
            </div>
          )}
        </section>
      )}

      {/* TAB 3: MANAGEABLE TECHNICIAN ACCOUNT & SETTINGS */}
      {dashboardTab === 'account' && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
          {/* Left 7 Cols: Editable Profile, Rates, Base Area & Skills */}
          <form
            onSubmit={handleSaveProfile}
            className="lg:col-span-7 liquid-glass-strong rounded-[32px] p-6 space-y-5"
          >
            <div className="flex items-center justify-between gap-3 border-b border-zinc-200/80 dark:border-white/10 pb-4">
              <div>
                <h2 className="text-lg font-extrabold text-zinc-950 dark:text-white">
                  {lang === 'ur'
                    ? 'پروفائل اور ریٹ سیٹنگز'
                    : 'Manage Technician Profile & Rates'}
                </h2>
                <p className="text-xs text-zinc-600 dark:text-slate-400 mt-0.5">
                  {lang === 'ur'
                    ? 'یہ تفصیلات کسٹمرز کو نقشے پر نظر آتی ہیں'
                    : 'Visible to homeowners when inspecting your pin on the live radar'}
                </p>
              </div>
              <UserCheck className="w-5 h-5 text-emerald-500 shrink-0" />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label
                  htmlFor="acct-fullname"
                  className="block text-xs font-bold text-zinc-600 dark:text-slate-400 mb-1.5"
                >
                  Display Name
                </label>
                <input
                  id="acct-fullname"
                  type="text"
                  value={profileName}
                  onChange={(e) => setProfileName(e.target.value)}
                  className="w-full min-h-[46px] rounded-2xl bento-tile px-4 text-sm font-bold text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-emerald-500/50"
                />
              </div>

              <div>
                <label
                  htmlFor="acct-exp"
                  className="block text-xs font-bold text-zinc-600 dark:text-slate-400 mb-1.5"
                >
                  Experience (Years)
                </label>
                <input
                  id="acct-exp"
                  type="number"
                  min={0}
                  max={50}
                  value={profileExp}
                  onChange={(e) => setProfileExp(Number(e.target.value) || 0)}
                  className="w-full min-h-[46px] rounded-2xl bento-tile px-4 text-sm font-mono-num font-bold text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-emerald-500/50"
                />
              </div>
            </div>

            <div>
              <label
                htmlFor="acct-rate"
                className="block text-xs font-bold text-zinc-600 dark:text-slate-400 mb-1.5"
              >
                Starting Visit / Cash Rate (PKR)
              </label>
              <div className="flex flex-wrap items-center gap-2 mb-2">
                {[500, 800, 1200, 1500].map((preset) => (
                  <button
                    key={preset}
                    type="button"
                    onClick={() => setProfileRate(preset)}
                    className={`px-3 py-1.5 rounded-full text-xs font-mono-num font-bold cursor-pointer transition-colors ${
                      profileRate === preset
                        ? 'bg-emerald-500 text-[#05140E]'
                        : 'bento-tile text-zinc-700 dark:text-slate-300'
                    }`}
                  >
                    {formatPkr(preset)}
                  </button>
                ))}
              </div>
              <input
                id="acct-rate"
                type="number"
                min={300}
                step={50}
                value={profileRate}
                onChange={(e) => setProfileRate(Number(e.target.value) || 300)}
                className="w-full min-h-[46px] rounded-2xl bento-tile px-4 text-base font-mono-num font-extrabold text-amber-600 dark:text-amber-400 focus:outline-none focus:ring-2 focus:ring-emerald-500/50"
              />
            </div>

            <div>
              <label
                htmlFor="acct-area"
                className="block text-xs font-bold text-zinc-600 dark:text-slate-400 mb-1.5"
              >
                Home Base Block / Radar Zone
              </label>
              <select
                id="acct-area"
                value={profileAreaId}
                onChange={(e) => setProfileAreaId(e.target.value)}
                className="w-full min-h-[46px] rounded-2xl bento-tile px-4 text-sm font-bold text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-emerald-500/50"
              >
                {KARACHI_NEIGHBORHOODS.map((n) => (
                  <option
                    key={n.id}
                    value={n.id}
                    className="bg-white dark:bg-[#111827]"
                  >
                    {lang === 'ur' ? n.nameUr : n.nameEn}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label
                htmlFor="acct-bio"
                className="block text-xs font-bold text-zinc-600 dark:text-slate-400 mb-1.5"
              >
                Skills, Tools &amp; Bio
              </label>
              <textarea
                id="acct-bio"
                rows={3}
                value={profileBio}
                onChange={(e) => setProfileBio(e.target.value)}
                className="w-full rounded-2xl bento-tile p-3.5 text-sm text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-emerald-500/50"
              />
              <div className="flex flex-wrap gap-1.5 mt-2">
                {TRADE_SKILL_SUGGESTIONS[worker.trade].slice(0, 4).map((tag) => (
                  <button
                    key={tag}
                    type="button"
                    onClick={() =>
                      setProfileBio((prev) =>
                        prev.includes(tag) ? prev : prev ? `${prev}, ${tag}` : tag
                      )
                    }
                    className="px-2.5 py-1 rounded-full bento-tile text-[11px] font-semibold text-zinc-700 dark:text-slate-300 hover:border-emerald-500/50 cursor-pointer"
                  >
                    + {tag}
                  </button>
                ))}
              </div>
            </div>

            <button
              type="submit"
              className="w-full min-h-[50px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm inline-flex items-center justify-center gap-2 cursor-pointer shadow-lg"
            >
              <Save className="w-4 h-4" />
              <span>{lang === 'ur' ? 'تبدیلیاں محفوظ کریں' : 'Save Account Changes'}</span>
            </button>
          </form>

          {/* Right 5 Cols: GPS Calibration, Pass Wallet, KYC & Reviews */}
          <div className="lg:col-span-5 space-y-4">
            <div className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
              <div className="flex items-center justify-between">
                <h3 className="text-sm font-extrabold text-zinc-950 dark:text-white">
                  Live GPS Radar Pin
                </h3>
                <span className="text-[11px] font-mono-num text-emerald-600 dark:text-emerald-400 font-bold">
                  {worker.lat.toFixed(4)}, {worker.lng.toFixed(4)}
                </span>
              </div>
              <p className="text-xs text-zinc-600 dark:text-slate-400">
                Keep your GPS calibrated so nearby homeowners see accurate arrival times.
              </p>
              <button
                type="button"
                disabled={gpsUpdating}
                onClick={() => void handleCalibrateGps()}
                className="w-full min-h-[44px] rounded-2xl bg-emerald-500/15 hover:bg-emerald-500/25 border border-emerald-500/35 text-emerald-800 dark:text-emerald-300 text-xs font-extrabold inline-flex items-center justify-center gap-2 cursor-pointer"
              >
                <LocateFixed
                  className={`w-4 h-4 ${gpsUpdating ? 'animate-spin' : ''}`}
                />
                <span>
                  {gpsUpdating ? 'Updating GPS...' : 'Lock My Live GPS Location'}
                </span>
              </button>
            </div>

            <div className="grid grid-cols-2 gap-3">
              <button
                type="button"
                onClick={() => onNavigate('/worker/wallet')}
                className="liquid-glass-strong rounded-3xl p-4 text-left space-y-1.5 hover:border-amber-500/50 cursor-pointer"
              >
                <CreditCard className="w-5 h-5 text-amber-500" />
                <p className="text-sm font-extrabold text-zinc-950 dark:text-white">
                  Pass Wallet
                </p>
                <p className="text-xs text-zinc-500 dark:text-slate-400 font-mono-num">
                  {passDaysLeft} days left
                </p>
              </button>

              <button
                type="button"
                onClick={() => onNavigate('/worker/kyc')}
                className="liquid-glass-strong rounded-3xl p-4 text-left space-y-1.5 hover:border-emerald-500/50 cursor-pointer"
              >
                <ShieldCheck className="w-5 h-5 text-emerald-500" />
                <p className="text-sm font-extrabold text-zinc-950 dark:text-white">
                  CNIC KYC
                </p>
                <p className="text-xs text-emerald-600 dark:text-emerald-400 font-bold">
                  {worker.kycStatus === 'verified' ? 'Approved' : 'View Status'}
                </p>
              </button>
            </div>

            <div className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
              <div className="flex items-center justify-between">
                <h3 className="text-sm font-extrabold text-zinc-950 dark:text-white">
                  Recent Homeowner Reviews ({workerReviews.length})
                </h3>
                <span className="text-xs font-mono-num font-bold text-amber-500">
                  ★ {worker.rating.toFixed(1)}
                </span>
              </div>
              <WorkerReviewsList
                reviews={workerReviews}
                lang={lang}
                maxItems={3}
              />
            </div>

            {auth.user && (
              <button
                type="button"
                onClick={() => {
                  void auth.signOut().then(() => onNavigate('/'));
                }}
                className="w-full min-h-[46px] rounded-2xl bento-tile hover:bg-rose-500/10 hover:text-rose-600 dark:hover:text-rose-400 text-xs font-extrabold text-zinc-700 dark:text-slate-300 inline-flex items-center justify-center gap-2 cursor-pointer transition-colors"
              >
                <LogOut className="w-4 h-4" />
                <span>{lang === 'ur' ? 'سائن آؤٹ کریں' : 'Sign Out of Account'}</span>
              </button>
            )}
          </div>
        </div>
      )}

      {/* Persistent Yango-Style Floating Bottom-Left Active ON / OFF Switch */}
      <div
        dir="ltr"
        className="fixed bottom-5 left-4 sm:bottom-6 sm:left-6 z-[520] pb-safe pointer-events-none"
      >
        <motion.button
          type="button"
          role="switch"
          aria-checked={worker.isOnline}
          aria-label={
            isWorkerBusy
              ? 'Active job in progress — tap to open navigation'
              : worker.isOnline
                ? 'Active ON — tap to go offline'
                : 'Offline — tap to turn Active ON'
          }
          whileTap={{ scale: 0.94 }}
          onClick={() => {
            if (isWorkerBusy) {
              onNavigate('/worker/active');
              return;
            }
            void handleToggleDuty();
          }}
          className={`pointer-events-auto min-h-[54px] pl-3.5 pr-2.5 py-2 rounded-full border-2 shadow-2xl backdrop-blur-2xl inline-flex items-center gap-3 cursor-pointer transition-all ${
            isWorkerBusy
              ? 'bg-amber-500 border-amber-300 text-[#181002] shadow-amber-500/35'
              : worker.isOnline
                ? 'bg-[#059669] border-emerald-300/70 text-white shadow-emerald-600/40'
                : 'bg-[#09090B]/95 border-white/20 text-white shadow-black/50'
          }`}
        >
          <span className="relative flex h-3 w-3 shrink-0">
            {(worker.isOnline || isWorkerBusy) && (
              <span
                className={`animate-ping absolute inline-flex h-full w-full rounded-full opacity-75 ${
                  isWorkerBusy ? 'bg-[#181002]' : 'bg-white'
                }`}
              />
            )}
            <span
              className={`relative inline-flex rounded-full h-3 w-3 ${
                isWorkerBusy
                  ? 'bg-[#181002]'
                  : worker.isOnline
                    ? 'bg-white'
                    : 'bg-rose-500'
              }`}
            />
          </span>

          <span className="text-left leading-tight">
            <span className="block text-[10px] font-bold uppercase tracking-wider opacity-85">
              {isWorkerBusy
                ? lang === 'ur'
                  ? 'کام جاری'
                  : 'On Active Job'
                : lang === 'ur'
                  ? 'ڈیوٹی اسٹیٹس'
                  : 'Duty Status'}
            </span>
            <span className="block text-sm font-extrabold tracking-tight">
              {isWorkerBusy
                ? 'BUSY'
                : worker.isOnline
                  ? lang === 'ur'
                    ? 'آن لائن · ON'
                    : 'Active ON'
                  : lang === 'ur'
                    ? 'آف لائن · OFF'
                    : 'Offline'}
            </span>
          </span>

          {/* Yango-style Sliding Pill Switch Thumb */}
          {!isWorkerBusy && (
            <span
              aria-hidden="true"
              className={`w-11 h-6 rounded-full p-0.5 flex items-center transition-colors ${
                worker.isOnline
                  ? 'bg-white/30 justify-end'
                  : 'bg-white/15 justify-start'
              }`}
            >
              <span className="w-5 h-5 rounded-full bg-white shadow-sm" />
            </span>
          )}
        </motion.button>
      </div>

      {/* 1-Tap Quick Bid Vaul Bottom Sheet */}
      <Drawer.Root
        open={Boolean(selectedBidJob)}
        onOpenChange={(open) => {
          if (!open) setBidJobId(null);
        }}
      >
        <Drawer.Portal>
          <Drawer.Overlay className="fixed inset-0 z-[595] bg-zinc-950/60 backdrop-blur-md" />
          <Drawer.Content
            aria-label="1-Tap Quick Bid Sheet"
            className="fixed inset-x-0 bottom-0 z-[600] flex justify-center px-2 sm:px-6 pb-safe focus:outline-none"
          >
            {selectedBidJob && (
              <form
                onSubmit={handleSubmitBid}
                className="w-full max-w-lg max-h-[88dvh] overflow-y-auto no-scrollbar rounded-t-[32px] sm:mb-4 sm:rounded-[32px] liquid-glass-strong p-6 space-y-5"
              >
                <div className="pb-1 flex justify-center">
                  <Drawer.Handle className="w-12 h-1.5 rounded-full bg-zinc-400/50 dark:bg-white/25" />
                </div>
                <Drawer.Title className="sr-only">
                  1-Tap Quick Bid Sheet
                </Drawer.Title>
                <Drawer.Description className="sr-only">
                  Choose a PKR bid amount and estimated arrival time for{' '}
                  {selectedBidJob.titleEn}
                </Drawer.Description>

                <div className="flex items-start justify-between gap-3">
                  <div>
                    <p className="text-xs font-bold text-emerald-700 dark:text-emerald-400">
                      {lang === 'ur' ? '1-ٹیپ فوری بولی' : '1-Tap Quick Bid Sheet'}
                    </p>
                    <h3 className="text-lg font-extrabold text-zinc-950 dark:text-white mt-0.5">
                      {lang === 'ur'
                        ? selectedBidJob.titleUr
                        : selectedBidJob.titleEn}
                    </h3>
                    <p className="text-xs text-zinc-600 dark:text-slate-400 mt-0.5">
                      Customer Offer:{' '}
                      <span className="font-mono-num text-amber-600 dark:text-amber-400 font-bold">
                        {formatPkr(selectedBidJob.offerPricePkr)}
                      </span>
                    </p>
                  </div>
                  <button
                    type="button"
                    aria-label="Close quick bid sheet"
                    onClick={() => setBidJobId(null)}
                    className="min-w-[44px] min-h-[44px] rounded-full bento-tile text-zinc-700 dark:text-slate-300 flex items-center justify-center cursor-pointer"
                  >
                    <X className="w-4 h-4" />
                  </button>
                </div>

                <div className="space-y-2.5">
                  <p className="text-xs font-bold text-zinc-700 dark:text-slate-300">
                    {lang === 'ur'
                      ? 'اپنی بولی منتخب کریں (PKR)'
                      : 'Select Your Bid Amount (PKR)'}
                  </p>
                  <div className="grid grid-cols-3 gap-2.5">
                    {[0, 200, 500].map((delta) => {
                      const base =
                        selectedBidJob.offerPricePkr ??
                        selectedBidJob.estimatedMinPkr ??
                        worker.startingRatePkr;
                      const target = base + delta;
                      const active = bidAmount === target;
                      return (
                        <button
                          key={delta}
                          type="button"
                          onClick={() => setBidAmount(target)}
                          className={`min-h-[62px] rounded-2xl border-2 px-2 py-2 flex flex-col items-center justify-center transition-all cursor-pointer ${
                            active
                              ? 'bg-emerald-500/15 border-emerald-500 text-emerald-950 dark:text-emerald-100'
                              : 'bento-tile text-zinc-800 dark:text-slate-200'
                          }`}
                        >
                          <span className="text-[11px] font-semibold opacity-80">
                            {delta === 0 ? copy.acceptOffer : `+Rs. ${delta}`}
                          </span>
                          <span className="text-base font-extrabold font-mono-num text-amber-600 dark:text-amber-400">
                            {formatPkr(target)}
                          </span>
                        </button>
                      );
                    })}
                  </div>

                  <div className="pt-1">
                    <label
                      htmlFor="worker-custom-bid"
                      className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1"
                    >
                      {lang === 'ur'
                        ? 'اپنی مرضی کی رقم (PKR)'
                        : 'Custom Amount (PKR)'}
                    </label>
                    <input
                      id="worker-custom-bid"
                      type="number"
                      min={300}
                      step={50}
                      value={bidAmount}
                      onChange={(e) => setBidAmount(Number(e.target.value) || 300)}
                      className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-amber-500/50 focus:outline-none px-4 text-lg font-extrabold font-mono-num text-amber-700 dark:text-amber-300"
                    />
                  </div>
                </div>

                <div className="space-y-2">
                  <p className="text-xs font-bold text-zinc-700 dark:text-slate-300 flex items-center gap-1.5">
                    <Clock className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                    <span>
                      {lang === 'ur'
                        ? 'پہنچنے کا وقت (ETA)'
                        : 'Arrival Time (ETA)'}
                    </span>
                  </p>
                  <div className="grid grid-cols-4 gap-2">
                    {ETA_OPTIONS.map((mins) => (
                      <button
                        key={mins}
                        type="button"
                        onClick={() => setEtaMinutes(mins)}
                        className={`min-h-[48px] rounded-2xl border text-sm font-bold font-mono-num transition-all cursor-pointer ${
                          etaMinutes === mins
                            ? 'bg-[#09090B] dark:bg-emerald-500 border-[#09090B] dark:border-emerald-400 text-white dark:text-[#05140E]'
                            : 'bento-tile text-zinc-800 dark:text-slate-200'
                        }`}
                      >
                        {mins === 60 ? '1 hr' : `${mins} min`}
                      </button>
                    ))}
                  </div>
                </div>

                <div>
                  <label
                    htmlFor="worker-bid-note"
                    className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1"
                  >
                    {lang === 'ur'
                      ? 'مختصر پیغام (اختیاری)'
                      : 'Short Note (Optional)'}
                  </label>
                  <input
                    id="worker-bid-note"
                    type="text"
                    value={bidNote}
                    onChange={(e) => setBidNote(e.target.value)}
                    placeholder="e.g. Bringing complete tool kit & spare washers"
                    className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-slate-100"
                  />
                </div>

                <button
                  type="submit"
                  className="w-full min-h-[54px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-base transition-colors cursor-pointer shadow-lg"
                >
                  {lang === 'ur'
                    ? `${formatPkr(bidAmount)} کی بولی بھیجیں`
                    : `Send Bid — ${formatPkr(bidAmount)} (0% Commission)`}
                </button>
              </form>
            )}
          </Drawer.Content>
        </Drawer.Portal>
      </Drawer.Root>
    </div>
  );
}
