import React, { useState } from 'react';
import { toast } from 'sonner';
import { Drawer } from 'vaul';
import {
  AlertCircle,
  ArrowLeft,
  Check,
  Clock,
  Copy,
  CreditCard,
  Loader2,
  ShieldCheck,
  Smartphone,
  Upload,
  X,
} from 'lucide-react';
import {
  formatPkr,
  getPassDaysRemaining,
  validatePakistaniPhone,
} from '../lib/domain';
import { t } from '../lib/i18n';
import { validateAndUploadImage } from '../lib/storage';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import { isSupabaseConfigured } from '../lib/supabase';
import { isUuid } from '../lib/supabaseMarketplace';
import { SafePhoto } from './SharedUi';

interface WorkerPassWalletProps {
  onBack: () => void;
}

interface PassPlan {
  id: 'weekly' | 'monthly';
  days: 7 | 30;
  pricePkr: number;
  titleEn: string;
  titleUr: string;
  subtitleEn: string;
  subtitleUr: string;
}

const PASS_RECEIVING_ACCOUNT = {
  provider: 'NayaPay' as const,
  accountTitle: 'Danish Hussain',
  accountNumber: '03362377416',
};

const PASS_PLANS: PassPlan[] = [
  {
    id: 'weekly',
    days: 7,
    pricePkr: 499,
    titleEn: '7-Day Unlimited Pass',
    titleUr: '7 دن کا ان لمیٹڈ پاس',
    subtitleEn: 'Bid on unlimited Karachi jobs for 7 days · Keep 100% of cash',
    subtitleUr: '7 دن تک لامحدود کاموں پر بولیاں لگائیں · 100% کیش آپ کا',
  },
  {
    id: 'monthly',
    days: 30,
    pricePkr: 1499,
    titleEn: '30-Day Pro Pass',
    titleUr: '30 دن کا پرو پاس',
    subtitleEn: 'Best value for full-time ustads · Priority radar pin placement',
    subtitleUr: 'فل ٹائم استادوں کے لیے بہترین بچت · ریڈار پر ترجیحی پِن',
  },
];

