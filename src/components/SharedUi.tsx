import React, { useEffect, useState } from 'react';
import {
  Droplets,
  Hammer,
  Moon,
  Paintbrush,
  ShieldCheck,
  Sparkles,
  Star,
  Sun,
  SunMoon,
  Wind,
  Wrench,
  Zap,
} from 'lucide-react';
import type { Language, Review, TradeCategory, WorkerProfile } from '../types';
import { TRADES } from '../lib/i18n';
import { useResolvedMediaUrl } from '../lib/storage';
import type { ResolvedTheme, ThemePreference } from '../lib/theme';

export function TradeIcon({
  trade,
  className = 'w-4 h-4',
}: {
  trade: TradeCategory;
  className?: string;
}) {
  switch (trade) {
    case 'plumber':
      return <Wrench className={className} />;
    case 'sanitary':
      return <Droplets className={className} />;
    case 'carpenter':
      return <Hammer className={className} />;
    case 'electrician':
      return <Zap className={className} />;
    case 'ac_tech':
      return <Wind className={className} />;
    case 'painter':
      return <Paintbrush className={className} />;
    default:
      return <Sparkles className={className} />;
  }
}

export function WorkerAvatar({
  worker,
  size = 'md',
  showOnlineRing = false,
}: {
  worker: Pick<WorkerProfile, 'fullName' | 'trade' | 'avatarUrl' | 'isOnline'>;
  size?: 'sm' | 'md' | 'lg' | 'xl';
  showOnlineRing?: boolean;
}) {
  const [imgError, setImgError] = useState(false);
  const { url: resolvedAvatar } = useResolvedMediaUrl(worker.avatarUrl);
  useEffect(() => {
    setImgError(false);
  }, [resolvedAvatar]);
  const sizeClass =
    size === 'sm'
      ? 'w-10 h-10 text-xs rounded-xl'
      : size === 'xl'
      ? 'w-20 h-20 text-xl rounded-2xl'
      : size === 'lg'
      ? 'w-16 h-16 text-lg rounded-2xl'
      : 'w-12 h-12 text-sm rounded-2xl';

  const initials = worker.fullName
    .replace(/^Ustad\s+/i, '')
    .split(' ')
    .map((part) => part[0])
    .join('')
    .slice(0, 2)
    .toUpperCase();

  const meta = TRADES[worker.trade];

  return (
    <div
      className={`relative shrink-0 overflow-hidden border bg-zinc-200/80 dark:bg-[#161F30] flex items-center justify-center ${
        showOnlineRing && worker.isOnline
          ? 'border-emerald-500 ring-2 ring-emerald-500/25'
          : 'border-zinc-900/10 dark:border-white/15'
      } ${sizeClass}`}
    >
      {resolvedAvatar && !imgError ? (
        <img
          src={resolvedAvatar}
          alt={worker.fullName}
          referrerPolicy="no-referrer"
          onError={() => setImgError(true)}
          className="w-full h-full object-cover"
        />
      ) : (
        <div
          className={`w-full h-full flex items-center justify-center font-bold tracking-tight ${meta.accentBg} ${meta.accentText}`}
        >
          {initials || 'UP'}
        </div>
      )}
    </div>
  );
}

export function VerifiedBadge({
  verified,
  lang,
}: {
  verified: boolean;
  lang: Language;
}) {
  if (!verified) {
    return (
      <span className="inline-flex items-center gap-1 text-xs font-semibold text-amber-700 dark:text-amber-400">
        {lang === 'ur' ? 'تصدیق زیر التوا' : 'KYC Pending'}
      </span>
    );
  }
  return (
    <span className="inline-flex items-center gap-1 text-xs font-semibold text-emerald-700 dark:text-emerald-400">
      <ShieldCheck className="w-3.5 h-3.5 shrink-0 text-emerald-600 dark:text-emerald-400" />
      <span>{lang === 'ur' ? 'شناختی کارڈ تصدیق شدہ' : 'CNIC Verified'}</span>
    </span>
  );
}

