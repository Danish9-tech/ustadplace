import React, { useState } from 'react';
import {
  AlertTriangle,
  ArrowLeft,
  CheckCircle2,
  Copy,
  KeyRound,
  LocateFixed,
  MessageCircle,
  Navigation,
  Phone,
  Radio,
  ShieldAlert,
  ShieldCheck,
  Star,
} from 'lucide-react';
import {
  buildDirectWhatsAppUrl,
  buildFamilySafetyCardText,
  buildFamilySafetyWhatsAppUrl,
  formatPkr,
  haversineDistanceKm,
  toTelHref,
} from '../lib/domain';
import {
  getNeighborhoodById,
  QUICK_REVIEW_TAGS,
  t,
  TRADES,
} from '../lib/i18n';
import {
  estimateKarachiEtaMinutes,
  type ResolvedTheme,
} from '../lib/theme';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import { requestCurrentGpsLocation } from '../lib/devicePermissions';
import { isSupabaseConfigured } from '../lib/supabase';
import { KarachiRadarMap } from './KarachiRadarMap';
import { VerifiedBadge, WorkerAvatar } from './SharedUi';

interface ActiveJobViewProps {
  jobId: string;
  theme?: ResolvedTheme;
  onBack: () => void;
}

export function ActiveJobView({
  jobId,
  theme = 'daylight',
  onBack,
}: ActiveJobViewProps) {
  const state = useMarketplaceStore();
  const lang = state.language;
  const copy = t(lang);

  const job =
    state.jobs.find((j) => j.id === jobId) ??
    state.jobs.find((j) => j.assignedWorkerId);

  const worker = job?.assignedWorkerId
    ? state.workers.find((w) => w.id === job.assignedWorkerId)
    : undefined;

  const acceptedBid = job?.acceptedBidId
    ? state.bids.find((b) => b.id === job.acceptedBidId)
    : undefined;

  const [showSafetyPreview, setShowSafetyPreview] = useState(false);
  const [copiedSafety, setCopiedSafety] = useState(false);
  const [syncingCustomerGps, setSyncingCustomerGps] = useState(false);
  const [customerGpsNotice, setCustomerGpsNotice] = useState<string | null>(null);

  // In-app SOS & Dispute ticket state
  const [showSosForm, setShowSosForm] = useState(false);
  const [sosCategory, setSosCategory] = useState<'sos' | 'dispute'>('sos');
  const [sosDetails, setSosDetails] = useState('');
  const [sosSubmitting, setSosSubmitting] = useState(false);
  const [sosTicketId, setSosTicketId] = useState<string | null>(null);

  // Rating state
  const [showReviewForm, setShowReviewForm] = useState(false);
  const [rating, setRating] = useState(5);
  const [selectedTags, setSelectedTags] = useState<string[]>(['On Time', 'Fair Price']);
  const [comment, setComment] = useState('');

  const existingReview = job
    ? state.reviews.find((r) => r.jobId === job.id)
    : undefined;
  const isReviewed = Boolean(job?.reviewed || existingReview);
  const isReviewFormVisible =
    !isReviewed && (showReviewForm || job?.status === 'completed');

  if (!job || !worker) {
    return (
      <div className="max-w-xl mx-auto liquid-glass-strong rounded-[28px] p-8 text-center space-y-4">
        <h2 className="text-lg font-extrabold text-zinc-950 dark:text-white">
          {lang === 'ur' ? 'کوئی جاری کام منتخب نہیں' : 'No active assigned job yet'}
        </h2>
        <p className="text-sm text-zinc-600 dark:text-slate-400">
          {lang === 'ur'
            ? 'براہ راست رابطہ کھولنے کے لیے پہلے بولی روم سے کسی استاد کی بولی منظور کریں۔'
            : 'Accept a verified technician bid in the Live Bidding Room to unlock direct phone & WhatsApp contact.'}
        </p>
        <button
          type="button"
          onClick={onBack}
          className="min-h-[48px] px-6 py-2.5 rounded-2xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] font-bold text-sm cursor-pointer"
        >
          {lang === 'ur' ? 'ریڈار نقشے پر واپس' : 'Back to Radar Map'}
        </button>
      </div>
    );
  }

  const area = getNeighborhoodById(job.neighborhoodId);
  const agreedAmount = acceptedBid?.amountPkr ?? job.offerPricePkr ?? worker.startingRatePkr;
  const progressPct = job.status === 'completed' ? 100 : job.workerProgressPct ?? 25;
  const liveGpsEnabled = isSupabaseConfigured();
  const liveDistanceKm = haversineDistanceKm(
    job.lat,
    job.lng,
    worker.lat,
    worker.lng
  );
  const liveEtaMinutes = estimateKarachiEtaMinutes(liveDistanceKm);

  const safetyCardText = buildFamilySafetyCardText(
    job,
    worker,
    area.nameEn,
    agreedAmount
  );
  const safetyWaUrl = buildFamilySafetyWhatsAppUrl(
    job,
    worker,
    area.nameEn,
    agreedAmount
  );
  const directWaUrl = buildDirectWhatsAppUrl(
    worker.phone,
    `Assalam-o-Alaikum ${worker.fullName}, I accepted your UstadPlace bid (${formatPkr(
      agreedAmount
    )}) for ${job.titleEn} in ${area.nameEn}.`
  );

  const toggleTag = (tag: string) => {
    setSelectedTags((prev) =>
      prev.includes(tag) ? prev.filter((item) => item !== tag) : [...prev, tag]
    );
  };

  const handleCopySafety = async () => {
    try {
      await navigator.clipboard.writeText(safetyCardText);
      setCopiedSafety(true);
      window.setTimeout(() => setCopiedSafety(false), 2000);
    } catch {
      setShowSafetyPreview(true);
    }
  };

  const handleCompleteSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    marketplaceStore.completeAndRateJob(job.id, rating, selectedTags, comment);
    setShowReviewForm(false);
  };

  return (
    <div className="max-w-5xl mx-auto space-y-6">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-3">
          <button
            type="button"
            onClick={onBack}
            aria-label="Back to Radar Map"
            className="min-w-[48px] min-h-[48px] rounded-2xl liquid-glass flex items-center justify-center text-zinc-800 dark:text-slate-200 cursor-pointer"
          >
            <ArrowLeft className="w-5 h-5" />
          </button>
          <div>
            <h1 className="text-2xl font-extrabold tracking-tight text-zinc-950 dark:text-white">
              {copy.activeJobHeading}
            </h1>
            <p className="text-xs font-medium text-zinc-600 dark:text-slate-400">
              {lang === 'ur' ? job.titleUr : job.titleEn} ·{' '}
              <span className="font-mono-num text-amber-600 dark:text-amber-400 font-bold">
                {formatPkr(agreedAmount)}
              </span>
            </p>
          </div>
        </div>

        <span
          className={`text-xs font-bold px-3.5 py-1.5 rounded-full border ${
            job.status === 'completed'
              ? 'bg-emerald-500/15 border-emerald-500/40 text-emerald-700 dark:text-emerald-300'
              : 'bg-emerald-500/12 border-emerald-500/35 text-emerald-700 dark:text-emerald-400'
          }`}
        >
          {job.status === 'completed'
            ? lang === 'ur'
              ? 'کام مکمل ہو گیا'
              : 'Job Completed'
            : progressPct >= 100
            ? lang === 'ur'
              ? 'استاد پہنچ چکے ہیں'
              : 'Technician Arrived'
            : `${lang === 'ur' ? 'راستے میں' : 'Arriving'} · ${progressPct}%`}
        </span>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-[1fr_410px] gap-6 items-start">
        {/* Left: Live Arrival Map & Progress Bento Card */}
        <div className="space-y-4">
          <KarachiRadarMap
            center={{ ...area, lat: job.lat, lng: job.lng }}
            workers={[]}
            routeTarget={{
              workerLat: worker.lat,
              workerLng: worker.lng,
              workerName: worker.fullName,
              progressPct,
              isLiveGps: liveGpsEnabled,
            }}
            lang={lang}
            theme={theme}
            className="h-[360px] lg:h-[460px]"
          />

          <div className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
            <div className="flex items-center justify-between text-sm">
              <span className="font-bold text-zinc-900 dark:text-slate-100 flex items-center gap-2">
                <Navigation className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
                {lang === 'ur' ? 'استاد کی آمد کی پیش رفت' : 'Live Worker Arrival Progress'}
              </span>
              <span className="font-mono-num font-extrabold text-emerald-700 dark:text-emerald-400">
                {liveGpsEnabled && job.status === 'arriving'
                  ? `${liveDistanceKm} km · ~${liveEtaMinutes} min`
                  : `${progressPct}%`}
              </span>
            </div>

            <div className="h-2.5 w-full rounded-full bg-zinc-950/10 dark:bg-white/10 overflow-hidden">
              <div
                className="h-full bg-emerald-500 rounded-full transition-all duration-300"
                style={{ width: `${progressPct}%` }}
              />
            </div>

            <div className="flex items-center justify-between text-xs text-zinc-500 dark:text-slate-400 font-medium">
              <span>{lang === 'ur' ? 'بولی منظور' : 'Bid Accepted'}</span>
              <span>{lang === 'ur' ? 'راستے میں' : 'En Route'}</span>
              <span>{lang === 'ur' ? 'پہنچ گئے' : 'Arrived'}</span>
            </div>

            {liveGpsEnabled ? (
              <div className="rounded-2xl bento-tile px-3.5 py-2.5 space-y-2 text-xs">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <span className="inline-flex items-center gap-1.5 font-bold text-emerald-700 dark:text-emerald-400">
                    <Radio className="w-3.5 h-3.5 animate-pulse" />
                    <span>
                      {lang === 'ur'
                        ? 'لائیو GPS ٹریکنگ فعال ہے'
                        : 'Real-Time GPS Tracking Active'}
                    </span>
                  </span>
                  <span className="font-mono-num text-[11px] text-zinc-600 dark:text-slate-300">
                    Ustad: {worker.lat.toFixed(5)}°N, {worker.lng.toFixed(5)}°E
                  </span>
                </div>
                <div className="flex flex-wrap items-center justify-between gap-2 pt-1 border-t border-zinc-900/8 dark:border-white/8">
                  <span className="font-mono-num text-[11px] text-zinc-500 dark:text-slate-400">
                    Your Pin: {job.lat.toFixed(5)}°N, {job.lng.toFixed(5)}°E
                  </span>
                  {job.status !== 'completed' && (
                    <button
                      type="button"
                      disabled={syncingCustomerGps}
                      onClick={async () => {
                        setSyncingCustomerGps(true);
                        setCustomerGpsNotice(null);
                        const gps = await requestCurrentGpsLocation(lang);
                        setSyncingCustomerGps(false);
                        if (
                          gps.ok &&
                          typeof gps.lat === 'number' &&
                          typeof gps.lng === 'number'
                        ) {
                          marketplaceStore.updateJobLocation(
                            job.id,
                            gps.lat,
                            gps.lng
                          );
                        } else if (gps.error) {
                          setCustomerGpsNotice(gps.error);
                        }
                      }}
                      className="px-2.5 py-1 rounded-lg bg-emerald-500/15 hover:bg-emerald-500/25 text-emerald-700 dark:text-emerald-300 font-bold inline-flex items-center gap-1 cursor-pointer"
                    >
                      <LocateFixed
                        className={`w-3 h-3 ${syncingCustomerGps ? 'animate-spin' : ''}`}
                      />
                      <span>
                        {syncingCustomerGps
                          ? 'Locating...'
                          : lang === 'ur'
                            ? 'میری لائیو لوکیشن لگائیں'
                            : 'Sync My Doorstep GPS'}
                      </span>
                    </button>
                  )}
                </div>
                {customerGpsNotice && (
                  <p className="text-[11px] text-amber-600 dark:text-amber-400 font-medium">
                    {customerGpsNotice}
                  </p>
                )}
              </div>
            ) : (
              job.status === 'arriving' &&
              progressPct < 100 && (
                <button
                  type="button"
                  onClick={() => marketplaceStore.advanceWorkerArrival(job.id)}
                  className="min-h-[44px] px-4 rounded-xl bento-tile text-xs font-bold text-emerald-700 dark:text-emerald-400 hover:bg-emerald-500/10 transition-colors cursor-pointer"
                >
                  {lang === 'ur'
                    ? 'لائیو لوکیشن اپڈیٹ کریں (+25%)'
                    : 'Simulate live GPS arrival step (+25%)'}
                </button>
              )
            )}
          </div>
        </div>

        {/* Right: Bento Grid Direct Contact, Safety Card & Rating */}
        <div className="space-y-4">
          <div className="liquid-glass-strong rounded-[28px] p-5 space-y-4">
            <div className="flex items-center gap-3.5">
              <WorkerAvatar worker={worker} size="lg" showOnlineRing />
              <div className="min-w-0">
                <h2 className="text-lg font-extrabold text-zinc-950 dark:text-white truncate">
                  {lang === 'ur' ? worker.fullNameUr : worker.fullName}
                </h2>
                <p className="text-xs text-zinc-600 dark:text-slate-400 mt-0.5">
                  {TRADES[worker.trade].labelEn} ·{' '}
                  <span className="font-mono-num text-amber-600 dark:text-amber-400 font-bold">
                    ★ {worker.rating.toFixed(1)}
                  </span>{' '}
                  · {worker.completedJobs} jobs
                </p>
                <div className="mt-1">
                  <VerifiedBadge
                    verified={worker.kycStatus === 'verified'}
                    lang={lang}
                  />
                </div>
              </div>
            </div>

            <div className="bento-tile rounded-2xl p-3.5 flex items-center justify-between text-sm">
              <div>
                <p className="text-[11px] font-semibold text-zinc-500 dark:text-slate-400">
                  {lang === 'ur' ? 'طے شدہ کیش کرایہ' : 'Agreed Cash Fare'}
                </p>
                <p className="text-xs font-mono-num text-zinc-600 dark:text-slate-300 mt-0.5">
                  {worker.phone} · CNIC {worker.cnicNumber.slice(0, 6)}*****-
                  {worker.cnicNumber.slice(-1)}
                </p>
              </div>
              <span className="text-xl font-extrabold font-mono-num text-amber-600 dark:text-amber-400 shrink-0">
                {formatPkr(agreedAmount)}
              </span>
            </div>

            {/* Unlocked Direct Phone Call & WhatsApp */}
            <div className="grid grid-cols-2 gap-2.5">
              <a
                href={toTelHref(worker.phone)}
                className="min-h-[48px] px-3 py-2.5 rounded-2xl bg-emerald-500 hover:bg-emerald-400 text-[#05140E] font-extrabold text-sm flex items-center justify-center gap-2 shadow-lg shadow-emerald-500/20 transition-colors"
              >
                <Phone className="w-4 h-4" />
                <span>{copy.callWorker}</span>
              </a>

              <a
                href={directWaUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="min-h-[48px] px-3 py-2.5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-white/10 dark:hover:bg-white/15 text-white font-bold text-sm flex items-center justify-center gap-2 transition-colors"
              >
                <MessageCircle className="w-4 h-4 text-emerald-400" />
                <span>{copy.whatsappWorker}</span>
              </a>
            </div>
          </div>

          {/* 4-Digit Doorstep Job-Start PIN (Yango-style physical verification) */}
          {job.startPin && (
            <div className="liquid-glass-strong rounded-[28px] border-emerald-500/35 p-5 flex items-center justify-between gap-4">
              <div className="space-y-1">
                <p className="text-xs font-extrabold uppercase tracking-wider text-emerald-700 dark:text-emerald-400 inline-flex items-center gap-1.5">
                  {job.pinVerifiedAt ? (
                    <ShieldCheck className="w-4 h-4" />
                  ) : (
                    <KeyRound className="w-4 h-4" />
                  )}
                  <span>
                    {lang === 'ur'
                      ? 'دہلیز تصدیقی پن (Start PIN)'
                      : 'Doorstep Job-Start PIN'}
                  </span>
                </p>
                <p className="text-xs text-zinc-600 dark:text-slate-300 leading-relaxed">
                  {job.pinVerifiedAt
                    ? lang === 'ur'
                      ? 'استاد نے پن کی تصدیق کر دی ہے — کام محفوظ طریقے سے شروع ہے۔'
                      : 'PIN verified by your Ustad at the doorstep.'
                    : lang === 'ur'
                      ? 'استاد کے پہنچنے پر یہ 4 ہندسوں کا پن بتائیں تاکہ کام شروع ہو سکے۔'
                      : 'Share this 4-digit PIN with your Ustad when they arrive to verify identity.'}
                </p>
              </div>
              <div className="shrink-0 text-right">
                <div className="px-4 py-2.5 rounded-2xl bento-tile border border-emerald-500/30 font-mono-num text-2xl font-black tracking-[0.25em] text-zinc-950 dark:text-white">
                  {job.startPin}
                </div>
                {job.pinVerifiedAt && (
                  <span className="inline-block mt-1 text-[10px] font-bold text-emerald-700 dark:text-emerald-400">
                    PIN VERIFIED
                  </span>
                )}
              </div>
            </div>
          )}

          {/* In-App SOS & Dispute Shield */}
          <div className="liquid-glass-strong rounded-[28px] border-rose-500/25 p-5 space-y-3">
            <div className="flex items-center justify-between gap-2">
              <p className="text-xs font-extrabold text-rose-700 dark:text-rose-400 inline-flex items-center gap-1.5">
                <AlertTriangle className="w-4 h-4" />
                <span>
                  {lang === 'ur'
                    ? 'ہنگامی مدد / شکایت (24/7 فلیٹ روم)'
                    : '24/7 Trust & Safety Shield'}
                </span>
              </p>
              {!showSosForm && (
                <div className="flex items-center gap-1.5">
                  <button
                    type="button"
                    onClick={() => {
                      setSosCategory('dispute');
                      setShowSosForm(true);
                    }}
                    className="px-3 py-1.5 rounded-xl bento-tile text-xs font-bold text-zinc-700 dark:text-slate-200 hover:bg-zinc-200/70 dark:hover:bg-white/10 cursor-pointer"
                  >
                    {lang === 'ur' ? 'شکایت' : 'Dispute'}
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      setSosCategory('sos');
                      setShowSosForm(true);
                    }}
                    className="px-3 py-1.5 rounded-xl bg-rose-600 hover:bg-rose-500 text-white text-xs font-extrabold cursor-pointer"
                  >
                    SOS
                  </button>
                </div>
              )}
            </div>

            {sosTicketId && (
              <div className="rounded-2xl bg-emerald-500/15 border border-emerald-500/30 px-3.5 py-2.5 text-xs font-semibold text-emerald-900 dark:text-emerald-200">
                Alert dispatched to UstadPlace Fleetroom Ops (#{sosTicketId.slice(0, 8)}).
              </div>
            )}

            {showSosForm && (
              <form
                onSubmit={async (e) => {
                  e.preventDefault();
                  if (!sosDetails.trim()) return;
                  setSosSubmitting(true);
                  const created = await marketplaceStore.submitSupportTicketAsync({
                    jobId: job.id,
                    category: sosCategory,
                    priority: sosCategory === 'sos' ? 'critical' : 'high',
                    subject:
                      sosCategory === 'sos'
                        ? `SOS Emergency on ${job.titleEn}`
                        : `Dispute on ${job.titleEn}`,
                    description: sosDetails.trim(),
                  });
                  setSosSubmitting(false);
                  setSosTicketId(created.id);
                  setSosDetails('');
                  setShowSosForm(false);
                }}
                className="space-y-2.5 pt-1"
              >
                <div className="flex gap-2">
                  <button
                    type="button"
                    onClick={() => setSosCategory('sos')}
                    className={`flex-1 py-2 rounded-xl text-xs font-bold cursor-pointer ${
                      sosCategory === 'sos'
                        ? 'bg-rose-600 text-white'
                        : 'bento-tile text-zinc-700 dark:text-slate-300'
                    }`}
                  >
                    SOS Emergency
                  </button>
                  <button
                    type="button"
                    onClick={() => setSosCategory('dispute')}
                    className={`flex-1 py-2 rounded-xl text-xs font-bold cursor-pointer ${
                      sosCategory === 'dispute'
                        ? 'bg-amber-500 text-zinc-950'
                        : 'bento-tile text-zinc-700 dark:text-slate-300'
                    }`}
                  >
                    Price / Work Dispute
                  </button>
                </div>
                <textarea
                  rows={2}
                  required
                  value={sosDetails}
                  onChange={(e) => setSosDetails(e.target.value)}
                  placeholder={
                    sosCategory === 'sos'
                      ? 'Describe the urgent safety issue for immediate Fleetroom callback...'
                      : 'Explain what happened (overcharge, delay, quality issue)...'
                  }
                  className="w-full rounded-2xl bento-tile px-3.5 py-2.5 text-xs text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-rose-500/40"
                />
                <div className="flex justify-end gap-2">
                  <button
                    type="button"
                    onClick={() => setShowSosForm(false)}
                    className="px-3.5 py-2 rounded-xl bento-tile text-xs font-semibold text-zinc-700 dark:text-slate-300 cursor-pointer"
                  >
                    Cancel
                  </button>
                  <button
                    type="submit"
                    disabled={sosSubmitting}
                    className="px-4 py-2 rounded-xl bg-rose-600 hover:bg-rose-500 disabled:opacity-60 text-white text-xs font-extrabold cursor-pointer"
                  >
                    {sosSubmitting ? 'Sending...' : 'Send to Ops'}
                  </button>
                </div>
              </form>
            )}
          </div>

          {/* Family Safety Share Bento Card */}
          <div className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
            <div className="flex items-start gap-3">
              <ShieldAlert className="w-5 h-5 text-emerald-600 dark:text-emerald-400 shrink-0 mt-0.5" />
              <div>
                <h3 className="text-sm font-extrabold text-zinc-950 dark:text-white">
                  {copy.familySafetyShare}
                </h3>
                <p className="text-xs text-zinc-600 dark:text-slate-400 mt-0.5">
                  {lang === 'ur'
                    ? 'استاد کا نام، فون نمبر، تصدیق شدہ شناختی کارڈ اور لوکیشن گھر والوں کو واٹس ایپ پر بھیجیں۔'
                    : 'Send technician name, phone, NADRA CNIC status, and job pin to family on WhatsApp.'}
                </p>
              </div>
            </div>

            <div className="flex flex-wrap gap-2">
              <a
                href={safetyWaUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="flex-1 min-h-[48px] px-3.5 py-2 rounded-2xl bg-emerald-500/12 hover:bg-emerald-500/20 border border-emerald-500/35 text-emerald-800 dark:text-emerald-300 font-bold text-xs sm:text-sm flex items-center justify-center gap-2 transition-colors"
              >
                <MessageCircle className="w-4 h-4" />
                <span>{lang === 'ur' ? 'واٹس ایپ سیفٹی کارڈ' : 'Share via WhatsApp'}</span>
              </a>
              <button
                type="button"
                onClick={() => setShowSafetyPreview((v) => !v)}
                className="min-h-[48px] px-4 py-2 rounded-2xl bento-tile text-zinc-800 dark:text-slate-200 text-xs font-bold cursor-pointer"
              >
                {showSafetyPreview ? 'Hide Card' : 'Preview Card'}
              </button>
            </div>

            {showSafetyPreview && (
              <div className="bento-tile rounded-2xl p-3.5 space-y-2">
                <pre className="text-xs text-zinc-700 dark:text-slate-300 whitespace-pre-wrap font-sans leading-relaxed">
                  {safetyCardText}
                </pre>
                <button
                  type="button"
                  onClick={handleCopySafety}
                  className="text-xs font-bold text-emerald-700 dark:text-emerald-400 inline-flex items-center gap-1.5 hover:underline cursor-pointer"
                >
                  <Copy className="w-3.5 h-3.5" />
                  <span>{copiedSafety ? 'Copied!' : 'Copy safety text'}</span>
                </button>
              </div>
            )}
          </div>

          {/* Complete & Rate Job */}
          <div className="liquid-glass-strong rounded-[28px] p-5 space-y-4">
            {isReviewed ? (
              <div className="space-y-3">
                <div className="flex items-center gap-3 text-emerald-700 dark:text-emerald-300">
                  <CheckCircle2 className="w-6 h-6 shrink-0 text-emerald-500" />
                  <div>
                    <p className="text-sm font-extrabold">
                      {lang === 'ur'
                        ? 'کام مکمل اور ریٹنگ محفوظ ہو گئی!'
                        : 'Job Completed & Review Submitted!'}
                    </p>
                    <p className="text-xs text-zinc-600 dark:text-slate-400 mt-0.5">
                      {worker.fullName} · ★ {worker.rating.toFixed(1)} ({worker.completedJobs} jobs)
                    </p>
                  </div>
                </div>
                {existingReview && (
                  <div className="bento-tile rounded-2xl p-3.5 space-y-1.5">
                    <div className="flex items-center gap-1">
                      {[1, 2, 3, 4, 5].map((star) => (
                        <Star
                          key={star}
                          className={`w-4 h-4 ${
                            star <= existingReview.rating
                              ? 'text-amber-500 fill-amber-500'
                              : 'text-zinc-300 dark:text-slate-700'
                          }`}
                        />
                      ))}
                    </div>
                    {existingReview.tags.length > 0 && (
                      <div className="flex flex-wrap gap-1.5">
                        {existingReview.tags.map((tg) => (
                          <span
                            key={tg}
                            className="px-2 py-0.5 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-300 text-[11px] font-bold"
                          >
                            {tg}
                          </span>
                        ))}
                      </div>
                    )}
                    {existingReview.comment && (
                      <p className="text-xs text-zinc-700 dark:text-slate-300">
                        “{existingReview.comment}”
                      </p>
                    )}
                  </div>
                )}
              </div>
            ) : !isReviewFormVisible ? (
              <button
                type="button"
                onClick={() => setShowReviewForm(true)}
                className="w-full min-h-[48px] px-4 py-3 rounded-2xl bg-amber-500 hover:bg-amber-400 text-[#181002] font-extrabold text-sm shadow-lg shadow-amber-500/20 transition-colors cursor-pointer"
              >
                {copy.completeAndRate}
              </button>
            ) : (
              <form onSubmit={handleCompleteSubmit} className="space-y-4">
                <div>
                  {job.status === 'completed' && (
                    <p className="text-xs font-extrabold uppercase tracking-wider text-emerald-700 dark:text-emerald-400 mb-1">
                      {lang === 'ur'
                        ? 'استاد نے کام مکمل کر دیا ہے — براہ کرم اسٹار ریٹنگ دیں'
                        : 'Work Completed — Rate & Review Your Technician'}
                    </p>
                  )}
                  <p className="text-sm font-bold text-zinc-900 dark:text-slate-100 mb-2">
                    {lang === 'ur'
                      ? `${worker.fullNameUr} کو ریٹنگ دیں`
                      : `Rate ${worker.fullName}`}
                  </p>
                  <div className="flex items-center gap-2">
                    {[1, 2, 3, 4, 5].map((star) => (
                      <button
                        key={star}
                        type="button"
                        aria-label={`Rate ${star} stars`}
                        onClick={() => setRating(star)}
                        className="min-w-[48px] min-h-[48px] rounded-2xl bento-tile flex items-center justify-center cursor-pointer"
                      >
                        <Star
                          className={`w-6 h-6 ${
                            star <= rating
                              ? 'text-amber-500 fill-amber-500'
                              : 'text-zinc-400 dark:text-slate-600'
                          }`}
                        />
                      </button>
                    ))}
                  </div>
                </div>

                <div className="flex flex-wrap gap-2">
                  {QUICK_REVIEW_TAGS.map((tag) => {
                    const active = selectedTags.includes(tag.en);
                    return (
                      <button
                        key={tag.id}
                        type="button"
                        onClick={() => toggleTag(tag.en)}
                        className={`min-h-[40px] px-3.5 py-1.5 rounded-full border text-xs font-bold transition-colors cursor-pointer ${
                          active
                            ? 'bg-emerald-500/15 border-emerald-500 text-emerald-800 dark:text-emerald-300'
                            : 'bento-tile text-zinc-700 dark:text-slate-300'
                        }`}
                      >
                        {lang === 'ur' ? tag.ur : tag.en}
                      </button>
                    );
                  })}
                </div>

                <textarea
                  rows={2}
                  value={comment}
                  onChange={(e) => setComment(e.target.value)}
                  placeholder={
                    lang === 'ur'
                      ? 'مختصر رائے لکھیں (اختیاری)...'
                      : 'Short feedback for Karachi neighbors (optional)...'
                  }
                  className="w-full rounded-2xl bento-tile focus:ring-2 focus:ring-amber-500/50 focus:outline-none px-3.5 py-2.5 text-sm text-zinc-950 dark:text-slate-100 placeholder:text-zinc-400 dark:placeholder:text-slate-500"
                />

                <button
                  type="submit"
                  className="w-full min-h-[48px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer"
                >
                  {copy.submitReview}
                </button>
              </form>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
