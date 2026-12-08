import React from 'react';
import { motion } from 'motion/react';
import {
  ChevronRight,
  Clock,
  MessageCircle,
  Navigation,
  Phone,
  ShieldCheck,
} from 'lucide-react';
import type { JobBid, JobRequest, Language, WorkerProfile } from '../types';
import {
  buildDirectWhatsAppUrl,
  formatPkr,
  haversineDistanceKm,
  toTelHref,
} from '../lib/domain';
import { getNeighborhoodById } from '../lib/i18n';
import { isSupabaseConfigured } from '../lib/supabase';
import {
  computeLiveApproachMetrics,
  estimateKarachiEtaMinutes,
} from '../lib/theme';
import { WorkerAvatar } from './SharedUi';

interface LiveActivityPillProps {
  job: JobRequest;
  worker: WorkerProfile;
  acceptedBid?: JobBid;
  lang: Language;
  onOpenActiveJob: (jobId: string) => void;
  className?: string;
}

export function LiveActivityPill({
  job,
  worker,
  acceptedBid,
  lang,
  onOpenActiveJob,
  className = '',
}: LiveActivityPillProps) {
  const area = getNeighborhoodById(job.neighborhoodId);
  const totalDistanceKm = haversineDistanceKm(
    job.lat,
    job.lng,
    worker.lat,
    worker.lng
  );
  const initialEta = acceptedBid?.etaMinutes ?? 15;
  const progressPct = job.workerProgressPct ?? 25;

  const approach = isSupabaseConfigured()
    ? {
        remainingKm: totalDistanceKm,
        remainingEtaMinutes:
          progressPct >= 100 ? 0 : estimateKarachiEtaMinutes(totalDistanceKm),
        arrived: progressPct >= 100 || totalDistanceKm <= 0.08,
        progressPct:
          progressPct >= 100 || totalDistanceKm <= 0.08
            ? 100
            : Math.max(
                progressPct,
                Math.min(95, Math.round((1 - Math.min(totalDistanceKm, 12) / 12) * 100))
              ),
      }
    : computeLiveApproachMetrics(totalDistanceKm, initialEta, progressPct);

  const agreedAmount =
    acceptedBid?.amountPkr ?? job.offerPricePkr ?? worker.startingRatePkr;

  const directWaUrl = buildDirectWhatsAppUrl(
    worker.phone,
    `Assalam-o-Alaikum ${worker.fullName}, tracking your arrival via UstadPlace (${formatPkr(
      agreedAmount
    )}) in ${area.nameEn}.`
  );

  return (
    <motion.div
      data-testid="live-activity-pill"
      initial={{ opacity: 0, y: -18, scale: 0.96 }}
      animate={{ opacity: 1, y: 0, scale: 1 }}
      exit={{ opacity: 0, y: -14, scale: 0.96 }}
      transition={{ type: 'spring', stiffness: 420, damping: 32 }}
      className={`pointer-events-auto w-full max-w-xl rounded-[28px] liquid-glass-strong p-2.5 sm:px-3.5 sm:py-2.5 ${className}`}
    >
      <div className="flex items-center justify-between gap-2.5">
        {/* Tap area to jump straight into Active Job screen */}
        <button
          type="button"
          onClick={() => onOpenActiveJob(job.id)}
          className="flex items-center gap-3 min-w-0 flex-1 text-left rounded-2xl p-1 -m-1 hover:bg-zinc-950/5 dark:hover:bg-white/5 transition-colors cursor-pointer"
        >
          <WorkerAvatar worker={worker} size="sm" showOnlineRing />
          <div className="min-w-0 flex-1">
            <div className="flex items-center gap-1.5">
              <span className="text-xs sm:text-sm font-bold text-zinc-950 dark:text-white truncate">
                {lang === 'ur' ? worker.fullNameUr : worker.fullName}
              </span>
              {worker.kycStatus === 'verified' && (
                <ShieldCheck
                  className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400 shrink-0"
                  aria-label="CNIC Verified"
                />
              )}
              <ChevronRight className="w-3.5 h-3.5 text-zinc-400 dark:text-slate-500 shrink-0 hidden sm:inline" />
            </div>

            <div className="flex items-center gap-2 text-[11px] sm:text-xs font-mono-num mt-0.5">
              <span className="inline-flex items-center gap-1 font-bold text-emerald-700 dark:text-emerald-400">
                <Navigation className="w-3 h-3 shrink-0" />
                {approach.arrived
                  ? lang === 'ur'
                    ? 'پہنچ چکے ہیں'
                    : 'Arrived'
                  : `${approach.remainingKm} km`}
              </span>
              <span aria-hidden="true" className="text-zinc-400 dark:text-slate-600">
                ·
              </span>
              <span className="inline-flex items-center gap-1 font-bold text-amber-700 dark:text-amber-400">
                <Clock className="w-3 h-3 shrink-0" />
                {approach.arrived
                  ? '0 min'
                  : `${approach.remainingEtaMinutes} min ETA`}
              </span>
              <span
                aria-hidden="true"
                className="hidden sm:inline text-zinc-400 dark:text-slate-600"
              >
                ·
              </span>
              <span className="hidden sm:inline font-semibold text-zinc-600 dark:text-slate-300">
                {formatPkr(agreedAmount)}
              </span>
            </div>
          </div>
        </button>

        {/* Instant 1-Tap Call & WhatsApp Buttons */}
        <div className="flex items-center gap-1.5 shrink-0">
          <a
            href={toTelHref(worker.phone)}
            aria-label={`Call ${worker.fullName}`}
            className="min-h-[44px] min-w-[44px] px-3 rounded-full bg-emerald-500 hover:bg-emerald-400 active:scale-95 text-[#05140E] font-bold text-xs inline-flex items-center justify-center gap-1.5 shadow-md shadow-emerald-500/25 transition-transform"
          >
            <Phone className="w-4 h-4 shrink-0" />
            <span className="hidden sm:inline">
              {lang === 'ur' ? 'کال' : 'Call'}
            </span>
          </a>

          <a
            href={directWaUrl}
            target="_blank"
            rel="noopener noreferrer"
            aria-label={`WhatsApp ${worker.fullName}`}
            className="min-h-[44px] min-w-[44px] px-3 rounded-full bg-[#09090B] hover:bg-zinc-800 dark:bg-white/12 dark:hover:bg-white/20 active:scale-95 text-white font-bold text-xs inline-flex items-center justify-center gap-1.5 transition-transform"
          >
            <MessageCircle className="w-4 h-4 text-emerald-400 shrink-0" />
            <span className="hidden sm:inline">WhatsApp</span>
          </a>
        </div>
      </div>

      {/* Slim Emerald Approach Progress Track */}
      <div className="mt-2 h-1.5 w-full rounded-full bg-zinc-950/10 dark:bg-white/10 overflow-hidden">
        <motion.div
          className="h-full rounded-full bg-gradient-to-r from-emerald-500 to-emerald-400"
          initial={{ width: 0 }}
          animate={{ width: `${approach.progressPct}%` }}
          transition={{ type: 'spring', stiffness: 180, damping: 24 }}
        />
      </div>
    </motion.div>
  );
}