export function SafePhoto({
  src,
  alt,
  className = 'w-full h-full object-cover',
}: {
  src: string;
  alt: string;
  className?: string;
}) {
  const [failed, setFailed] = useState(false);
  const { url: resolvedUrl, resolving } = useResolvedMediaUrl(src);

  useEffect(() => {
    setFailed(false);
  }, [src, resolvedUrl]);

  if (resolving) {
    return (
      <div className="w-full h-full bg-zinc-200/70 dark:bg-slate-800/70 animate-pulse" />
    );
  }

  if (failed || !resolvedUrl) {
    return (
      <div className="w-full h-full bg-gradient-to-br from-zinc-200 to-zinc-300 dark:from-slate-800 dark:to-slate-900 flex flex-col items-center justify-center text-zinc-600 dark:text-slate-400 text-xs p-3 text-center">
        <Wrench className="w-5 h-5 mb-1 opacity-60" />
        <span>{alt}</span>
      </div>
    );
  }

  return (
    <img
      src={resolvedUrl}
      alt={alt}
      referrerPolicy="no-referrer"
      onError={() => setFailed(true)}
      className={className}
    />
  );
}

export function ThemeModeToggle({
  preference,
  resolved,
  onCycle,
  compact = false,
}: {
  preference: ThemePreference;
  resolved: ResolvedTheme;
  onCycle: () => void;
  compact?: boolean;
}) {
  const label =
    preference === 'auto'
      ? 'Auto'
      : preference === 'daylight'
      ? 'Daylight'
      : 'Obsidian';

  const Icon =
    preference === 'auto'
      ? SunMoon
      : resolved === 'daylight'
      ? Sun
      : Moon;

  return (
    <button
      type="button"
      onClick={onCycle}
      aria-label={`Switch theme mode (current: ${label} Glass)`}
      title={`Theme: ${label} Glass (click to switch Daylight / Obsidian / Auto)`}
      className="min-h-[40px] min-w-[40px] px-3 py-1.5 rounded-full liquid-glass hover:scale-[1.02] active:scale-[0.97] text-xs font-semibold text-zinc-900 dark:text-slate-100 inline-flex items-center justify-center gap-1.5 transition-all whitespace-nowrap shrink-0 cursor-pointer"
    >
      <Icon
        className={`w-4 h-4 shrink-0 ${
          resolved === 'daylight'
            ? 'text-amber-500'
            : 'text-emerald-400'
        }`}
      />
      {!compact && <span>{label}</span>}
    </button>
  );
}

export function WorkerReviewsList({
  reviews,
  lang,
  emptyText,
  maxItems = 5,
}: {
  reviews: Review[];
  lang: Language;
  emptyText?: string;
  maxItems?: number;
}) {
  if (reviews.length === 0) {
    return (
      <div className="bento-tile rounded-2xl px-3.5 py-3 text-xs text-zinc-500 dark:text-slate-400">
        {emptyText ??
          (lang === 'ur'
            ? 'ابھی تک کوئی کسٹمر ریویو موجود نہیں ہے۔'
            : 'No written customer reviews yet.')}
      </div>
    );
  }

  return (
    <div className="space-y-2">
      {reviews.slice(0, maxItems).map((rev) => {
        const formattedDate = new Date(rev.createdAt).toLocaleDateString(
          'en-PK',
          { day: 'numeric', month: 'short' }
        );
        return (
          <div
            key={rev.id}
            className="bento-tile rounded-2xl px-3.5 py-2.5 space-y-1.5"
          >
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2 min-w-0">
                <span className="text-xs font-bold text-zinc-900 dark:text-slate-100 truncate">
                  {rev.customerName || 'Verified Customer'}
                </span>
                <span className="text-[11px] font-mono-num text-zinc-400 dark:text-slate-500 shrink-0">
                  {formattedDate}
                </span>
              </div>
              <div
                className="flex items-center gap-0.5 shrink-0"
                aria-label={`${rev.rating} out of 5 stars`}
              >
                {[1, 2, 3, 4, 5].map((star) => (
                  <Star
                    key={star}
                    className={`w-3.5 h-3.5 ${
                      star <= rev.rating
                        ? 'text-amber-500 fill-amber-500'
                        : 'text-zinc-300 dark:text-slate-700'
                    }`}
                  />
                ))}
              </div>
            </div>

            {rev.tags.length > 0 && (
              <div className="flex flex-wrap gap-1">
                {rev.tags.map((tg) => (
                  <span
                    key={tg}
                    className="px-2 py-0.5 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-300 text-[10px] font-bold"
                  >
                    {tg}
                  </span>
                ))}
              </div>
            )}

            {rev.comment && (
              <p className="text-xs text-zinc-700 dark:text-slate-300 leading-relaxed">
                “{rev.comment}”
              </p>
            )}
          </div>
        );
      })}
    </div>
  );
}
