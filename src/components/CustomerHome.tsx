import React, { useEffect, useMemo, useRef, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import { toast } from 'sonner';
import { Drawer } from 'vaul';
import {
  ArrowRight,
  ChevronRight,
  Clock,
  Globe,
  LocateFixed,
  MapPin,
  Mic,
  PlusCircle,
  Radio,
  ShieldCheck,
  Smartphone,
  Square,
  Star,
  User,
  Users,
  Wrench,
  X,
} from 'lucide-react';
import {
  pickSupportedAudioMimeType,
  requestCurrentGpsLocation,
  requestMicrophoneStream,
} from '../lib/devicePermissions';
import type { Language, TradeCategory } from '../types';
import {
  formatPkr,
  getBusyWorkerIds,
  getNearbyWorkers,
  resolveAccountDisplayName,
  type NearbyWorkerResult,
} from '../lib/domain';
import {
  getNeighborhoodById,
  KARACHI_NEIGHBORHOODS,
  t,
  TRADE_LIST,
  TRADES,
} from '../lib/i18n';
import {
  estimateKarachiEtaMinutes,
  type ResolvedTheme,
  type ThemePreference,
} from '../lib/theme';
import { useAuth } from '../lib/auth';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import { KarachiRadarMap } from './KarachiRadarMap';
import { LiveActivityPill } from './LiveActivityPill';
import {
  ThemeModeToggle,
  TradeIcon,
  VerifiedBadge,
  WorkerAvatar,
  WorkerReviewsList,
} from './SharedUi';

interface CustomerHomeProps {
  initialTrade?: TradeCategory | 'all';
  onNavigate: (path: string) => void;
  onStartDirectRequest: (workerId: string, trade: TradeCategory) => void;
  onOpenLogin: () => void;
  themePreference: ThemePreference;
  resolvedTheme: ResolvedTheme;
  onCycleTheme: () => void;
  onVoiceQuickCaptured?: (payload: {
    dataUrl: string;
    base64: string;
    mimeType: string;
    durationSec: number;
  }) => void;
}

export function CustomerHome({
  initialTrade = 'all',
  onNavigate,
  onStartDirectRequest,
  onOpenLogin,
  themePreference,
  resolvedTheme,
  onCycleTheme,
  onVoiceQuickCaptured,
}: CustomerHomeProps) {
  const state = useMarketplaceStore();
  const auth = useAuth();
  const lang: Language = state.language;
  const copy = t(lang);

  const [tradeFilter, setTradeFilter] = useState<TradeCategory | 'all'>(
    initialTrade
  );
  const [selectedWorkerId, setSelectedWorkerId] = useState<string | null>(null);
  const [snap, setSnap] = useState<number | string | null>(0.38);
  const [isMobileViewport, setIsMobileViewport] = useState<boolean>(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return false;
    return window.matchMedia('(max-width: 1023px)').matches;
  });
  const [gpsLoading, setGpsLoading] = useState(false);
  const [liveCustomerGps, setLiveCustomerGps] = useState<{
    lat: number;
    lng: number;
  } | null>(null);

  useEffect(() => {
    setTradeFilter(initialTrade);
  }, [initialTrade]);

  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mq = window.matchMedia('(max-width: 1023px)');
    setIsMobileViewport(mq.matches);
    const handler = (ev: MediaQueryListEvent) => setIsMobileViewport(ev.matches);
    mq.addEventListener('change', handler);
    return () => mq.removeEventListener('change', handler);
  }, []);

  // Voice-Orb Hold-to-Speak state
  const [orbRecording, setOrbRecording] = useState(false);
  const [orbSeconds, setOrbSeconds] = useState(0);
  const holdStartedAtRef = useRef<number>(0);
  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const timerRef = useRef<number | null>(null);

  useEffect(() => {
    void requestCurrentGpsLocation(lang).then((result) => {
      if (
        result.ok &&
        typeof result.lat === 'number' &&
        typeof result.lng === 'number'
      ) {
        setLiveCustomerGps({ lat: result.lat, lng: result.lng });
      }
    });
    return () => {
      if (timerRef.current) window.clearInterval(timerRef.current);
      streamRef.current?.getTracks().forEach((tr) => tr.stop());
    };
  }, [lang]);

  const area = getNeighborhoodById(state.selectedNeighborhoodId);
  const radarCenter = useMemo(
    () =>
      liveCustomerGps
        ? { ...area, lat: liveCustomerGps.lat, lng: liveCustomerGps.lng }
        : area,
    [area, liveCustomerGps]
  );

  // Live marker movement tick every 4 seconds
  useEffect(() => {
    const interval = window.setInterval(() => {
      marketplaceStore.nudgeOnlineWorkerPositions();
    }, 4000);
    return () => window.clearInterval(interval);
  }, []);

  const handleUseGps = async () => {
    setGpsLoading(true);
    const result = await requestCurrentGpsLocation(lang);
    setGpsLoading(false);
    if (result.ok && result.nearestNeighborhood) {
      if (typeof result.lat === 'number' && typeof result.lng === 'number') {
        setLiveCustomerGps({ lat: result.lat, lng: result.lng });
      }
      marketplaceStore.setSelectedNeighborhood(result.nearestNeighborhood.id);
      toast.success(
        lang === 'ur'
          ? `GPS لوکیشن مل گئی: ${result.nearestNeighborhood.nameUr}`
          : `GPS locked: ${result.nearestNeighborhood.nameEn}`
      );
    } else if (result.error) {
      toast.error(result.error);
    }
  };

  const stopOrbRecording = (shouldNavigate: boolean) => {
    if (timerRef.current) {
      window.clearInterval(timerRef.current);
      timerRef.current = null;
    }
    const elapsedMs = Date.now() - holdStartedAtRef.current;
    const rec = mediaRecorderRef.current;
    if (rec && rec.state !== 'inactive') {
      rec.stop();
    } else if (shouldNavigate && elapsedMs < 350) {
      onNavigate('/customer/post-job');
    }
    setOrbRecording(false);
  };

  const startOrbRecording = async () => {
    holdStartedAtRef.current = Date.now();
    const { stream, error } = await requestMicrophoneStream(lang);
    if (!stream || error) {
      // Graceful fallback on devices/browsers without mic permission
      toast.info(
        error ||
          (lang === 'ur'
            ? 'مائیکروفون دستیاب نہیں — کمپوزر کھولیں۔'
            : 'Microphone unavailable — tap Post Form or open composer.'),
        {
          action: {
            label: lang === 'ur' ? 'فارم کھولیں' : 'Open Composer',
            onClick: () => onNavigate('/customer/post-job'),
          },
        }
      );
      return;
    }

    try {
      streamRef.current = stream;
      const mimeType = pickSupportedAudioMimeType();
      const recorder = mimeType
        ? new MediaRecorder(stream, { mimeType })
        : new MediaRecorder(stream);

      chunksRef.current = [];
      recorder.ondataavailable = (ev) => {
        if (ev.data && ev.data.size > 0) chunksRef.current.push(ev.data);
      };
      recorder.onstop = () => {
        const finalMime = recorder.mimeType || mimeType || 'audio/webm';
        const blob = new Blob(chunksRef.current, { type: finalMime });
        stream.getTracks().forEach((tr) => tr.stop());
        const durationSec = Math.max(
          1,
          Math.round((Date.now() - holdStartedAtRef.current) / 1000)
        );
        if (blob.size > 0 && onVoiceQuickCaptured) {
          const reader = new FileReader();
          reader.onloadend = () => {
            const dataUrl = String(reader.result || '');
            const idx = dataUrl.indexOf(',');
            if (idx !== -1) {
              onVoiceQuickCaptured({
                dataUrl,
                base64: dataUrl.slice(idx + 1),
                mimeType: finalMime,
                durationSec,
              });
            }
            onNavigate('/customer/post-job');
          };
          reader.readAsDataURL(blob);
        } else {
          onNavigate('/customer/post-job');
        }
      };

      mediaRecorderRef.current = recorder;
      recorder.start();
      setOrbSeconds(0);
      setOrbRecording(true);

      timerRef.current = window.setInterval(() => {
        setOrbSeconds((prev) => {
          if (prev >= 14) {
            stopOrbRecording(true);
            return 15;
          }
          return prev + 1;
        });
      }, 1000);
    } catch {
      stream.getTracks().forEach((tr) => tr.stop());
      onNavigate('/customer/post-job');
    }
  };

  const busyWorkerIds = useMemo(
    () => getBusyWorkerIds(state.jobs),
    [state.jobs]
  );

  const availableWorkers = useMemo(
    () =>
      state.workers.map((w) =>
        busyWorkerIds.has(w.id) ? { ...w, isBusy: true } : w
      ),
    [state.workers, busyWorkerIds]
  );

  const nearbyWorkers = useMemo(
    () =>
      getNearbyWorkers(
        availableWorkers,
        radarCenter.lat,
        radarCenter.lng,
        20,
        tradeFilter === 'all' ? undefined : tradeFilter
      ),
    [availableWorkers, radarCenter.lat, radarCenter.lng, tradeFilter]
  );

  const selectedWorker: NearbyWorkerResult | null = useMemo(
    () => nearbyWorkers.find((w) => w.id === selectedWorkerId) ?? null,
    [nearbyWorkers, selectedWorkerId]
  );

  const selectedWorkerReviews = useMemo(
    () =>
      selectedWorker
        ? state.reviews.filter((r) => r.workerId === selectedWorker.id)
        : [],
    [state.reviews, selectedWorker]
  );

  const activeArrivingJob = useMemo(
    () =>
      state.jobs.find(
        (j) =>
          (j.status === 'arriving' || j.status === 'assigned') &&
          Boolean(j.assignedWorkerId)
      ),
    [state.jobs]
  );

  const activeArrivingWorker = activeArrivingJob?.assignedWorkerId
    ? state.workers.find((w) => w.id === activeArrivingJob.assignedWorkerId)
    : undefined;

  const activeAcceptedBid = activeArrivingJob?.acceptedBidId
    ? state.bids.find((b) => b.id === activeArrivingJob.acceptedBidId)
    : undefined;

  const pendingReviewJob = useMemo(
    () =>
      !activeArrivingJob
        ? state.jobs.find(
            (j) =>
              j.status === 'completed' &&
              !j.reviewed &&
              !state.reviews.some((r) => r.jobId === j.id) &&
              Boolean(j.assignedWorkerId)
          )
        : undefined,
    [state.jobs, state.reviews, activeArrivingJob]
  );

  const pendingReviewWorker = pendingReviewJob?.assignedWorkerId
    ? state.workers.find((w) => w.id === pendingReviewJob.assignedWorkerId)
    : undefined;

  const latestOpenJob = useMemo(
    () => state.jobs.find((j) => j.status === 'open'),
    [state.jobs]
  );

  const openJobsCount = useMemo(
    () => state.jobs.filter((j) => j.status === 'open').length,
    [state.jobs]
  );

  const activeBidsForLatest = useMemo(
    () =>
      latestOpenJob
        ? state.bids.filter(
            (b) => b.jobId === latestOpenJob.id && b.status === 'pending'
          ).length
        : 0,
    [state.bids, latestOpenJob]
  );

  return (
    <div
      data-testid="spatial-map-viewport"
      className="relative w-full h-[100dvh] overflow-hidden bg-[#F3F4F6] dark:bg-[#090D16] select-none"
    >
      {/* 1. Full-Bleed Edge-to-Edge Interactive Karachi Map */}
      <div className="absolute inset-0 z-0">
        <KarachiRadarMap
          center={radarCenter}
          workers={nearbyWorkers}
          selectedWorkerId={selectedWorkerId}
          onSelectWorker={(w) => {
            setSelectedWorkerId(w.id);
          }}
          lang={lang}
          theme={resolvedTheme}
          fullBleed
          className="h-full w-full"
        />
      </div>

      {/* 2. Top Floating Translucent Glass Header Overlay */}
      <div className="pointer-events-none absolute top-0 inset-x-0 z-[450] pt-safe">
        <div className="max-w-[1440px] mx-auto px-3 sm:px-5 pt-3 space-y-2.5">
          {/* Primary Floating Glass Header Row */}
          <div className="flex items-center justify-between gap-2 sm:gap-3">
            {/* Left Floating Glass Pill: Brand + Area Selector + GPS */}
            <div className="pointer-events-auto liquid-glass-strong backdrop-blur-2xl rounded-full px-2.5 sm:px-3.5 py-1.5 flex items-center gap-2 min-w-0 max-w-[66vw] sm:max-w-none">
              <button
                type="button"
                onClick={() => onNavigate('/')}
                className="pl-1.5 pr-2 py-1 text-sm sm:text-base font-extrabold tracking-tight text-zinc-950 dark:text-white hover:text-emerald-600 dark:hover:text-emerald-400 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
              >
                {lang === 'ur' ? 'استاد پلیس' : 'UstadPlace'}
              </button>

              <span
                aria-hidden="true"
                className="h-5 w-px bg-zinc-900/10 dark:bg-white/15 shrink-0"
              />

              <label className="flex items-center gap-1.5 min-w-0">
                <MapPin className="w-4 h-4 text-emerald-600 dark:text-emerald-400 shrink-0" />
                <span className="sr-only">{copy.yourArea}</span>
                <select
                  aria-label={copy.yourArea}
                  value={state.selectedNeighborhoodId}
                  onChange={(e) =>
                    marketplaceStore.setSelectedNeighborhood(e.target.value)
                  }
                  className="bg-transparent text-xs sm:text-sm font-semibold text-zinc-900 dark:text-slate-100 focus:outline-none cursor-pointer truncate max-w-[130px] sm:max-w-[210px]"
                >
                  {KARACHI_NEIGHBORHOODS.map((n) => (
                    <option
                      key={n.id}
                      value={n.id}
                      className="bg-white dark:bg-[#111827] text-zinc-900 dark:text-slate-100"
                    >
                      {lang === 'ur' ? n.nameUr : n.nameEn}
                    </option>
                  ))}
                </select>
              </label>

              <button
                type="button"
                onClick={handleUseGps}
                disabled={gpsLoading}
                aria-label={
                  lang === 'ur'
                    ? 'موجودہ GPS لوکیشن استعمال کریں'
                    : 'Use my GPS location'
                }
                title={lang === 'ur' ? 'GPS لوکیشن' : 'Use GPS'}
                className="min-h-[36px] min-w-[36px] rounded-full bg-emerald-500/12 hover:bg-emerald-500/20 text-emerald-700 dark:text-emerald-400 inline-flex items-center justify-center transition-colors disabled:opacity-60 shrink-0 cursor-pointer"
              >
                <LocateFixed
                  className={`w-4 h-4 ${gpsLoading ? 'animate-spin' : ''}`}
                />
              </button>
            </div>

            {/* Center Floating Glass Pill (Role-Scoped Navigation) */}
            <nav
              aria-label="Primary Role Navigation"
              className="pointer-events-auto hidden lg:flex items-center gap-1 p-1 rounded-full liquid-glass-strong"
            >
              {(!auth.user || auth.user.role === 'customer') && (
                <button
                  type="button"
                  onClick={() => onNavigate('/customer/home')}
                  className="min-h-[38px] px-4 rounded-full bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-bold whitespace-nowrap cursor-pointer transition-all"
                >
                  {copy.navCustomer}
                </button>
              )}
              {(!auth.user || auth.user.role === 'worker') && (
                <button
                  type="button"
                  onClick={() => onNavigate('/worker/dashboard')}
                  className={`min-h-[38px] px-4 rounded-full text-xs whitespace-nowrap cursor-pointer transition-colors ${
                    auth.user?.role === 'worker'
                      ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] font-bold'
                      : 'text-zinc-700 dark:text-slate-300 hover:text-zinc-950 dark:hover:text-white font-semibold'
                  }`}
                >
                  {copy.navWorker}
                </button>
              )}
              {auth.user?.role === 'admin' && (
                <button
                  type="button"
                  onClick={() => onNavigate('/admin')}
                  className="min-h-[38px] px-4 rounded-full bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-bold whitespace-nowrap cursor-pointer transition-colors"
                >
                  {copy.navAdmin}
                </button>
              )}
            </nav>

            {/* Right Floating Glass Controls: Adaptive Theme + Bilingual + Phone Login */}
            <div className="pointer-events-auto flex items-center gap-1.5 sm:gap-2 shrink-0">
              <ThemeModeToggle
                preference={themePreference}
                resolved={resolvedTheme}
                onCycle={onCycleTheme}
                compact
              />

              <button
                type="button"
                aria-label={
                  lang === 'en'
                    ? 'Switch language to Urdu'
                    : 'Switch language to English'
                }
                onClick={() => marketplaceStore.toggleLanguage()}
                className="min-h-[40px] px-3 py-1.5 rounded-full liquid-glass hover:scale-[1.02] active:scale-[0.97] text-xs font-bold text-zinc-900 dark:text-slate-100 inline-flex items-center gap-1.5 whitespace-nowrap shrink-0 cursor-pointer transition-all"
              >
                <Globe className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                <span>{lang === 'en' ? 'اردو' : 'EN'}</span>
              </button>

              <button
                type="button"
                onClick={onOpenLogin}
                className="hidden sm:inline-flex min-h-[40px] px-3.5 py-1.5 rounded-full bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] text-xs font-bold items-center gap-1.5 whitespace-nowrap shrink-0 cursor-pointer shadow-lg shadow-zinc-950/15 dark:shadow-emerald-500/20 transition-all"
              >
                {auth.user ? (
                  <User className="w-3.5 h-3.5 shrink-0" />
                ) : (
                  <Smartphone className="w-3.5 h-3.5 shrink-0" />
                )}
                <span className="max-w-[150px] truncate">
                  {auth.user
                    ? resolveAccountDisplayName(
                        auth.user,
                        state.workers,
                        state.kycApplications
                      )
                    : copy.signIn}
                </span>
              </button>
            </div>
          </div>

          {/* Desktop Floating Horizontal Trade Filter Bar (mobile uses Vaul bottom sheet) */}
          <div
            role="tablist"
            aria-label="Filter technicians by trade"
            className="pointer-events-auto hidden lg:flex items-center gap-2 overflow-x-auto no-scrollbar py-0.5"
          >
            <button
              type="button"
              role="tab"
              aria-selected={tradeFilter === 'all'}
              onClick={() => {
                setTradeFilter('all');
                setSelectedWorkerId(null);
              }}
              className={`min-h-[40px] px-3.5 py-1.5 rounded-full text-xs sm:text-sm font-bold transition-all whitespace-nowrap shrink-0 cursor-pointer ${
                tradeFilter === 'all'
                  ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-lg shadow-zinc-950/15 dark:shadow-emerald-500/25'
                  : 'liquid-glass text-zinc-800 dark:text-slate-200 hover:scale-[1.02]'
              }`}
            >
              {copy.allTrades} ({availableWorkers.filter((w) => w.isOnline && !w.isSuspended && !w.isBusy).length})
            </button>

            {TRADE_LIST.map((trade) => {
              const isActive = tradeFilter === trade.id;
              return (
                <button
                  key={trade.id}
                  type="button"
                  role="tab"
                  aria-selected={isActive}
                  onClick={() => {
                    setTradeFilter(trade.id);
                    setSelectedWorkerId(null);
                  }}
                  className={`min-h-[40px] px-3.5 py-1.5 rounded-full text-xs sm:text-sm font-semibold transition-all whitespace-nowrap shrink-0 inline-flex items-center gap-1.5 cursor-pointer ${
                    isActive
                      ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-lg shadow-zinc-950/15 dark:shadow-emerald-500/25'
                      : 'liquid-glass text-zinc-800 dark:text-slate-200 hover:scale-[1.02]'
                  }`}
                >
                  <TradeIcon trade={trade.id} className="w-3.5 h-3.5 shrink-0" />
                  <span>{lang === 'ur' ? trade.labelUr : trade.labelEn}</span>
                </button>
              );
            })}
          </div>

          {/* Live Activity Pill when a Technician is En Route */}
          <AnimatePresence>
            {activeArrivingJob && activeArrivingWorker && (
              <div className="flex justify-center pt-0.5">
                <LiveActivityPill
                  job={activeArrivingJob}
                  worker={activeArrivingWorker}
                  acceptedBid={activeAcceptedBid}
                  lang={lang}
                  onOpenActiveJob={(jobId) =>
                    onNavigate(`/customer/active/${jobId}`)
                  }
                />
              </div>
            )}
            {pendingReviewJob && pendingReviewWorker && (
              <div className="flex justify-center pt-0.5">
                <button
                  type="button"
                  onClick={() => onNavigate(`/customer/active/${pendingReviewJob.id}`)}
                  className="pointer-events-auto w-full max-w-xl rounded-[28px] liquid-glass-strong border border-amber-500/45 px-4 py-2.5 flex items-center justify-between gap-3 text-left hover:scale-[1.01] transition-transform cursor-pointer"
                >
                  <div className="flex items-center gap-2.5 min-w-0">
                    <Star className="w-5 h-5 text-amber-500 fill-amber-500 shrink-0" />
                    <div className="min-w-0">
                      <p className="text-xs sm:text-sm font-extrabold text-zinc-950 dark:text-white truncate">
                        {lang === 'ur'
                          ? `${pendingReviewWorker.fullNameUr} نے کام مکمل کر دیا — ریٹنگ دیں`
                          : `Work Completed by ${pendingReviewWorker.fullName} — Rate ★ & Review`}
                      </p>
                      <p className="text-[11px] text-zinc-600 dark:text-slate-400 truncate">
                        {lang === 'ur'
                          ? pendingReviewJob.titleUr
                          : pendingReviewJob.titleEn}
                      </p>
                    </div>
                  </div>
                  <span className="px-3 py-1.5 rounded-full bg-amber-500 text-[#181002] text-xs font-extrabold shrink-0">
                    {lang === 'ur' ? 'ریویو دیں' : 'Rate Now'}
                  </span>
                </button>
              </div>
            )}
          </AnimatePresence>

        </div>
      </div>

      {/* 3. Desktop Floating Spatial Right Rail (Nearby Verified Ustads + Live Bids Resume) */}
      <aside
        aria-label="Nearby Verified Technicians Panel"
        className="hidden lg:flex flex-col pointer-events-auto absolute right-5 top-[132px] bottom-[112px] w-[360px] z-[420] gap-3"
      >
        {/* Live Bids Quick Resume Bento Strip */}
        {latestOpenJob && !activeArrivingJob && (
          <button
            type="button"
            onClick={() => onNavigate(`/customer/bids/${latestOpenJob.id}`)}
            className="liquid-glass-strong rounded-3xl p-4 text-left hover:scale-[1.01] active:scale-[0.99] transition-transform cursor-pointer"
          >
            <div className="flex items-center justify-between gap-2">
              <span className="inline-flex items-center gap-1.5 text-xs font-bold text-emerald-700 dark:text-emerald-400">
                <Radio className="w-3.5 h-3.5" />
                {lang === 'ur' ? 'لائیو بولیاں جاری ہیں' : 'Live Bidding Room'}
              </span>
              <span className="text-xs font-mono-num font-bold text-amber-600 dark:text-amber-400">
                {activeBidsForLatest} {lang === 'ur' ? 'بولیاں' : 'bids'}
              </span>
            </div>
            <div className="mt-1.5 flex items-center justify-between gap-2">
              <p className="text-sm font-bold text-zinc-950 dark:text-white truncate">
                {lang === 'ur' ? latestOpenJob.titleUr : latestOpenJob.titleEn}
              </p>
              <ChevronRight className="w-4 h-4 text-zinc-400 shrink-0" />
            </div>
          </button>
        )}

        {/* Nearby Verified Ustads Glass Panel */}
        <div className="flex-1 min-h-0 liquid-glass-strong rounded-3xl overflow-hidden flex flex-col">
          <div className="px-5 py-3.5 border-b border-zinc-900/10 dark:border-white/10 flex items-center justify-between">
            <div>
              <h1 className="text-sm font-extrabold text-zinc-950 dark:text-white">
                {lang === 'ur' ? 'قریبی تصدیق شدہ استاد' : 'Verified Ustads Nearby'}
              </h1>
              <p className="text-[11px] text-zinc-600 dark:text-slate-400">
                {lang === 'ur' ? area.nameUr : area.nameEn}
              </p>
            </div>
            <span className="text-xs font-mono-num font-bold text-emerald-700 dark:text-emerald-400">
              {nearbyWorkers.length} online
            </span>
          </div>

          <div className="flex-1 overflow-y-auto p-3 space-y-2.5 no-scrollbar">
            {nearbyWorkers.length === 0 ? (
              <div className="p-6 text-center space-y-2">
                <p className="text-xs text-zinc-600 dark:text-slate-400">
                  {lang === 'ur'
                    ? 'اس کیٹیگری میں کوئی آن لائن استاد نہیں۔'
                    : 'No online technicians match this trade right now.'}
                </p>
                <button
                  type="button"
                  onClick={() => setTradeFilter('all')}
                  className="px-3.5 py-2 rounded-full bg-[#09090B] dark:bg-white/10 text-white text-xs font-semibold cursor-pointer"
                >
                  {copy.allTrades}
                </button>
              </div>
            ) : (
              nearbyWorkers.map((worker) => {
                const isSelected = worker.id === selectedWorkerId;
                const tradeMeta = TRADES[worker.trade];
                const etaMin = estimateKarachiEtaMinutes(worker.distanceKm);
                return (
                  <button
                    key={worker.id}
                    type="button"
                    onClick={() => setSelectedWorkerId(worker.id)}
                    className={`w-full p-3 rounded-2xl text-left transition-all cursor-pointer bento-tile flex items-center gap-3 ${
                      isSelected
                        ? 'ring-2 ring-emerald-500 bg-emerald-500/10 dark:bg-emerald-500/15'
                        : 'hover:scale-[1.01]'
                    }`}
                  >
                    <WorkerAvatar worker={worker} size="md" showOnlineRing />
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center justify-between gap-2">
                        <p className="text-sm font-bold text-zinc-950 dark:text-white truncate">
                          {lang === 'ur' ? worker.fullNameUr : worker.fullName}
                        </p>
                        <span className="text-xs font-mono-num font-bold text-emerald-700 dark:text-emerald-400 shrink-0">
                          {worker.distanceKm} km
                        </span>
                      </div>

                      <div className="flex items-center gap-1.5 text-[11px] text-zinc-600 dark:text-slate-400 mt-0.5">
                        <span className={`font-semibold ${tradeMeta.accentText}`}>
                          {lang === 'ur' ? tradeMeta.labelUr : tradeMeta.labelEn}
                        </span>
                        <span aria-hidden="true">·</span>
                        <span className="inline-flex items-center gap-0.5 font-mono-num font-bold text-amber-600 dark:text-amber-400">
                          <Star className="w-3 h-3 fill-amber-500 text-amber-500" />
                          {worker.rating.toFixed(1)} ({worker.reviewCount})
                        </span>
                        <span aria-hidden="true">·</span>
                        <span className="font-mono-num">{etaMin}m ETA</span>
                      </div>

                      <div className="mt-1 flex items-center justify-between">
                        <VerifiedBadge
                          verified={worker.kycStatus === 'verified'}
                          lang={lang}
                        />
                        <span className="text-xs font-mono-num font-bold text-zinc-900 dark:text-slate-200">
                          {formatPkr(worker.startingRatePkr)}+
                        </span>
                      </div>
                    </div>
                  </button>
                );
              })
            )}
          </div>
        </div>
      </aside>

      {/* 4. Mobile Vaul Draggable Bottom Sheet (snapPoints: 0.38, 0.72, 0.95) */}
      <Drawer.Root
        open={isMobileViewport && !selectedWorker}
        modal={false}
        dismissible={false}
        noBodyStyles
        snapPoints={[0.38, 0.72, 0.95]}
        activeSnapPoint={snap}
        setActiveSnapPoint={setSnap}
      >
        <Drawer.Portal>
          <Drawer.Content
            aria-label="Nearby Verified Technicians & Controls"
            className="lg:hidden fixed inset-x-0 bottom-0 z-[490] max-h-[95dvh] h-full flex flex-col rounded-t-[32px] liquid-glass-strong backdrop-blur-2xl border-t border-zinc-900/10 dark:border-white/15 shadow-2xl pb-safe focus:outline-none"
          >
            <Drawer.Title className="sr-only">
              {lang === 'ur'
                ? 'قریبی تصدیق شدہ استاد اور فلٹرز'
                : 'Nearby Verified Technicians and Trade Filters'}
            </Drawer.Title>
            <Drawer.Description className="sr-only">
              {lang === 'ur'
                ? 'کام کی قسم منتخب کریں، وائس نوٹ ریکارڈ کریں یا قریبی استاد دیکھیں۔'
                : 'Select a trade filter, hold the voice orb to speak in Urdu, or pick a nearby technician.'}
            </Drawer.Description>

            {/* Vaul Drag Handle */}
            <div className="pt-2.5 pb-1.5 flex justify-center shrink-0">
              <Drawer.Handle className="w-12 h-1.5 rounded-full bg-zinc-400/60 dark:bg-white/25" />
            </div>

            {/* Voice Orb CTA + Quick Mobile Actions Row */}
            <div className="px-4 pb-3 flex items-center justify-between gap-2 shrink-0">
              <div className="flex items-center gap-2 min-w-0">
                <button
                  type="button"
                  onPointerDown={() => {
                    if (!orbRecording) void startOrbRecording();
                  }}
                  onPointerUp={() => {
                    if (orbRecording) {
                      stopOrbRecording(true);
                    } else if (Date.now() - holdStartedAtRef.current < 320) {
                      onNavigate('/customer/post-job');
                    }
                  }}
                  onClick={() => {
                    if (!orbRecording && holdStartedAtRef.current === 0) {
                      onNavigate('/customer/post-job');
                    }
                  }}
                  className={`min-h-[48px] px-4 rounded-full inline-flex items-center gap-2.5 text-xs font-extrabold shadow-lg transition-all cursor-pointer ${
                    orbRecording
                      ? 'bg-rose-500 text-white shadow-rose-500/35'
                      : 'bg-[#09090B] dark:bg-emerald-500 text-emerald-400 dark:text-[#05140E] shadow-emerald-500/20'
                  }`}
                >
                  {orbRecording ? (
                    <Square className="w-4 h-4 fill-current shrink-0" />
                  ) : (
                    <Mic className="w-4 h-4 shrink-0" />
                  )}
                  <span className="whitespace-nowrap">
                    {orbRecording
                      ? `REC 0:${String(orbSeconds).padStart(2, '0')}`
                      : lang === 'ur'
                        ? 'بول کر بتائیں'
                        : 'Hold to Speak / بول کر بتائیں'}
                  </span>
                </button>
              </div>

              <div className="flex items-center gap-1.5 shrink-0">
                <button
                  type="button"
                  onClick={() => {
                    if (activeArrivingJob) {
                      onNavigate(`/customer/active/${activeArrivingJob.id}`);
                    } else if (latestOpenJob) {
                      onNavigate(`/customer/bids/${latestOpenJob.id}`);
                    } else {
                      onNavigate('/customer/post-job');
                    }
                  }}
                  className="min-h-[42px] px-3 rounded-full bento-tile text-xs font-bold text-zinc-900 dark:text-slate-100 inline-flex items-center gap-1 cursor-pointer"
                >
                  <Radio className="w-3.5 h-3.5 text-amber-500" />
                  <span>
                    {activeArrivingJob
                      ? lang === 'ur'
                        ? 'جاری'
                        : 'Active'
                      : `${lang === 'ur' ? 'بولیاں' : 'Bids'}${
                          openJobsCount > 0 ? ` (${openJobsCount})` : ''
                        }`}
                  </span>
                </button>
                <button
                  type="button"
                  onClick={() => onNavigate('/customer/post-job')}
                  aria-label="Post new repair request"
                  className="min-h-[42px] min-w-[42px] rounded-full bento-tile text-emerald-700 dark:text-emerald-400 inline-flex items-center justify-center cursor-pointer"
                >
                  <PlusCircle className="w-4 h-4" />
                </button>
              </div>
            </div>

            {/* Trade Filters Rail Inside Vaul Sheet */}
            <div
              role="tablist"
              aria-label="Filter technicians by trade"
              className="px-4 pb-3 flex items-center gap-2 overflow-x-auto no-scrollbar shrink-0 border-b border-zinc-900/10 dark:border-white/10"
            >
              <button
                type="button"
                role="tab"
                aria-selected={tradeFilter === 'all'}
                onClick={() => {
                  setTradeFilter('all');
                  setSelectedWorkerId(null);
                }}
                className={`min-h-[38px] px-3.5 rounded-full text-xs font-bold whitespace-nowrap shrink-0 cursor-pointer transition-all ${
                  tradeFilter === 'all'
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                    : 'bento-tile text-zinc-800 dark:text-slate-200'
                }`}
              >
                {copy.allTrades} ({nearbyWorkers.length})
              </button>
              {TRADE_LIST.map((trade) => {
                const isActive = tradeFilter === trade.id;
                return (
                  <button
                    key={trade.id}
                    type="button"
                    role="tab"
                    aria-selected={isActive}
                    onClick={() => {
                      setTradeFilter(trade.id);
                      setSelectedWorkerId(null);
                    }}
                    className={`min-h-[38px] px-3.5 rounded-full text-xs font-semibold whitespace-nowrap shrink-0 inline-flex items-center gap-1.5 cursor-pointer transition-all ${
                      isActive
                        ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                        : 'bento-tile text-zinc-800 dark:text-slate-200'
                    }`}
                  >
                    <TradeIcon trade={trade.id} className="w-3.5 h-3.5 shrink-0" />
                    <span>{lang === 'ur' ? trade.labelUr : trade.labelEn}</span>
                  </button>
                );
              })}
            </div>

            {/* Nearby Technicians Scrollable List */}
            <div className="flex-1 overflow-y-auto px-4 py-3 space-y-2.5 no-scrollbar">
              <div className="flex items-center justify-between text-xs text-zinc-600 dark:text-slate-400 px-0.5">
                <span className="inline-flex items-center gap-1.5 font-extrabold text-zinc-900 dark:text-white">
                  <Users className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                  <span>
                    {lang === 'ur'
                      ? `قریبی تصدیق شدہ استاد (${nearbyWorkers.length})`
                      : `Nearby Verified Technicians (${nearbyWorkers.length})`}
                  </span>
                </span>
                <span className="truncate max-w-[160px]">
                  {lang === 'ur' ? area.nameUr : area.nameEn}
                </span>
              </div>

              {nearbyWorkers.length === 0 ? (
                <div className="p-6 text-center space-y-2">
                  <p className="text-xs text-zinc-600 dark:text-slate-400">
                    {lang === 'ur'
                      ? 'اس کیٹیگری میں کوئی آن لائن استاد نہیں۔'
                      : 'No online technicians match this trade right now.'}
                  </p>
                  <button
                    type="button"
                    onClick={() => setTradeFilter('all')}
                    className="px-3.5 py-2 rounded-full bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-bold cursor-pointer"
                  >
                    {copy.allTrades}
                  </button>
                </div>
              ) : (
                nearbyWorkers.map((worker) => (
                  <button
                    key={worker.id}
                    type="button"
                    onClick={() => setSelectedWorkerId(worker.id)}
                    className="w-full p-3 rounded-2xl bento-tile flex items-center gap-3 text-left cursor-pointer"
                  >
                    <WorkerAvatar worker={worker} size="md" showOnlineRing />
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center justify-between gap-2">
                        <p className="text-sm font-bold text-zinc-950 dark:text-white truncate">
                          {lang === 'ur' ? worker.fullNameUr : worker.fullName}
                        </p>
                        <span className="text-xs font-mono-num font-bold text-emerald-700 dark:text-emerald-400 shrink-0">
                          {worker.distanceKm} km
                        </span>
                      </div>
                      <p className="text-xs text-zinc-600 dark:text-slate-400 mt-0.5">
                        {lang === 'ur'
                          ? TRADES[worker.trade].labelUr
                          : TRADES[worker.trade].labelEn}{' '}
                        · ★ {worker.rating.toFixed(1)} ({worker.reviewCount}) ·{' '}
                        <span className="font-mono-num font-semibold text-amber-600 dark:text-amber-400">
                          {formatPkr(worker.startingRatePkr)}+
                        </span>
                      </p>
                    </div>
                  </button>
                ))
              )}

              {!auth.user && (
                <div className="pt-2 flex items-center justify-between gap-2">
                  <button
                    type="button"
                    onClick={onOpenLogin}
                    className="flex-1 min-h-[42px] rounded-2xl bento-tile text-xs font-bold text-zinc-900 dark:text-white inline-flex items-center justify-center gap-1.5 cursor-pointer"
                  >
                    <Smartphone className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                    <span>{copy.signIn}</span>
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/worker/dashboard')}
                    className="flex-1 min-h-[42px] rounded-2xl bento-tile text-xs font-bold text-zinc-900 dark:text-white inline-flex items-center justify-center gap-1.5 cursor-pointer"
                  >
                    <Wrench className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                    <span>{lang === 'ur' ? 'استاد ایپ' : 'Mistri Mode'}</span>
                  </button>
                </div>
              )}
            </div>
          </Drawer.Content>
        </Drawer.Portal>
      </Drawer.Root>

      {/* 5. Vaul Worker Profile Inspector Drawer */}
      <Drawer.Root
        open={Boolean(selectedWorker)}
        onOpenChange={(open) => {
          if (!open) setSelectedWorkerId(null);
        }}
      >
        <Drawer.Portal>
          <Drawer.Overlay className="fixed inset-0 z-[515] bg-zinc-950/55 backdrop-blur-sm" />
          <Drawer.Content
            aria-label={
              selectedWorker
                ? `Profile of ${selectedWorker.fullName}`
                : 'Technician Profile'
            }
            className="fixed inset-x-0 bottom-0 z-[520] flex justify-center px-2 sm:px-5 pb-safe focus:outline-none"
          >
            {selectedWorker && (
              <div className="w-full max-w-2xl max-h-[86dvh] overflow-y-auto no-scrollbar rounded-t-[32px] sm:mb-4 sm:rounded-[32px] liquid-glass-strong p-4 sm:p-6">
                <div className="pb-3 flex justify-center">
                  <Drawer.Handle className="w-12 h-1.5 rounded-full bg-zinc-400/50 dark:bg-white/25" />
                </div>
                <Drawer.Title className="sr-only">
                  {selectedWorker.fullName}
                </Drawer.Title>
                <Drawer.Description className="sr-only">
                  {TRADES[selectedWorker.trade].labelEn} ·{' '}
                  {selectedWorker.distanceKm} km away
                </Drawer.Description>

                {/* Bento Grid Header & Telemetry Tiles */}
                <div className="grid grid-cols-12 gap-3">
                  {/* Bento Tile 1: Hero Identity */}
                  <div className="col-span-12 sm:col-span-8 bento-tile rounded-2xl p-3.5 flex items-center gap-3.5 relative">
                    <WorkerAvatar worker={selectedWorker} size="lg" showOnlineRing />
                    <div className="min-w-0 flex-1 pr-8">
                      <h2 className="text-base sm:text-lg font-extrabold text-zinc-950 dark:text-white truncate">
                        {lang === 'ur'
                          ? selectedWorker.fullNameUr
                          : selectedWorker.fullName}
                      </h2>
                      <p
                        className={`text-xs font-bold mt-0.5 ${
                          TRADES[selectedWorker.trade].accentText
                        }`}
                      >
                        {lang === 'ur'
                          ? TRADES[selectedWorker.trade].labelUr
                          : TRADES[selectedWorker.trade].labelEn}
                      </p>
                      <div className="mt-1.5">
                        <VerifiedBadge
                          verified={selectedWorker.kycStatus === 'verified'}
                          lang={lang}
                        />
                      </div>
                    </div>
                    <button
                      type="button"
                      aria-label="Close technician profile"
                      onClick={() => setSelectedWorkerId(null)}
                      className="absolute top-3 right-3 min-w-[36px] min-h-[36px] rounded-full bg-zinc-900/5 hover:bg-zinc-900/10 dark:bg-white/10 dark:hover:bg-white/20 text-zinc-700 dark:text-slate-200 flex items-center justify-center cursor-pointer transition-colors"
                    >
                      <X className="w-4 h-4" />
                    </button>
                  </div>

                  {/* Bento Tile 2: Live Distance + ETA Countdown */}
                  <div className="col-span-6 sm:col-span-4 bento-tile rounded-2xl p-3.5 flex flex-col justify-between">
                    <div className="flex items-center justify-between text-[11px] font-semibold text-zinc-500 dark:text-slate-400">
                      <span>{lang === 'ur' ? 'فاصلہ اور آمد' : 'Distance · ETA'}</span>
                      <Clock className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                    </div>
                    <div className="mt-2">
                      <p className="text-xl font-extrabold font-mono-num text-emerald-700 dark:text-emerald-400 leading-none">
                        {selectedWorker.distanceKm} km
                      </p>
                      <p className="text-xs font-mono-num font-bold text-zinc-700 dark:text-slate-300 mt-1">
                        ~{estimateKarachiEtaMinutes(selectedWorker.distanceKm)} min arrival
                      </p>
                    </div>
                  </div>

                  {/* Bento Tile 3: Rating */}
                  <div className="col-span-6 sm:col-span-4 bento-tile rounded-2xl p-3">
                    <p className="text-[11px] font-medium text-zinc-500 dark:text-slate-400">
                      {lang === 'ur' ? 'ریٹنگ' : 'Rating'}
                    </p>
                    <p className="text-base font-extrabold font-mono-num text-amber-600 dark:text-amber-400 inline-flex items-center gap-1 mt-0.5">
                      <Star className="w-4 h-4 fill-amber-500 text-amber-500" />
                      {selectedWorker.rating.toFixed(1)}
                      <span className="text-xs font-normal text-zinc-500 dark:text-slate-400">
                        ({selectedWorker.reviewCount})
                      </span>
                    </p>
                  </div>

                  {/* Bento Tile 4: Completed Jobs */}
                  <div className="col-span-6 sm:col-span-4 bento-tile rounded-2xl p-3">
                    <p className="text-[11px] font-medium text-zinc-500 dark:text-slate-400">
                      {copy.completedJobs}
                    </p>
                    <p className="text-base font-extrabold font-mono-num text-zinc-950 dark:text-white mt-0.5">
                      {selectedWorker.completedJobs}{' '}
                      <span className="text-xs font-medium text-zinc-500 dark:text-slate-400">
                        · {selectedWorker.experienceYears}y exp
                      </span>
                    </p>
                  </div>

                  {/* Bento Tile 5: Starting Cash Rate */}
                  <div className="col-span-6 sm:col-span-4 bento-tile rounded-2xl p-3">
                    <p className="text-[11px] font-medium text-zinc-500 dark:text-slate-400">
                      {lang === 'ur' ? 'ابتدائی ریٹ' : 'Starting Rate'}
                    </p>
                    <p className="text-base font-extrabold font-mono-num text-amber-600 dark:text-amber-400 mt-0.5">
                      {formatPkr(selectedWorker.startingRatePkr)}
                    </p>
                  </div>
                </div>

                <p className="mt-3 text-xs sm:text-sm text-zinc-700 dark:text-slate-300 leading-relaxed px-0.5">
                  {lang === 'ur' ? selectedWorker.bioUr : selectedWorker.bioEn}
                </p>

                {/* Customer Reviews Section */}
                <div className="mt-3.5 space-y-2">
                  <div className="flex items-center justify-between px-0.5">
                    <p className="text-xs font-extrabold uppercase tracking-wider text-zinc-600 dark:text-slate-400 inline-flex items-center gap-1.5">
                      <Star className="w-3.5 h-3.5 text-amber-500 fill-amber-500" />
                      <span>
                        {lang === 'ur'
                          ? `کسٹمر ریویوز (${selectedWorkerReviews.length})`
                          : `Customer Reviews (${selectedWorkerReviews.length})`}
                      </span>
                    </p>
                    <span className="text-xs font-mono-num font-bold text-amber-600 dark:text-amber-400">
                      ★ {selectedWorker.rating.toFixed(1)} avg
                    </span>
                  </div>
                  <WorkerReviewsList
                    reviews={selectedWorkerReviews}
                    lang={lang}
                    maxItems={4}
                  />
                </div>

                {/* 1-Tap Action Buttons */}
                <div className="mt-4 grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                  <button
                    type="button"
                    onClick={() =>
                      onStartDirectRequest(selectedWorker.id, selectedWorker.trade)
                    }
                    className="min-h-[48px] px-5 py-3 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 active:scale-[0.98] text-white dark:text-[#05140E] font-extrabold text-sm flex items-center justify-center gap-2 shadow-lg shadow-zinc-950/20 dark:shadow-emerald-500/25 transition-all cursor-pointer"
                  >
                    <span>{copy.requestDirectly}</span>
                    <ArrowRight className="w-4 h-4" />
                  </button>

                  <button
                    type="button"
                    onClick={() => onNavigate('/customer/post-job')}
                    className="min-h-[48px] px-5 py-3 rounded-2xl bento-tile hover:bg-zinc-950/5 dark:hover:bg-white/10 active:scale-[0.98] text-zinc-900 dark:text-white font-bold text-sm flex items-center justify-center gap-2 transition-all cursor-pointer"
                  >
                    <span>{copy.postForBids}</span>
                  </button>
                </div>
              </div>
            )}
          </Drawer.Content>
        </Drawer.Portal>
      </Drawer.Root>

      {/* 6. Live Voice-Orb Recording Floating Pill Indicator */}
      <AnimatePresence>
        {orbRecording && (
          <motion.div
            initial={{ opacity: 0, y: 18, scale: 0.94 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 12, scale: 0.94 }}
            className="fixed bottom-[118px] inset-x-0 z-[530] flex justify-center px-4 pointer-events-none"
          >
            <div className="pointer-events-auto liquid-glass-strong rounded-full px-5 py-3 flex items-center gap-4 border-emerald-500/40">
              <span className="text-xs font-bold text-emerald-700 dark:text-emerald-400 font-mono-num">
                REC 0:{String(orbSeconds).padStart(2, '0')} / 0:15
              </span>
              <div aria-hidden="true" className="flex items-center gap-1 h-5">
                {[40, 85, 60, 100, 50, 90, 65, 80].map((bar, i) => (
                  <span
                    key={i}
                    className="w-1 rounded-full bg-emerald-500 transition-all duration-150"
                    style={{
                      height: `${((bar + orbSeconds * 19 + i * 13) % 70) + 30}%`,
                    }}
                  />
                ))}
              </div>
              <button
                type="button"
                onClick={() => stopOrbRecording(true)}
                className="min-h-[36px] px-3 rounded-full bg-rose-500 text-white text-xs font-bold inline-flex items-center gap-1 cursor-pointer"
              >
                <Square className="w-3 h-3 fill-current" />
                <span>{lang === 'ur' ? 'بند کریں' : 'Stop'}</span>
              </button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      {/* 7. Desktop Floating Spatial Liquid Glass Dock with Central Pulsing Voice-Orb CTA */}
      <div className="pointer-events-none hidden lg:block fixed bottom-0 inset-x-0 z-[500] pb-safe">
        <div className="max-w-lg mx-auto px-3 pb-3 sm:pb-4">
          <nav
            aria-label="Floating Liquid Glass Dock"
            className="pointer-events-auto liquid-glass-strong rounded-[30px] px-2.5 sm:px-4 py-2 flex items-center justify-between gap-1.5 sm:gap-2"
          >
            {/* Dock Left 1: Expand Top Nearby / Center View */}
            <button
              type="button"
              onClick={() => setSelectedWorkerId(nearbyWorkers[0]?.id ?? null)}
              className="min-h-[48px] min-w-[56px] px-2.5 rounded-2xl flex flex-col items-center justify-center gap-0.5 text-[11px] font-bold transition-colors cursor-pointer text-zinc-700 dark:text-slate-300 hover:bg-zinc-950/5 dark:hover:bg-white/10"
            >
              <Users className="w-5 h-5" />
              <span className="whitespace-nowrap">
                {lang === 'ur' ? 'استاد' : 'Ustads'} ({nearbyWorkers.length})
              </span>
            </button>

            {/* Dock Left 2: Live Bids / Active */}
            <button
              type="button"
              onClick={() => {
                if (activeArrivingJob) {
                  onNavigate(`/customer/active/${activeArrivingJob.id}`);
                } else if (latestOpenJob) {
                  onNavigate(`/customer/bids/${latestOpenJob.id}`);
                } else {
                  onNavigate('/customer/post-job');
                }
              }}
              className="min-h-[48px] min-w-[56px] px-2.5 rounded-2xl flex flex-col items-center justify-center gap-0.5 text-[11px] font-bold text-zinc-700 dark:text-slate-300 hover:bg-zinc-950/5 dark:hover:bg-white/10 transition-colors cursor-pointer"
            >
              <Radio className="w-5 h-5 text-amber-500" />
              <span className="whitespace-nowrap">
                {activeArrivingJob
                  ? lang === 'ur'
                    ? 'جاری'
                    : 'Active'
                  : `${lang === 'ur' ? 'بولیاں' : 'Bids'}${
                      openJobsCount > 0 ? ` (${openJobsCount})` : ''
                    }`}
              </span>
            </button>

            {/* Central Pulsing Voice-Orb CTA: "Hold to Speak / بول کر بتائیں" */}
            <div className="relative -mt-7 flex flex-col items-center shrink-0">
              <span
                aria-hidden="true"
                className={`pointer-events-none absolute top-0 w-16 h-16 rounded-full border-2 border-emerald-500/60 bg-emerald-500/20 ${
                  orbRecording ? 'voice-orb-ring-fast' : 'voice-orb-ring'
                }`}
              />
              <motion.button
                type="button"
                data-testid="voice-orb-cta"
                whileTap={{ scale: 0.93 }}
                onPointerDown={() => {
                  if (!orbRecording) {
                    void startOrbRecording();
                  }
                }}
                onPointerUp={() => {
                  if (orbRecording) {
                    stopOrbRecording(true);
                  } else if (Date.now() - holdStartedAtRef.current < 320) {
                    onNavigate('/customer/post-job');
                  }
                }}
                onKeyDown={(e) => {
                  if (e.key === 'Enter' || e.key === ' ') {
                    e.preventDefault();
                    onNavigate('/customer/post-job');
                  }
                }}
                aria-label="Hold to Speak / بول کر بتائیں — Record voice job or open composer"
                className={`relative z-10 w-16 h-16 rounded-full flex items-center justify-center shadow-xl transition-colors cursor-pointer border-2 ${
                  orbRecording
                    ? 'bg-rose-500 border-white text-white shadow-rose-500/40'
                    : 'bg-[#09090B] dark:bg-emerald-500 border-emerald-400/80 dark:border-white/80 text-emerald-400 dark:text-[#05140E] shadow-emerald-500/35'
                }`}
              >
                {orbRecording ? (
                  <Square className="w-6 h-6 fill-current" />
                ) : (
                  <Mic className="w-7 h-7" />
                )}
              </motion.button>
              <span className="mt-1 text-[10px] font-extrabold tracking-tight text-zinc-950 dark:text-white whitespace-nowrap">
                {lang === 'ur' ? 'بول کر بتائیں' : 'Hold to Speak'}
              </span>
            </div>

            {/* Dock Right 1: Post Form */}
            <button
              type="button"
              onClick={() => onNavigate('/customer/post-job')}
              className="min-h-[48px] min-w-[56px] px-2.5 rounded-2xl flex flex-col items-center justify-center gap-0.5 text-[11px] font-bold text-zinc-700 dark:text-slate-300 hover:bg-zinc-950/5 dark:hover:bg-white/10 transition-colors cursor-pointer"
            >
              <PlusCircle className="w-5 h-5 text-emerald-600 dark:text-emerald-400" />
              <span className="whitespace-nowrap">
                {lang === 'ur' ? 'پوسٹ' : 'Post'}
              </span>
            </button>

            {/* Dock Right 2: Technician / Mistri Mode (Guests only) */}
            {!auth.user && (
              <button
                type="button"
                onClick={() => onNavigate('/worker/dashboard')}
                className="min-h-[48px] min-w-[56px] px-2.5 rounded-2xl flex flex-col items-center justify-center gap-0.5 text-[11px] font-bold text-zinc-700 dark:text-slate-300 hover:bg-zinc-950/5 dark:hover:bg-white/10 transition-colors cursor-pointer"
              >
                <Wrench className="w-5 h-5" />
                <span className="whitespace-nowrap">
                  {lang === 'ur' ? 'استاد' : 'Mistri'}
                </span>
              </button>
            )}
          </nav>
        </div>
      </div>
    </div>
  );
}
