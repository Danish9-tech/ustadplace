import React, { useEffect, useState } from 'react';
import {
  AlertTriangle,
  ArrowLeft,
  Banknote,
  CheckCircle2,
  ExternalLink,
  KeyRound,
  LocateFixed,
  MapPin,
  MessageCircle,
  Phone,
  Radio,
  ShieldCheck,
} from 'lucide-react';
import {
  buildDirectWhatsAppUrl,
  buildGoogleMapsUrl,
  formatPkr,
  haversineDistanceKm,
  toTelHref,
} from '../lib/domain';
import {
  requestCurrentGpsLocation,
  watchTechnicianGps,
} from '../lib/devicePermissions';
import { getNeighborhoodById, t, TRADES } from '../lib/i18n';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import { isSupabaseConfigured } from '../lib/supabase';
import { isUuid } from '../lib/supabaseMarketplace';

interface WorkerActiveJobProps {
  onBack: () => void;
}

export function WorkerActiveJob({ onBack }: WorkerActiveJobProps) {
  const state = useMarketplaceStore();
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

  const activeJob = worker
    ? state.jobs.find(
        (j) =>
          j.assignedWorkerId === worker.id &&
          (j.status === 'arriving' || j.status === 'assigned')
      ) ??
      state.jobs.find(
        (j) => j.assignedWorkerId === worker.id && j.status === 'completed'
      )
    : undefined;

  const [cashCollectedBanner, setCashCollectedBanner] = useState(false);
  const [pinInput, setPinInput] = useState('');
  const [pinStatus, setPinStatus] = useState<{ ok?: boolean; error?: string } | null>(null);
  const [pinSubmitting, setPinSubmitting] = useState(false);
  const [showSosForm, setShowSosForm] = useState(false);
  const [sosText, setSosText] = useState('');
  const [sosSentId, setSosSentId] = useState<string | null>(null);
  const [gpsNotice, setGpsNotice] = useState<string | null>(null);
  const [gpsUpdating, setGpsUpdating] = useState(false);

  const workerId = worker?.id;
  const activeJobStatus = activeJob?.status;

  useEffect(() => {
    if (
      !isLiveWorkerSession ||
      !workerId ||
      !activeJobStatus ||
      activeJobStatus === 'completed'
    ) {
      return;
    }
    return watchTechnicianGps({
      lang,
      minIntervalMs: 4500,
      onUpdate: ({ lat, lng }) => {
        marketplaceStore.updateWorkerLocation(workerId, lat, lng);
        setGpsNotice(null);
      },
      onError: (msg) => setGpsNotice(msg),
    });
  }, [isLiveWorkerSession, workerId, activeJobStatus, lang]);

  if (!worker || !activeJob) {
    return (
      <div className="max-w-2xl mx-auto space-y-6">
        <button
          type="button"
          onClick={onBack}
          className="inline-flex items-center gap-2 text-sm font-semibold text-zinc-700 dark:text-slate-300 hover:text-zinc-950 dark:hover:text-white cursor-pointer"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>{lang === 'ur' ? 'ڈیش بورڈ پر واپس' : 'Back to Job Feed'}</span>
        </button>

        <div className="liquid-glass-strong rounded-[28px] p-8 text-center space-y-3">
          <h2 className="text-xl font-extrabold text-zinc-950 dark:text-white">
            {lang === 'ur'
              ? 'فی الحال کوئی منظور شدہ کام نہیں ہے'
              : 'No active assigned job yet'}
          </h2>
          <p className="text-sm text-zinc-600 dark:text-slate-400">
            {lang === 'ur'
              ? 'قریبی کام پر بولی لگائیں۔ جیسے ہی کسٹمر بولی منظور کرے گا، یہاں گوگل میپس راستہ اور فون نمبر کھل جائے گا۔'
              : 'Place a 1-tap bid on a nearby request. Once accepted by the customer, Google Maps navigation and direct call controls unlock here.'}
          </p>
          <button
            type="button"
            onClick={onBack}
            className="min-h-[48px] px-6 py-2.5 rounded-2xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer"
          >
            {lang === 'ur' ? 'قریبی کام دیکھیں' : 'Browse Nearby Requests'}
          </button>
        </div>
      </div>
    );
  }

  const area = getNeighborhoodById(activeJob.neighborhoodId);
  const acceptedBid = activeJob.acceptedBidId
    ? state.bids.find((b) => b.id === activeJob.acceptedBidId)
    : undefined;
  const cashAmount =
    acceptedBid?.amountPkr ?? activeJob.offerPricePkr ?? worker.startingRatePkr;

  const googleMapsUrl = buildGoogleMapsUrl(activeJob.lat, activeJob.lng);
  const customerWaUrl = buildDirectWhatsAppUrl(
    activeJob.customerPhone,
    `Assalam-o-Alaikum ${activeJob.customerName}, main ${worker.fullName} (UstadPlace) aap ke ghar ${area.nameEn} ki taraf aa raha hoon.`
  );

  return (
    <div className="max-w-2xl mx-auto space-y-6">
      <div className="flex items-center gap-3">
        <button
          type="button"
          onClick={onBack}
          aria-label="Back to Worker Dashboard"
          className="min-w-[48px] min-h-[48px] rounded-2xl liquid-glass flex items-center justify-center text-zinc-800 dark:text-slate-200 cursor-pointer"
        >
          <ArrowLeft className="w-5 h-5" />
        </button>
        <div>
          <h1 className="text-2xl font-extrabold text-zinc-950 dark:text-white">
            {lang === 'ur'
              ? 'جاری کام — راستہ اور کیش وصولی'
              : 'Active Job Navigation & Cash'}
          </h1>
          <p className="text-xs font-medium text-zinc-600 dark:text-slate-400">
            {TRADES[activeJob.trade].labelEn} · {area.nameEn}
          </p>
        </div>
      </div>

      <div className="liquid-glass-strong rounded-[32px] p-6 space-y-5">
        <div className="flex items-start justify-between gap-4">
          <div className="space-y-1">
            <p className="text-xs font-bold text-emerald-700 dark:text-emerald-400">
              {activeJob.status === 'completed'
                ? lang === 'ur'
                  ? 'مکمل شدہ کام'
                  : 'Completed Job'
                : lang === 'ur'
                ? 'منظور شدہ کسٹمر کام'
                : 'Assigned Customer Job'}
            </p>
            <h2 className="text-xl font-extrabold text-zinc-950 dark:text-white">
              {lang === 'ur' ? activeJob.titleUr : activeJob.titleEn}
            </h2>
            <p className="text-sm text-zinc-700 dark:text-slate-300">
              {activeJob.customerName} ·{' '}
              <span className="font-mono-num">{activeJob.customerPhone}</span>
            </p>
          </div>

          <div className="text-right shrink-0">
            <p className="text-xs text-zinc-500 dark:text-slate-400">
              {lang === 'ur' ? 'نقد وصولی (0% کمیشن)' : 'Cash Fare (0% Fee)'}
            </p>
            <p className="text-2xl font-extrabold font-mono-num text-amber-600 dark:text-amber-400">
              {formatPkr(cashAmount)}
            </p>
          </div>
        </div>

        <div className="bento-tile rounded-2xl p-4 flex items-start gap-3">
          <MapPin className="w-5 h-5 text-emerald-600 dark:text-emerald-400 shrink-0 mt-0.5" />
          <div className="text-sm">
            <p className="font-bold text-zinc-950 dark:text-slate-100">
              {lang === 'ur' ? area.nameUr : area.nameEn}
            </p>
            <p className="text-zinc-600 dark:text-slate-400 mt-0.5">
              {activeJob.addressNote}
            </p>
          </div>
        </div>

        <a
          href={googleMapsUrl}
          target="_blank"
          rel="noopener noreferrer"
          className="w-full min-h-[54px] px-5 py-3 rounded-2xl bg-emerald-500/15 hover:bg-emerald-500/25 border border-emerald-500/40 text-emerald-800 dark:text-emerald-200 font-extrabold text-base flex items-center justify-center gap-2.5 transition-colors"
        >
          <ExternalLink className="w-5 h-5" />
          <span>{copy.openGoogleMaps}</span>
        </a>

        {activeJob.status !== 'completed' && (
          <div className="rounded-2xl bento-tile p-3.5 flex flex-wrap items-center justify-between gap-2 text-xs">
            <div className="space-y-0.5">
              <p className="font-bold text-emerald-700 dark:text-emerald-400 inline-flex items-center gap-1.5">
                <Radio className="w-3.5 h-3.5 animate-pulse" />
                <span>
                  {lang === 'ur'
                    ? 'کسٹمر کو لائیو GPS لوکیشن جا رہی ہے'
                    : 'Sharing Live GPS to Customer Map'}
                </span>
              </p>
              <p className="font-mono-num text-[11px] text-zinc-600 dark:text-slate-400">
                {haversineDistanceKm(activeJob.lat, activeJob.lng, worker.lat, worker.lng)} km away ·{' '}
                {worker.lat.toFixed(5)}°N, {worker.lng.toFixed(5)}°E
              </p>
              {gpsNotice && (
                <p className="text-[11px] text-amber-600 dark:text-amber-400 font-medium">
                  {gpsNotice}
                </p>
              )}
            </div>
            <button
              type="button"
              disabled={gpsUpdating}
              onClick={async () => {
                setGpsUpdating(true);
                const gps = await requestCurrentGpsLocation(lang);
                setGpsUpdating(false);
                if (gps.ok && typeof gps.lat === 'number' && typeof gps.lng === 'number') {
                  marketplaceStore.updateWorkerLocation(worker.id, gps.lat, gps.lng);
                  setGpsNotice(null);
                } else if (gps.error) {
                  setGpsNotice(gps.error);
                }
              }}
              className="min-h-[38px] px-3 rounded-xl bento-tile text-xs font-bold text-emerald-700 dark:text-emerald-400 inline-flex items-center gap-1.5 cursor-pointer"
            >
              <LocateFixed className={`w-3.5 h-3.5 ${gpsUpdating ? 'animate-spin' : ''}`} />
              <span>{gpsUpdating ? 'Locating...' : 'Sync GPS Now'}</span>
            </button>
          </div>
        )}

        <div className="grid grid-cols-2 gap-3">
          <a
            href={toTelHref(activeJob.customerPhone)}
            className="min-h-[52px] px-4 py-3 rounded-2xl bento-tile hover:bg-zinc-950/5 dark:hover:bg-white/10 text-zinc-950 dark:text-slate-100 font-bold text-sm flex items-center justify-center gap-2 transition-colors"
          >
            <Phone className="w-5 h-5 text-emerald-600 dark:text-emerald-400" />
            <span>{lang === 'ur' ? 'کسٹمر کو کال کریں' : 'Call Customer'}</span>
          </a>

          <a
            href={customerWaUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="min-h-[52px] px-4 py-3 rounded-2xl bento-tile hover:bg-zinc-950/5 dark:hover:bg-white/10 text-zinc-950 dark:text-slate-100 font-bold text-sm flex items-center justify-center gap-2 transition-colors"
          >
            <MessageCircle className="w-5 h-5 text-emerald-600 dark:text-emerald-400" />
            <span>{lang === 'ur' ? 'واٹس ایپ میسج' : 'WhatsApp'}</span>
          </a>
        </div>

        {/* 4-Digit Doorstep Job-Start PIN Verification */}
        {activeJob.status !== 'completed' && (
          <div className="rounded-2xl bento-tile p-4 space-y-3">
            <div className="flex items-center justify-between gap-2">
              <p className="text-xs font-extrabold uppercase tracking-wider text-zinc-700 dark:text-slate-300 inline-flex items-center gap-1.5">
                {activeJob.pinVerifiedAt ? (
                  <ShieldCheck className="w-4 h-4 text-emerald-500" />
                ) : (
                  <KeyRound className="w-4 h-4 text-amber-500" />
                )}
                <span>
                  {lang === 'ur'
                    ? 'کسٹمر کا 4 ہندسوں والا اسٹارٹ پن'
                    : 'Customer Job-Start PIN Verification'}
                </span>
              </p>
              {activeJob.pinVerifiedAt && (
                <span className="px-2.5 py-1 rounded-full bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 text-[11px] font-bold">
                  PIN Verified
                </span>
              )}
            </div>

            {activeJob.pinVerifiedAt ? (
              <p className="text-xs text-emerald-700 dark:text-emerald-300 font-medium">
                Doorstep identity confirmed. Complete the work and collect cash directly.
              </p>
            ) : (
              <form
                onSubmit={async (e) => {
                  e.preventDefault();
                  if (!/^\d{4}$/.test(pinInput.trim())) {
                    setPinStatus({ ok: false, error: 'Enter the exact 4-digit PIN from the customer.' });
                    return;
                  }
                  setPinSubmitting(true);
                  const res = await marketplaceStore.verifyJobStartPinAsync(
                    activeJob.id,
                    pinInput.trim()
                  );
                  setPinSubmitting(false);
                  setPinStatus(res);
                  if (res.ok) setPinInput('');
                }}
                className="flex flex-col sm:flex-row gap-2"
              >
                <input
                  type="text"
                  inputMode="numeric"
                  maxLength={4}
                  value={pinInput}
                  onChange={(e) => setPinInput(e.target.value.replace(/\D/g, '').slice(0, 4))}
                  placeholder="Enter 4-digit PIN"
                  className="flex-1 min-h-[44px] rounded-xl bento-tile px-3.5 text-sm font-mono-num tracking-[0.25em] text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-emerald-500/50"
                />
                <button
                  type="submit"
                  disabled={pinSubmitting}
                  className="min-h-[44px] px-4 rounded-xl bg-emerald-600 hover:bg-emerald-500 disabled:opacity-60 text-white text-xs font-extrabold cursor-pointer"
                >
                  {pinSubmitting ? 'Verifying...' : 'Verify Start PIN'}
                </button>
              </form>
            )}

            {pinStatus?.error && (
              <p role="alert" className="text-xs font-semibold text-rose-600 dark:text-rose-400">
                {pinStatus.error}
              </p>
            )}
          </div>
        )}

        {/* Worker In-App Safety / Issue Report */}
        <div className="rounded-2xl bento-tile p-4 space-y-2.5">
          <div className="flex items-center justify-between gap-2">
            <span className="text-xs font-bold text-rose-700 dark:text-rose-400 inline-flex items-center gap-1.5">
              <AlertTriangle className="w-4 h-4" />
              <span>Need Fleetroom Help / Dispute?</span>
            </span>
            {!showSosForm && (
              <button
                type="button"
                onClick={() => setShowSosForm(true)}
                className="px-3 py-1.5 rounded-xl bg-rose-600 hover:bg-rose-500 text-white text-xs font-bold cursor-pointer"
              >
                Report Issue / SOS
              </button>
            )}
          </div>
          {sosSentId && (
            <p className="text-xs font-semibold text-emerald-700 dark:text-emerald-300">
              Ticket #{sosSentId.slice(0, 8)} sent to Ops Command.
            </p>
          )}
          {showSosForm && (
            <form
              onSubmit={async (e) => {
                e.preventDefault();
                if (!sosText.trim()) return;
                const created = await marketplaceStore.submitSupportTicketAsync({
                  jobId: activeJob.id,
                  category: 'sos',
                  priority: 'high',
                  subject: `Worker alert on ${activeJob.titleEn}`,
                  description: sosText.trim(),
                });
                setSosSentId(created.id);
                setSosText('');
                setShowSosForm(false);
              }}
              className="space-y-2"
            >
              <textarea
                rows={2}
                required
                value={sosText}
                onChange={(e) => setSosText(e.target.value)}
                placeholder="Customer unreachable, address mismatch, or safety concern..."
                className="w-full rounded-xl bento-tile px-3 py-2 text-xs text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-rose-500/40"
              />
              <div className="flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setShowSosForm(false)}
                  className="px-3 py-1.5 rounded-xl bento-tile text-xs font-semibold text-zinc-700 dark:text-slate-300 cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="px-3.5 py-1.5 rounded-xl bg-rose-600 hover:bg-rose-500 text-white text-xs font-bold cursor-pointer"
                >
                  Send Alert
                </button>
              </div>
            </form>
          )}
        </div>

        {activeJob.status === 'completed' || cashCollectedBanner ? (
          <div className="rounded-2xl bg-emerald-500/15 border border-emerald-500/40 p-5 flex items-center gap-3 text-emerald-900 dark:text-emerald-200">
            <CheckCircle2 className="w-7 h-7 text-emerald-600 dark:text-emerald-400 shrink-0" />
            <div>
              <p className="text-base font-extrabold">
                {lang === 'ur'
                  ? `${formatPkr(cashAmount)} کیش وصول ہو گیا — 100% آپ کا!`
                  : `Completed — ${formatPkr(cashAmount)} Cash Collected (100% Yours)`}
              </p>
              <p className="text-xs text-emerald-800/80 dark:text-emerald-300/80 mt-0.5">
                Zero commission deducted thanks to your UstadPlace Pass.
              </p>
            </div>
          </div>
        ) : (
          <button
            type="button"
            onClick={() => {
              marketplaceStore.markJobCompletedByWorker(activeJob.id);
              setCashCollectedBanner(true);
            }}
            className="w-full min-h-[56px] px-5 py-3.5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-base flex items-center justify-center gap-2.5 shadow-lg cursor-pointer"
          >
            <Banknote className="w-6 h-6" />
            <span>{copy.collectCash}</span>
          </button>
        )}
      </div>
    </div>
  );
}
