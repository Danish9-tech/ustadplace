import React, { useEffect, useMemo, useState } from 'react';
import { motion } from 'motion/react';
import {
  ArrowLeft,
  Check,
  Clock,
  MapPin,
  Navigation,
  Radio,
  Sparkles,
  Star,
  X,
} from 'lucide-react';
import {
  formatPkr,
  getBusyWorkerIds,
  getJobDispatchState,
  haversineDistanceKm,
} from '../lib/domain';
import { getNeighborhoodById, t, TRADES } from '../lib/i18n';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import {
  SafePhoto,
  VerifiedBadge,
  WorkerAvatar,
  WorkerReviewsList,
} from './SharedUi';

interface LiveBiddingRoomProps {
  jobId: string;
  onBack: () => void;
  onAccepted: (jobId: string) => void;
}

export function LiveBiddingRoom({
  jobId,
  onBack,
  onAccepted,
}: LiveBiddingRoomProps) {
  const state = useMarketplaceStore();
  const lang = state.language;
  const copy = t(lang);
  const [expandedReviewsWorkerId, setExpandedReviewsWorkerId] = useState<
    string | null
  >(null);
  const [dispatchNowMs, setDispatchNowMs] = useState<number>(() => Date.now());

  const job = state.jobs.find((j) => j.id === jobId) ?? state.jobs[0];

  const activeBids = useMemo(() => {
    if (!job) return [];
    return state.bids
      .filter((b) => b.jobId === job.id && b.status !== 'rejected')
      .map((bid) => {
        const worker = state.workers.find((w) => w.id === bid.workerId);
        const distanceKm = worker
          ? haversineDistanceKm(job.lat, job.lng, worker.lat, worker.lng)
          : 1.5;
        return { bid, worker, distanceKm };
      })
      .filter((item) => Boolean(item.worker))
      .sort((a, b) => a.bid.amountPkr - b.bid.amountPkr);
  }, [state.bids, state.workers, job]);

  const busyWorkerIds = useMemo(
    () => getBusyWorkerIds(state.jobs),
    [state.jobs]
  );

  useEffect(() => {
    if (!job || job.status !== 'open' || activeBids.length > 0) return;
    setDispatchNowMs(Date.now());
    const timer = window.setInterval(() => {
      setDispatchNowMs(Date.now());
    }, 1000);
    return () => window.clearInterval(timer);
  }, [job, activeBids.length]);

  const dispatchState = useMemo(() => {
    if (!job || job.status !== 'open') return null;
    return getJobDispatchState(job, state.workers, state.bids, dispatchNowMs, {
      busyWorkerIds,
    });
  }, [job, state.workers, state.bids, dispatchNowMs, busyWorkerIds]);

  const notifiedCount = useMemo(() => {
    if (!job) return 0;
    if (dispatchState) return dispatchState.eligibleWorkers.length;
    return state.workers.filter((w) => w.isOnline && w.kycStatus === 'verified').length;
  }, [state.workers, job, dispatchState]);

  if (!job) {
    return (
      <div className="liquid-glass-strong rounded-3xl p-8 text-center space-y-4">
        <p className="text-zinc-700 dark:text-slate-300">No job found.</p>
        <button
          type="button"
          onClick={onBack}
          className="min-h-[48px] px-5 py-2.5 rounded-2xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] font-bold text-sm cursor-pointer"
        >
          Back to Radar Map
        </button>
      </div>
    );
  }

  const area = getNeighborhoodById(job.neighborhoodId);
  const tradeMeta = TRADES[job.trade];

  return (
    <div className="max-w-4xl mx-auto space-y-6">
      {/* Header Row with Solo Test Simulator Button */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <button
            type="button"
            onClick={onBack}
            aria-label="Back to Radar Map"
            className="min-w-[48px] min-h-[48px] rounded-2xl liquid-glass hover:scale-[1.03] active:scale-[0.97] flex items-center justify-center text-zinc-800 dark:text-slate-200 transition-transform cursor-pointer"
          >
            <ArrowLeft className="w-5 h-5" />
          </button>
          <div>
            <h1 className="text-2xl font-extrabold tracking-tight text-zinc-950 dark:text-white">
              {copy.biddingRoomHeading}
            </h1>
            <p className="text-xs font-medium text-zinc-600 dark:text-slate-400">
              {lang === 'ur' ? area.nameUr : area.nameEn} · {tradeMeta.labelEn}
            </p>
          </div>
        </div>

        {job.status === 'open' && (
          <button
            type="button"
            onClick={() => marketplaceStore.simulateIncomingBid(job.id)}
            className="min-h-[48px] px-4 py-2.5 rounded-2xl bg-amber-500/15 hover:bg-amber-500/25 border border-amber-500/40 text-amber-800 dark:text-amber-300 text-xs sm:text-sm font-bold flex items-center justify-center gap-2 transition-colors cursor-pointer whitespace-nowrap shrink-0"
          >
            <Sparkles className="w-4 h-4 shrink-0 text-amber-600 dark:text-amber-400" />
            <span>{copy.simulateBid}</span>
          </button>
        )}
      </div>

      {/* Active Job Summary Card + Live Emerald Radar Broadcast Strip */}
      <div className="liquid-glass-strong rounded-[28px] overflow-hidden">
        <div className="bg-emerald-500/12 border-b border-emerald-500/20 px-5 py-3 flex items-center justify-between gap-3">
          <div className="flex items-center gap-2.5 text-xs sm:text-sm font-semibold text-emerald-800 dark:text-emerald-300">
            <Radio className="w-4 h-4 text-emerald-600 dark:text-emerald-400 animate-pulse shrink-0" />
            <span>
              {job.status === 'open'
                ? dispatchState?.activeTargetWorker
                  ? dispatchState.isSingleOnlineContinuous
                    ? lang === 'ur'
                      ? `${dispatchState.activeTargetWorker.fullNameUr} (${dispatchState.activeDistanceKm} km) کو مسلسل گھنٹی بج رہی ہے...`
                      : `Ringing ${dispatchState.activeTargetWorker.fullName} (${dispatchState.activeDistanceKm} km) continuously (only nearby online technician)...`
                    : lang === 'ur'
                      ? `${dispatchState.activeTargetWorker.fullNameUr} (${dispatchState.activeDistanceKm} km) کو گھنٹی جا رہی ہے · ${dispatchState.turnSecondsRemaining}s بعد اگلے استاد کو منتقل ہوگا (${notifiedCount} آن لائن)`
                      : `Ringing ${dispatchState.activeTargetWorker.fullName} (${dispatchState.activeDistanceKm} km) · Next nearby tech in ${dispatchState.turnSecondsRemaining}s (${notifiedCount} online)...`
                  : lang === 'ur'
                    ? `قریبی آن لائن ${tradeMeta.labelUr} استاد کا انتظار ہے...`
                    : `Waiting for a nearby online ${tradeMeta.labelEn} technician...`
                : lang === 'ur'
                ? 'استاد منتخب ہو چکا ہے — لائیو ٹریکنگ پر جائیں'
                : 'Technician assigned — live arrival active'}
            </span>
          </div>
          <span className="text-xs font-mono-num font-extrabold text-emerald-700 dark:text-emerald-400 shrink-0">
            {activeBids.length} {lang === 'ur' ? 'بولیاں' : 'bids'}
          </span>
        </div>

        <div className="p-5 flex flex-col sm:flex-row gap-5">
          {job.photos.length > 0 && (
            <div className="w-full sm:w-44 aspect-[4/3] rounded-2xl overflow-hidden border border-zinc-900/10 dark:border-white/10 shrink-0">
              <SafePhoto src={job.photos[0]} alt={job.titleEn} />
            </div>
          )}

          <div className="flex-1 min-w-0 space-y-2.5">
            <div className="flex flex-wrap items-start justify-between gap-2">
              <h2 className="text-lg font-extrabold text-zinc-950 dark:text-white">
                {lang === 'ur' ? job.titleUr : job.titleEn}
              </h2>
              <span className="text-lg font-extrabold font-mono-num text-amber-600 dark:text-amber-400">
                {formatPkr(job.offerPricePkr)}
              </span>
            </div>

            <p className="text-sm text-zinc-700 dark:text-slate-300 leading-relaxed">
              {job.aiSummaryEn && lang === 'en'
                ? job.aiSummaryEn
                : job.aiSummaryUr && lang === 'ur'
                ? job.aiSummaryUr
                : job.description}
            </p>

            <div className="flex flex-wrap items-center gap-2 text-xs text-zinc-600 dark:text-slate-400 pt-1">
              <span className="inline-flex items-center gap-1 font-medium">
                <MapPin className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                {lang === 'ur' ? area.nameUr : area.nameEn}
              </span>
              {job.addressNote && (
                <>
                  <span aria-hidden="true">·</span>
                  <span>{job.addressNote}</span>
                </>
              )}
              {job.estimatedMinPkr && job.estimatedMaxPkr && (
                <>
                  <span aria-hidden="true">·</span>
                  <span className="font-mono-num font-semibold text-emerald-700 dark:text-emerald-400">
                    AI Fair Range: {formatPkr(job.estimatedMinPkr)}–
                    {formatPkr(job.estimatedMaxPkr)}
                  </span>
                </>
              )}
            </div>

            {job.voiceNoteDataUrl && (
              <div className="pt-2">
                <audio controls src={job.voiceNoteDataUrl} className="w-full h-9" />
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Incoming Bids: Bento-Grid Spatial Cards */}
      <div className="space-y-4" data-testid="incoming-bids-list">
        {activeBids.length === 0 ? (
          <div className="liquid-glass-strong rounded-[28px] p-10 text-center space-y-3">
            <p className="text-base font-bold text-zinc-900 dark:text-slate-100">
              {copy.noBidsYet}
            </p>
            <p className="text-sm text-zinc-600 dark:text-slate-400">
              {lang === 'ur'
                ? 'فوری ٹیسٹ کے لیے اوپر "ٹیسٹ بولی منگوائیں" بٹن دبائیں یا دوسرے ٹیب میں مستری موڈ کھولیں۔'
                : 'Click "Simulate Incoming Worker Bid" above to test live bidding solo, or open Technician mode in another tab.'}
            </p>
          </div>
        ) : (
          activeBids.map(({ bid, worker, distanceKm }, index) => {
            if (!worker) return null;
            const isAccepted = bid.status === 'accepted';
            const workerReviews = state.reviews.filter(
              (r) => r.workerId === worker.id
            );
            const isReviewsExpanded = expandedReviewsWorkerId === worker.id;
            return (
              <motion.article
                key={bid.id}
                initial={{ opacity: 0, y: 18, scale: 0.98 }}
                animate={{ opacity: 1, y: 0, scale: 1 }}
                transition={{
                  type: 'spring',
                  stiffness: 380,
                  damping: 30,
                  delay: Math.min(index * 0.05, 0.2),
                }}
                className={`liquid-glass-strong rounded-[28px] p-4 sm:p-5 transition-all ${
                  isAccepted ? 'ring-2 ring-emerald-500' : ''
                }`}
              >
                {/* Modular Bento Grid inside each Bid Card */}
                <div className="grid grid-cols-12 gap-3 items-stretch">
                  {/* Bento Module 1: Technician Photo + Name + CNIC Verified Shield + Rating */}
                  <div className="col-span-12 md:col-span-7 bento-tile rounded-2xl p-3.5 flex items-start gap-3.5">
                    <WorkerAvatar worker={worker} size="lg" showOnlineRing />
                    <div className="min-w-0 flex-1 space-y-1">
                      <div className="flex flex-wrap items-center gap-2">
                        <h3 className="text-base font-extrabold text-zinc-950 dark:text-white truncate">
                          {lang === 'ur' ? worker.fullNameUr : worker.fullName}
                        </h3>
                        <VerifiedBadge
                          verified={worker.kycStatus === 'verified'}
                          lang={lang}
                        />
                      </div>

                      <div className="flex flex-wrap items-center gap-2 text-xs text-zinc-600 dark:text-slate-400">
                        <button
                          type="button"
                          onClick={() =>
                            setExpandedReviewsWorkerId((prev) =>
                              prev === worker.id ? null : worker.id
                            )
                          }
                          className="inline-flex items-center gap-1 text-amber-600 dark:text-amber-400 font-mono-num font-bold hover:underline cursor-pointer"
                        >
                          <Star className="w-3.5 h-3.5 fill-amber-500 text-amber-500" />
                          {worker.rating.toFixed(1)} (
                          {Math.max(worker.reviewCount, workerReviews.length)}) ·{' '}
                          <span className="font-sans underline">
                            {isReviewsExpanded
                              ? lang === 'ur'
                                ? 'ریویوز چھپائیں'
                                : 'Hide Reviews'
                              : lang === 'ur'
                                ? 'ریویوز دیکھیں'
                                : 'View Reviews'}
                          </span>
                        </button>
                        <span aria-hidden="true">·</span>
                        <span className="font-mono-num font-medium">
                          {worker.completedJobs} jobs
                        </span>
                      </div>

                      {bid.note && (
                        <p className="text-xs sm:text-sm text-zinc-700 dark:text-slate-300 pt-1 leading-snug">
                          “{bid.note}”
                        </p>
                      )}
                    </div>
                  </div>

                  {/* Bento Module 2: Distance + Live ETA Countdown */}
                  <div className="col-span-6 md:col-span-2 bento-tile rounded-2xl p-3.5 flex flex-col justify-between">
                    <span className="text-[11px] font-semibold text-zinc-500 dark:text-slate-400 inline-flex items-center gap-1">
                      <Navigation className="w-3 h-3 text-emerald-600 dark:text-emerald-400" />
                      {lang === 'ur' ? 'فاصلہ' : 'Distance'}
                    </span>
                    <div className="mt-2 space-y-1">
                      <p className="text-base font-extrabold font-mono-num text-emerald-700 dark:text-emerald-400 leading-none">
                        {distanceKm} km
                      </p>
                      <p className="text-xs font-mono-num font-bold text-zinc-700 dark:text-slate-300 inline-flex items-center gap-1">
                        <Clock className="w-3 h-3 text-amber-500" />
                        {bid.etaMinutes}m ETA
                      </p>
                    </div>
                  </div>

                  {/* Bento Module 3: Solar Amber PKR Bid Tile */}
                  <div className="col-span-6 md:col-span-3 rounded-2xl bg-amber-500/12 border border-amber-500/30 p-3.5 flex flex-col justify-between">
                    <span className="text-[11px] font-bold text-amber-800 dark:text-amber-300">
                      {lang === 'ur' ? 'استاد کی بولی' : 'Cash Bid (PKR)'}
                    </span>
                    <p className="text-2xl font-extrabold font-mono-num text-amber-700 dark:text-amber-400 mt-1 leading-none">
                      {formatPkr(bid.amountPkr)}
                    </p>
                  </div>

                  {/* Bento Module 4: Full-width 1-Tap Accept / Decline Action Row */}
                  {isReviewsExpanded && (
                    <div className="col-span-12 space-y-1.5 pt-1">
                      <p className="text-[11px] font-extrabold uppercase tracking-wider text-zinc-500 dark:text-slate-400">
                        {lang === 'ur'
                          ? 'گزشتہ کسٹمر ریویوز'
                          : 'Customer Reviews'}
                      </p>
                      <WorkerReviewsList
                        reviews={workerReviews}
                        lang={lang}
                        maxItems={3}
                      />
                    </div>
                  )}

                  <div className="col-span-12 flex flex-wrap sm:flex-nowrap items-center justify-end gap-2.5 pt-1">
                    {job.status === 'open' ? (
                      <>
                        <button
                          type="button"
                          onClick={() => marketplaceStore.declineBid(bid.id)}
                          className="min-h-[48px] px-5 py-2.5 rounded-2xl bento-tile hover:bg-zinc-950/5 dark:hover:bg-white/10 text-zinc-700 dark:text-slate-300 text-sm font-bold flex items-center justify-center gap-1.5 transition-colors cursor-pointer"
                        >
                          <X className="w-4 h-4" />
                          <span>{copy.declineBid}</span>
                        </button>
                        <button
                          type="button"
                          onClick={async () => {
                            await marketplaceStore.acceptBidAsync(job.id, bid.id);
                            onAccepted(job.id);
                          }}
                          className="flex-1 sm:flex-none min-h-[48px] px-7 py-2.5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 active:scale-[0.98] text-white dark:text-[#05140E] text-sm font-extrabold flex items-center justify-center gap-2 shadow-lg shadow-zinc-950/15 dark:shadow-emerald-500/25 transition-all cursor-pointer"
                        >
                          <Check className="w-4 h-4" />
                          <span>{copy.acceptBid}</span>
                        </button>
                      </>
                    ) : isAccepted ? (
                      <button
                        type="button"
                        onClick={() => onAccepted(job.id)}
                        className="min-h-[48px] px-6 py-2.5 rounded-2xl bg-emerald-500 hover:bg-emerald-400 text-[#05140E] text-sm font-extrabold cursor-pointer"
                      >
                        {lang === 'ur' ? 'جاری کام دیکھیں' : 'Open Active Job'}
                      </button>
                    ) : null}
                  </div>
                </div>
              </motion.article>
            );
          })
        )}
      </div>
    </div>
  );
}
