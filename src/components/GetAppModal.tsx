import React, { useEffect, useState } from 'react';
import QRCode from 'qrcode';
import {
  Check,
  Copy,
  Download,
  QrCode,
  Share2,
  Smartphone,
  Sparkles,
  X,
} from 'lucide-react';
import { usePwaInstall } from '../lib/pwa';
import { useMarketplaceStore } from '../lib/store';

interface GetAppModalProps {
  isOpen: boolean;
  onClose: () => void;
}

export function GetAppModal({ isOpen, onClose }: GetAppModalProps) {
  const state = useMarketplaceStore();
  const lang = state.language;
  const { canPromptNativeInstall, isInstalled, isIos, triggerInstall } =
    usePwaInstall();

  const [qrDataUrl, setQrDataUrl] = useState<string>('');
  const [copiedUrl, setCopiedUrl] = useState(false);
  const [installNotice, setInstallNotice] = useState<string | null>(null);

  const appUrl =
    typeof window !== 'undefined' ? window.location.origin : 'https://ustadplace.pk';

  useEffect(() => {
    if (!isOpen) return;
    let active = true;
    void QRCode.toDataURL(appUrl, {
      width: 240,
      margin: 1,
      color: { dark: '#09090B', light: '#FFFFFF' },
    })
      .then((url) => {
        if (active) setQrDataUrl(url);
      })
      .catch(() => undefined);

    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKeyDown);
    return () => {
      active = false;
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [isOpen, appUrl, onClose]);

  if (!isOpen) return null;

  const handleInstallClick = async () => {
    setInstallNotice(null);
    const outcome = await triggerInstall();
    if (outcome === 'accepted') {
      setInstallNotice(
        lang === 'ur'
          ? 'استاد پلیس ایپ آپ کے فون پر انسٹال ہو گئی!'
          : 'UstadPlace app installed on your device!'
      );
    } else if (outcome === 'unavailable') {
      setInstallNotice(
        isIos
          ? lang === 'ur'
            ? 'آئی فون پر Share بٹن دبائیں اور "Add to Home Screen" منتخب کریں۔'
            : 'On iPhone/iPad Safari, tap the Share button and select "Add to Home Screen".'
          : lang === 'ur'
            ? 'براؤزر مینو (⋮) کھول کر "Install app" یا "Add to Home screen" دبائیں۔'
            : 'Open your browser menu (⋮) and tap "Install app" or "Add to Home screen".'
      );
    }
  };

  const handleCopyUrl = async () => {
    try {
      await navigator.clipboard.writeText(appUrl);
      setCopiedUrl(true);
      window.setTimeout(() => setCopiedUrl(false), 2000);
    } catch {
      // ignore clipboard restriction
    }
  };

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Install UstadPlace Mobile App"
      className="fixed inset-0 z-[700] bg-zinc-950/65 backdrop-blur-md flex items-end sm:items-center justify-center p-3 sm:p-5"
    >
      <div className="w-full max-w-lg max-h-[90dvh] overflow-y-auto rounded-[32px] liquid-glass-strong p-6 space-y-5">
        <div className="flex items-start justify-between gap-3">
          <div>
            <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full bg-rose-500/15 text-rose-700 dark:text-rose-300 text-[11px] font-extrabold uppercase tracking-wider">
              <Sparkles className="w-3 h-3" />
              <span>PWA · Android &amp; iOS Ready</span>
            </span>
            <h2 className="text-xl font-extrabold text-zinc-950 dark:text-white mt-1.5">
              {lang === 'ur'
                ? 'استاد پلیس ایپ انسٹال کریں'
                : 'Get the UstadPlace App'}
            </h2>
            <p className="text-xs text-zinc-600 dark:text-slate-400 mt-0.5">
              {lang === 'ur'
                ? 'ہوم اسکرین پر انسٹال کریں — تیز ریڈار، لائیو GPS اور فوری رنگ الرٹس۔'
                : 'Install to your home screen for instant radar, live GPS tracking, and auto-ring alerts.'}
            </p>
          </div>
          <button
            type="button"
            aria-label="Close install app modal"
            onClick={onClose}
            className="min-w-[44px] min-h-[44px] rounded-full bento-tile text-zinc-700 dark:text-slate-300 flex items-center justify-center cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Yango-style Scan QR Card */}
        <div className="rounded-[28px] bg-gradient-to-br from-rose-600 via-rose-600 to-amber-600 text-white p-5 flex flex-col sm:flex-row items-center gap-4 shadow-xl">
          <div className="bg-white p-2.5 rounded-2xl shrink-0 shadow-md">
            {qrDataUrl ? (
              <img
                src={qrDataUrl}
                alt="QR code to open UstadPlace on mobile"
                className="w-32 h-32 block"
              />
            ) : (
              <div className="w-32 h-32 flex items-center justify-center text-zinc-400">
                <QrCode className="w-12 h-12" />
              </div>
            )}
          </div>
          <div className="space-y-2 text-center sm:text-left min-w-0">
            <p className="text-xs font-extrabold uppercase tracking-wider text-white/85">
              {lang === 'ur' ? 'فون سے کیو آر اسکین کریں' : 'Scan with phone camera'}
            </p>
            <p className="text-base font-extrabold leading-snug">
              {lang === 'ur'
                ? 'موبائل کیمرے سے اسکین کریں اور ایپ کھولیں'
                : 'Open UstadPlace on your phone & tap Install'}
            </p>
            <button
              type="button"
              onClick={() => void handleCopyUrl()}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full bg-white/20 hover:bg-white/30 text-xs font-bold cursor-pointer transition-colors"
            >
              {copiedUrl ? (
                <>
                  <Check className="w-3.5 h-3.5" />
                  <span>Link Copied</span>
                </>
              ) : (
                <>
                  <Copy className="w-3.5 h-3.5" />
                  <span className="truncate max-w-[180px]">{appUrl}</span>
                </>
              )}
            </button>
          </div>
        </div>

        {/* Native 1-Tap Install CTA or Status */}
        {isInstalled ? (
          <div className="rounded-2xl bg-emerald-500/15 border border-emerald-500/35 px-4 py-3 text-xs font-bold text-emerald-800 dark:text-emerald-200 flex items-center gap-2">
            <Check className="w-4 h-4 text-emerald-500 shrink-0" />
            <span>
              {lang === 'ur'
                ? 'استاد پلیس ایپ پہلے سے انسٹال موڈ میں چل رہی ہے۔'
                : 'UstadPlace is already running in installed app mode!'}
            </span>
          </div>
        ) : (
          <button
            type="button"
            onClick={() => void handleInstallClick()}
            className="w-full min-h-[50px] px-5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm flex items-center justify-center gap-2 shadow-lg cursor-pointer transition-colors"
          >
            <Download className="w-4 h-4" />
            <span>
              {canPromptNativeInstall
                ? lang === 'ur'
                  ? 'ابھی ایپ انسٹال کریں'
                  : 'Install UstadPlace App Now'
                : lang === 'ur'
                  ? 'ایپ انسٹال کرنے کا طریقہ دیکھیں'
                  : 'Install / Add to Home Screen'}
            </span>
          </button>
        )}

        {installNotice && (
          <p
            role="status"
            className="rounded-2xl bg-amber-500/12 border border-amber-500/35 px-4 py-2.5 text-xs font-semibold text-amber-900 dark:text-amber-200"
          >
            {installNotice}
          </p>
        )}

        {/* Quick Android & iOS Install Guide */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
          <div className="bento-tile rounded-2xl p-3.5 space-y-1">
            <p className="font-extrabold text-zinc-950 dark:text-white inline-flex items-center gap-1.5">
              <Smartphone className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
              <span>Android (Chrome / Edge)</span>
            </p>
            <p className="text-zinc-600 dark:text-slate-400 leading-relaxed">
              Tap browser menu (⋮) → <strong>Install app</strong> or{' '}
              <strong>Add to Home screen</strong>.
            </p>
          </div>
          <div className="bento-tile rounded-2xl p-3.5 space-y-1">
            <p className="font-extrabold text-zinc-950 dark:text-white inline-flex items-center gap-1.5">
              <Share2 className="w-4 h-4 text-rose-500" />
              <span>iPhone / iPad (Safari)</span>
            </p>
            <p className="text-zinc-600 dark:text-slate-400 leading-relaxed">
              Tap <strong>Share</strong> at the bottom →{' '}
              <strong>Add to Home Screen</strong>.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