export function WorkerPassWallet({ onBack }: WorkerPassWalletProps) {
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

  const daysLeft = worker ? getPassDaysRemaining(worker.passExpiresAt) : 0;
  const expiryDate = worker
    ? new Date(worker.passExpiresAt).toLocaleDateString('en-PK', {
        day: 'numeric',
        month: 'short',
        year: 'numeric',
      })
    : '';

  const [selectedPlan, setSelectedPlan] = useState<PassPlan | null>(null);
  const provider = PASS_RECEIVING_ACCOUNT.provider;
  const [copiedAccount, setCopiedAccount] = useState(false);
  const [walletPhone, setWalletPhone] = useState(worker?.phone || '');
  const [referenceCode, setReferenceCode] = useState('');
  const [proofUrl, setProofUrl] = useState('');
  const [proofUploading, setProofUploading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleCopyAccountNumber = async () => {
    try {
      await navigator.clipboard.writeText(PASS_RECEIVING_ACCOUNT.accountNumber);
      setCopiedAccount(true);
      toast.success(`Copied ${PASS_RECEIVING_ACCOUNT.accountNumber}`);
      window.setTimeout(() => setCopiedAccount(false), 2000);
    } catch {
      // Clipboard API may be blocked in insecure contexts
    }
  };

  const handleUploadProof = async (e: React.ChangeEvent<HTMLInputElement>) => {
    setError(null);
    const file = e.target.files?.[0];
    e.target.value = '';
    if (!file) return;
    setProofUploading(true);
    const res = await validateAndUploadImage({
      file,
      bucket: 'kyc-documents',
      userId: state.authUser?.id,
      maxSizeMb: 8,
    });
    setProofUploading(false);
    if (!res.ok) {
      setError(res.error || 'Could not upload payment screenshot.');
      return;
    }
    if (res.ref) {
      setProofUrl(res.ref);
    }
  };

  if (!worker || (isLiveWorkerSession && worker.kycStatus !== 'verified')) {
    return (
      <div className="max-w-2xl mx-auto space-y-5">
        <button
          type="button"
          onClick={onBack}
          className="inline-flex items-center gap-2 text-sm font-semibold text-zinc-700 dark:text-slate-300 cursor-pointer"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>Back to Technician Onboarding</span>
        </button>
        <div className="liquid-glass-strong rounded-[28px] p-8 text-center space-y-3">
          <h2 className="text-xl font-extrabold text-zinc-950 dark:text-white">
            Complete CNIC Verification First
          </h2>
          <p className="text-sm text-zinc-600 dark:text-slate-400">
            Your Zero-Commission Pass Wallet unlocks once your technician profile &amp; CNIC verification is approved (with a free 30-day trial included).
          </p>
        </div>
      </div>
    );
  }

  const workerTransactions = (state.passTransactions ?? []).filter(
    (tx) => tx.workerId === worker.id
  );

  const handleCheckout = (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    if (!selectedPlan) return;

    if (!validatePakistaniPhone(walletPhone)) {
      setError(
        lang === 'ur'
          ? 'درست پاکستانی موبائل نمبر درج کریں (مثال: 0300-1234567)'
          : 'Enter a valid Pakistani mobile wallet number (e.g. 0300-1234567).'
      );
      return;
    }

    if (!referenceCode.trim() && !proofUrl) {
      setError(
        lang === 'ur'
          ? 'ادائیگی کی TID یا اسکرین شاٹ اپ لوڈ کریں۔'
          : 'Enter your transaction ID (TID) or upload a payment screenshot.'
      );
      return;
    }

    const txRef = referenceCode.trim() || `NP-${Date.now().toString().slice(-6)}`;
    marketplaceStore.purchaseWorkerPass(worker.id, selectedPlan.days, {
      provider,
      walletPhone,
      referenceCode: txRef,
      proofUrl: proofUrl || undefined,
    });
    toast.success(
      isSupabaseConfigured()
        ? lang === 'ur'
          ? `${provider} ٹرانزیکشن (${txRef}) جمع ہو گئی ہے — ایڈمن کی تصدیق کے بعد +${selectedPlan.days} دن شامل ہو جائیں گے۔`
          : `${provider} payment reference (${txRef}) submitted! Admin Ops will verify and credit +${selectedPlan.days} days shortly.`
        : lang === 'ur'
          ? `${provider} ادائیگی مکمل! آپ کا پاس +${selectedPlan.days} دن کے لیے بڑھا دیا گیا ہے۔`
          : `${provider} payment verified! Extended ${worker.fullName}'s Zero-Commission Pass by +${selectedPlan.days} days.`
    );
    setReferenceCode('');
    setProofUrl('');
    setSelectedPlan(null);
  };

  return (
    <div className="max-w-3xl mx-auto space-y-6">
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
            {copy.passWallet}
          </h1>
          <p className="text-xs text-zinc-600 dark:text-slate-400">
            {lang === 'ur'
              ? 'ہم کمیشن نہیں کاٹتے — صرف سادہ فلیٹ پاس اور پوری کمائی آپ کی'
              : 'Technicians keep 100% of customer cash — zero per-job commission'}
          </p>
        </div>
      </div>

      {/* Current Pass Status Bento Card */}
      <div className="liquid-glass-strong rounded-[32px] border-emerald-500/35 p-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div className="space-y-1">
          <p className="text-xs font-bold text-emerald-700 dark:text-emerald-400 inline-flex items-center gap-1.5">
            <ShieldCheck className="w-4 h-4" />
            <span>{copy.activePass}</span>
          </p>
          <p className="text-3xl font-extrabold font-mono-num text-zinc-950 dark:text-white">
            {daysLeft} {lang === 'ur' ? 'دن باقی' : 'Days Left'}
          </p>
          <p className="text-xs text-zinc-600 dark:text-slate-400">
            {worker.fullName} · Expires{' '}
            <span className="font-mono-num font-semibold text-zinc-900 dark:text-slate-200">
              {expiryDate}
            </span>
          </p>
        </div>

        <div className="bento-tile rounded-2xl px-5 py-3 text-center">
          <p className="text-xs font-medium text-zinc-500 dark:text-slate-400">
            {lang === 'ur' ? 'کمیشن ریٹ' : 'Platform Cut'}
          </p>
          <p className="text-2xl font-extrabold font-mono-num text-emerald-700 dark:text-emerald-400">
            0%
          </p>
        </div>
      </div>

      {/* Pass Plans */}
      <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
        {PASS_PLANS.map((plan) => (
          <div
            key={plan.id}
            className={`liquid-glass-strong rounded-[28px] p-6 flex flex-col justify-between gap-5 ${
              plan.id === 'monthly' ? 'ring-2 ring-amber-500/50' : ''
            }`}
          >
            <div className="space-y-2">
              <div className="flex items-center justify-between">
                <h2 className="text-lg font-extrabold text-zinc-950 dark:text-white">
                  {lang === 'ur' ? plan.titleUr : plan.titleEn}
                </h2>
                {plan.id === 'monthly' && (
                  <span className="text-xs font-extrabold text-amber-700 dark:text-amber-400">
                    Save 25%
                  </span>
                )}
              </div>
              <p className="text-3xl font-extrabold font-mono-num text-amber-600 dark:text-amber-400">
                {formatPkr(plan.pricePkr)}
              </p>
              <p className="text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
                {lang === 'ur' ? plan.subtitleUr : plan.subtitleEn}
              </p>
            </div>

            <button
              type="button"
              onClick={() => {
                setSelectedPlan(plan);
                setError(null);
              }}
              className={`w-full min-h-[48px] rounded-2xl font-extrabold text-sm flex items-center justify-center gap-2 transition-colors cursor-pointer ${
                plan.id === 'monthly'
                  ? 'bg-amber-500 hover:bg-amber-400 text-[#181002]'
                  : 'bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E]'
              }`}
            >
              <CreditCard className="w-4 h-4" />
              <span>
                {lang === 'ur'
                  ? 'NayaPay سے ادائیگی کریں'
                  : 'Pay via NayaPay'}
              </span>
            </button>
          </div>
        ))}
      </div>

      {/* Pass Payment Ledger */}
      {workerTransactions.length > 0 && (
        <div className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
          <div className="flex items-center justify-between">
            <h3 className="text-sm font-extrabold text-zinc-950 dark:text-white inline-flex items-center gap-1.5">
              <Clock className="w-4 h-4 text-emerald-500" />
              <span>Pass Payment Ledger</span>
            </h3>
            <span className="text-xs font-mono-num text-zinc-500 dark:text-slate-400">
              {workerTransactions.length} entries
            </span>
          </div>
          <div className="space-y-2">
            {workerTransactions.slice(0, 5).map((tx) => (
              <div
                key={tx.id}
                className="bento-tile rounded-2xl px-4 py-3 flex items-center justify-between gap-3 text-xs"
              >
                <div className="flex items-center gap-3 min-w-0">
                  {tx.proofUrl && (
                    <div className="w-11 h-11 rounded-xl overflow-hidden border border-zinc-900/10 dark:border-white/10 shrink-0">
                      <SafePhoto
                        src={tx.proofUrl}
                        alt="Payment receipt"
                        className="w-full h-full object-cover"
                      />
                    </div>
                  )}
                  <div className="min-w-0">
                    <p className="font-bold text-zinc-900 dark:text-white truncate">
                      {tx.provider} · +{tx.planDays} Days ({formatPkr(tx.amountPkr)})
                    </p>
                    <p className="font-mono-num text-zinc-500 dark:text-slate-400 truncate">
                      Ref: {tx.referenceCode || tx.id.slice(0, 10)} · {tx.walletPhone}
                    </p>
                  </div>
                </div>
                <span
                  className={`px-2.5 py-1 rounded-full font-bold uppercase text-[10px] ${
                    tx.status === 'verified'
                      ? 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300'
                      : tx.status === 'rejected'
                        ? 'bg-rose-500/15 text-rose-700 dark:text-rose-300'
                        : 'bg-amber-500/15 text-amber-700 dark:text-amber-300'
                  }`}
                >
                  {tx.status}
                </span>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* NayaPay Checkout Vaul Drawer */}
      <Drawer.Root
        open={Boolean(selectedPlan)}
        onOpenChange={(open) => {
          if (!open) setSelectedPlan(null);
        }}
      >
        <Drawer.Portal>
          <Drawer.Overlay className="fixed inset-0 z-[595] bg-zinc-950/60 backdrop-blur-md" />
          <Drawer.Content
            aria-label="NayaPay Pass Checkout"
            className="fixed inset-x-0 bottom-0 z-[600] flex justify-center px-2 sm:px-6 pb-safe focus:outline-none"
          >
            {selectedPlan && (
              <form
                onSubmit={handleCheckout}
                className="w-full max-w-md max-h-[90dvh] overflow-y-auto no-scrollbar rounded-t-[32px] sm:mb-4 sm:rounded-[32px] liquid-glass-strong p-6 space-y-4"
              >
                <div className="pb-1 flex justify-center">
                  <Drawer.Handle className="w-12 h-1.5 rounded-full bg-zinc-400/50 dark:bg-white/25" />
                </div>
                <Drawer.Title className="sr-only">
                  NayaPay Pass Checkout
                </Drawer.Title>
                <Drawer.Description className="sr-only">
                  Send {formatPkr(selectedPlan.pricePkr)} to NayaPay and enter TID or screenshot.
                </Drawer.Description>
                <div className="flex items-start justify-between gap-3">
                  <div>
                    <p className="text-xs font-bold text-amber-700 dark:text-amber-400">
                      NayaPay Transfer
                    </p>
                    <h3 className="text-lg font-extrabold text-zinc-950 dark:text-white mt-0.5">
                      {selectedPlan.titleEn} ·{' '}
                      <span className="font-mono-num text-amber-600 dark:text-amber-400">
                        {formatPkr(selectedPlan.pricePkr)}
                      </span>
                    </h3>
                  </div>
                  <button
                    type="button"
                    aria-label="Close checkout modal"
                    onClick={() => setSelectedPlan(null)}
                    className="min-w-[44px] min-h-[44px] rounded-full bento-tile text-zinc-700 dark:text-slate-300 flex items-center justify-center cursor-pointer"
                  >
                    <X className="w-4 h-4" />
                  </button>
                </div>

                {/* Receiving NayaPay Account Details */}
                <div className="rounded-2xl bg-emerald-500/10 border border-emerald-500/35 p-4 space-y-2.5">
                  <div className="flex items-center justify-between gap-2">
                    <span className="inline-flex items-center gap-1.5 text-xs font-extrabold text-emerald-800 dark:text-emerald-300">
                      <Smartphone className="w-4 h-4" />
                      <span>
                        {lang === 'ur'
                          ? `${PASS_RECEIVING_ACCOUNT.provider} پر ${formatPkr(selectedPlan.pricePkr)} بھیجیں`
                          : `Send ${formatPkr(selectedPlan.pricePkr)} to ${PASS_RECEIVING_ACCOUNT.provider}`}
                      </span>
                    </span>
                    <span className="px-2 py-0.5 rounded-full bg-emerald-500/20 text-emerald-800 dark:text-emerald-200 text-[10px] font-extrabold uppercase">
                      {PASS_RECEIVING_ACCOUNT.provider}
                    </span>
                  </div>

                  <div className="flex items-center justify-between gap-3 rounded-xl bg-white/70 dark:bg-zinc-900/60 px-3.5 py-2.5 border border-emerald-500/20">
                    <div className="min-w-0">
                      <p className="text-xs font-bold text-zinc-700 dark:text-slate-300">
                        {PASS_RECEIVING_ACCOUNT.accountTitle}
                      </p>
                      <p className="text-base font-extrabold font-mono-num text-zinc-950 dark:text-white tracking-wide">
                        {PASS_RECEIVING_ACCOUNT.accountNumber}
                      </p>
                    </div>
                    <button
                      type="button"
                      onClick={() => void handleCopyAccountNumber()}
                      className="shrink-0 inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-bold cursor-pointer"
                    >
                      {copiedAccount ? (
                        <>
                          <Check className="w-3.5 h-3.5" />
                          <span>Copied</span>
                        </>
                      ) : (
                        <>
                          <Copy className="w-3.5 h-3.5" />
                          <span>Copy</span>
                        </>
                      )}
                    </button>
                  </div>

                  <p className="text-[11px] text-zinc-600 dark:text-slate-300 leading-relaxed">
                    {lang === 'ur'
                      ? `اوپر دیے گئے NayaPay نمبر (${PASS_RECEIVING_ACCOUNT.accountTitle}) پر رقم بھیجیں، پھر نیچے TID یا ادائیگی کا اسکرین شاٹ جمع کریں۔`
                      : `Transfer ${formatPkr(selectedPlan.pricePkr)} to ${PASS_RECEIVING_ACCOUNT.accountTitle} on NayaPay, then enter your TID or upload the receipt screenshot below.`}
                  </p>
                </div>

                <div>
                  <label
                    htmlFor="wallet-mobile-number"
                    className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
                  >
                    Your NayaPay / Mobile Number (+92 3XX-XXXXXXX)
                  </label>
                  <input
                    id="wallet-mobile-number"
                    type="tel"
                    value={walletPhone}
                    onChange={(e) => setWalletPhone(e.target.value)}
                    placeholder="+92 300-2849102"
                    className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-4 text-base font-mono-num text-zinc-950 dark:text-white"
                  />
                </div>

                <div>
                  <label
                    htmlFor="wallet-tx-ref"
                    className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
                  >
                    {provider} Transaction ID / TID
                  </label>
                  <input
                    id="wallet-tx-ref"
                    type="text"
                    value={referenceCode}
                    onChange={(e) => setReferenceCode(e.target.value)}
                    placeholder="e.g. NP-920418"
                    className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-4 text-sm font-mono-num text-zinc-950 dark:text-white"
                  />
                </div>

                <div>
                  <span className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5">
                    {lang === 'ur'
                      ? 'ادائیگی کا اسکرین شاٹ اپ لوڈ کریں'
                      : 'Upload Payment Screenshot (Receipt)'}
                  </span>
                  <label className="relative flex items-center justify-center gap-2.5 min-h-[84px] rounded-2xl border border-dashed border-zinc-400/70 dark:border-slate-700 hover:border-emerald-500 bento-tile overflow-hidden cursor-pointer px-4 py-2 transition-colors">
                    {proofUploading ? (
                      <>
                        <Loader2 className="w-4 h-4 text-emerald-500 animate-spin" />
                        <span className="text-xs font-semibold text-zinc-600 dark:text-slate-300">
                          Uploading screenshot...
                        </span>
                      </>
                    ) : proofUrl ? (
                      <div className="w-full flex items-center justify-between gap-3">
                        <div className="flex items-center gap-3">
                          <div className="w-14 h-14 rounded-xl overflow-hidden border border-zinc-900/10 dark:border-white/10 shrink-0">
                            <SafePhoto
                              src={proofUrl}
                              alt="Payment screenshot"
                              className="w-full h-full object-cover"
                            />
                          </div>
                          <span className="text-xs font-bold text-emerald-700 dark:text-emerald-400">
                            Screenshot attached · Tap to change
                          </span>
                        </div>
                      </div>
                    ) : (
                      <>
                        <Upload className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
                        <span className="text-xs font-bold text-zinc-700 dark:text-slate-300">
                          Choose {provider} Screenshot (JPG / PNG)
                        </span>
                      </>
                    )}
                    <input
                      type="file"
                      accept="image/*"
                      onChange={(e) => void handleUploadProof(e)}
                      className="sr-only"
                    />
                  </label>
                </div>

                {error && (
                  <p
                    role="alert"
                    className="text-xs font-medium text-rose-700 dark:text-rose-300 flex items-center gap-1.5"
                  >
                    <AlertCircle className="w-4 h-4 shrink-0" />
                    <span>{error}</span>
                  </p>
                )}

                <button
                  type="submit"
                  disabled={proofUploading}
                  className="w-full min-h-[52px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 disabled:opacity-60 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer"
                >
                  Confirm {formatPkr(selectedPlan.pricePkr)} via {provider} (+
                  {selectedPlan.days} Days)
                </button>
              </form>
            )}
          </Drawer.Content>
        </Drawer.Portal>
      </Drawer.Root>
    </div>
  );
}
