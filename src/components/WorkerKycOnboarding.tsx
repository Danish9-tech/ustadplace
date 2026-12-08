import React, { useEffect, useState } from 'react';
import {
  AlertCircle,
  ArrowLeft,
  Camera,
  CheckCircle2,
  Loader2,
  ShieldCheck,
  Smartphone,
  Upload,
} from 'lucide-react';
import type { TradeCategory } from '../types';
import { useAuth } from '../lib/auth';
import {
  formatCnic,
  normalizePakistaniPhone,
  validateCnic,
  validatePakistaniPhone,
} from '../lib/domain';
import {
  DEFAULT_NEIGHBORHOOD_ID,
  KARACHI_NEIGHBORHOODS,
  t,
  TRADE_LIST,
  TRADE_SKILL_SUGGESTIONS,
  TRADES,
} from '../lib/i18n';
import { validateAndUploadImage } from '../lib/storage';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import { isSupabaseConfigured } from '../lib/supabase';
import { isUuid } from '../lib/supabaseMarketplace';
import { LiveSelfieCameraModal } from './LiveSelfieCameraModal';
import { SafePhoto } from './SharedUi';

interface WorkerKycOnboardingProps {
  onBack: () => void;
  onGoToAdmin: () => void;
  embeddedMode?: boolean;
  onSubmitted?: () => void;
}

const SAMPLE_CNIC_SVG =
  'data:image/svg+xml;charset=utf-8,' +
  encodeURIComponent(
    `<svg xmlns="http://www.w3.org/2000/svg" width="380" height="220" viewBox="0 0 380 220">
      <rect width="380" height="220" rx="14" fill="#0f2922" stroke="#10B981" stroke-width="2"/>
      <text x="20" y="34" fill="#A7F3D0" font-family="sans-serif" font-size="13" font-weight="700">PAKISTAN CNIC · UPLOADED DEMO SCAN</text>
      <rect x="20" y="54" width="76" height="92" rx="8" fill="#1e293b"/>
      <text x="114" y="84" fill="#F8FAFC" font-family="sans-serif" font-size="15" font-weight="700">KARACHI TECHNICIAN</text>
      <text x="114" y="114" fill="#10B981" font-family="monospace" font-size="16" font-weight="700">42101-XXXXXXX-X</text>
      <text x="20" y="186" fill="#94A3B8" font-family="sans-serif" font-size="11">Ready for Admin KYC Verification</text>
    </svg>`
  );

export function WorkerKycOnboarding({
  onBack,
  onGoToAdmin,
  embeddedMode = false,
  onSubmitted,
}: WorkerKycOnboardingProps) {
  const state = useMarketplaceStore();
  const auth = useAuth();
  const lang = state.language;
  const copy = t(lang);

  const isLiveUser = isSupabaseConfigured() && isUuid(state.authUser?.id);
  const existingWorker = isLiveUser
    ? state.workers.find((w) => w.id === state.authUser!.id)
    : undefined;
  const existingKyc = isLiveUser
    ? state.kycApplications.find(
        (a) => a.workerId === state.authUser!.id || a.id === state.authUser!.id
      )
    : undefined;

  const rawAuthPhone =
    state.authUser?.phone &&
    !state.authUser.phone.startsWith('user-') &&
    !state.authUser.phone.includes('@') &&
    state.authUser.phone !== 'Verified User'
      ? state.authUser.phone
      : '';

  const initialPhone =
    existingKyc?.phone || existingWorker?.phone || rawAuthPhone;

  const [fullName, setFullName] = useState(
    existingKyc?.fullName || existingWorker?.fullName || state.authUser?.name || ''
  );
  const [phone, setPhone] = useState(
    initialPhone.includes('@') || initialPhone.startsWith('user-') ? '' : initialPhone
  );
  const [phoneConfirmed, setPhoneConfirmed] = useState(
    Boolean(initialPhone && validatePakistaniPhone(initialPhone))
  );
  const [otpToken, setOtpToken] = useState('');
  const [otpSent, setOtpSent] = useState(false);
  const [otpVerified, setOtpVerified] = useState(false);
  const [otpNotice, setOtpNotice] = useState<string | null>(null);

  const [trade, setTrade] = useState<TradeCategory>(
    existingKyc?.trade || existingWorker?.trade || 'electrician'
  );
  const [experienceYears, setExperienceYears] = useState(
    existingKyc?.experienceYears ?? existingWorker?.experienceYears ?? 3
  );
  const [neighborhoodId, setNeighborhoodId] = useState(
    existingKyc?.neighborhoodId || existingWorker?.neighborhoodId || DEFAULT_NEIGHBORHOOD_ID
  );
  const [startingRatePkr, setStartingRatePkr] = useState<number>(
    existingWorker?.startingRatePkr ?? 700
  );
  const [bioEn, setBioEn] = useState<string>(existingWorker?.bioEn ?? '');
  const [cnicNumber, setCnicNumber] = useState(
    existingKyc?.cnicNumber || existingWorker?.cnicNumber || ''
  );
  const [cnicFrontUrl, setCnicFrontUrl] = useState(
    existingKyc?.cnicFrontUrl || ''
  );
  const [cnicBackUrl, setCnicBackUrl] = useState(
    existingKyc?.cnicBackUrl || ''
  );
  const [selfieUrl, setSelfieUrl] = useState(
    existingKyc?.selfieUrl || existingWorker?.avatarUrl || ''
  );
  const [uploadingField, setUploadingField] = useState<string | null>(null);
  const [selfieCameraOpen, setSelfieCameraOpen] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [submittedId, setSubmittedId] = useState<string | null>(null);

  useEffect(() => {
    if (!fullName && state.authUser?.name) {
      setFullName(state.authUser.name);
    }
  }, [fullName, state.authUser?.name]);

  const handleCapturedSelfieFile = async (file: File) => {
    setError(null);
    setUploadingField('selfie');
    const res = await validateAndUploadImage({
      file,
      bucket: 'kyc-documents',
      userId: state.authUser?.id,
      maxSizeMb: 8,
    });
    setUploadingField(null);
    if (!res.ok) {
      setError(res.error || 'Could not upload live selfie.');
      return;
    }
    if (res.ref) {
      setSelfieUrl(res.ref);
    }
  };

  const readUpload = async (
    e: React.ChangeEvent<HTMLInputElement>,
    setter: (val: string) => void,
    slotLabel: string
  ) => {
    setError(null);
    const file = e.target.files?.[0];
    e.target.value = '';
    if (!file) return;
    setUploadingField(slotLabel);
    const res = await validateAndUploadImage({
      file,
      bucket: 'kyc-documents',
      userId: state.authUser?.id,
      maxSizeMb: 8,
    });
    setUploadingField(null);
    if (!res.ok) {
      setError(res.error || 'Could not validate or upload image.');
      return;
    }
    if (res.ref) {
      setter(res.ref);
    }
  };

  const handleSendPhoneOtp = async () => {
    setError(null);
    setOtpNotice(null);
    if (!validatePakistaniPhone(phone)) {
      setError('Enter a valid Pakistani phone number (+92 3XX-XXXXXXX).');
      return;
    }
    const normalized = normalizePakistaniPhone(phone);
    setPhone(normalized);
    setPhoneConfirmed(true);

    if (isLiveUser) {
      const res = await auth.sendLinkPhoneOtp(normalized);
      if (res.ok) {
        setOtpSent(true);
        setOtpNotice(`6-digit SMS code sent to ${normalized}.`);
      } else {
        setOtpNotice(
          `Mobile number ${normalized} validated & saved for verification team call review (Live SMS OTP requires Supabase Phone Provider: ${res.error || 'not enabled yet'}).`
        );
      }
    } else {
      setOtpVerified(true);
      setOtpNotice(`Number ${normalized} verified.`);
    }
  };

  const handleVerifyPhoneOtp = async () => {
    setError(null);
    const res = await auth.verifyLinkPhoneOtp(
      normalizePakistaniPhone(phone),
      otpToken.trim()
    );
    if (res.ok) {
      setOtpVerified(true);
      setOtpSent(false);
      setOtpNotice('Phone number verified via SMS OTP.');
    } else {
      setError(res.error || 'Invalid OTP code.');
    }
  };

  const attachDemoDocs = () => {
    setCnicFrontUrl(SAMPLE_CNIC_SVG);
    setCnicBackUrl(SAMPLE_CNIC_SVG);
    setSelfieUrl('/src/assets/images/worker_carpenter_farhan_1796374518875.jpg');
  };

  const suggestedSkills = TRADE_SKILL_SUGGESTIONS[trade] ?? [];

  const handleToggleSkillSuggestion = (skill: string) => {
    const existingItems = bioEn
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
    const exists = existingItems.some(
      (s) => s.toLowerCase() === skill.toLowerCase()
    );
    if (exists) {
      setBioEn(
        existingItems
          .filter((s) => s.toLowerCase() !== skill.toLowerCase())
          .join(', ')
      );
    } else {
      setBioEn([...existingItems, skill].join(', '));
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    if (fullName.trim().length < 3) {
      setError('Please enter your full legal name as printed on your CNIC.');
      return;
    }
    if (!validatePakistaniPhone(phone)) {
      setError('Enter a valid Pakistani phone number (+92 3XX-XXXXXXX).');
      return;
    }
    if (!validateCnic(cnicNumber)) {
      setError('Enter a valid 13-digit CNIC number (42101-XXXXXXX-X).');
      return;
    }
    if (bioEn.trim().length < 8) {
      setError('Describe your key technical skills & tools (at least 8 characters).');
      return;
    }
    if (!cnicFrontUrl || !cnicBackUrl || !selfieUrl) {
      setError(
        isLiveUser
          ? 'Upload clear photos of CNIC Front, CNIC Back, and your Live Selfie.'
          : 'Upload CNIC Front, CNIC Back, and Live Selfie previews (or click Attach Sample Docs for demo).'
      );
      return;
    }

    setSubmitting(true);
    const res = await marketplaceStore.submitKycApplicationAsync({
      fullName: fullName.trim(),
      phone: normalizePakistaniPhone(phone),
      trade,
      experienceYears: Math.max(0, Number(experienceYears) || 1),
      cnicNumber: formatCnic(cnicNumber),
      neighborhoodId,
      cnicFrontUrl,
      cnicBackUrl,
      selfieUrl,
      startingRatePkr: Math.max(300, Number(startingRatePkr) || 700),
      bioEn: bioEn.trim(),
    });
    setSubmitting(false);

    if (!res.ok || !res.app) {
      setError(res.error || 'Unable to submit KYC verification. Please retry.');
      return;
    }

    setSubmittedId(res.app.id);
    onSubmitted?.();
  };

  return (
    <div className="max-w-3xl mx-auto space-y-6">
      <div className="flex items-center gap-3">
        {!embeddedMode && (
          <button
            type="button"
            onClick={onBack}
            aria-label="Back to Worker Dashboard"
            className="min-w-[48px] min-h-[48px] rounded-2xl liquid-glass flex items-center justify-center text-zinc-800 dark:text-slate-200 cursor-pointer"
          >
            <ArrowLeft className="w-5 h-5" />
          </button>
        )}
        <div>
          <p className="text-[11px] font-bold uppercase tracking-wider text-emerald-700 dark:text-emerald-400">
            {lang === 'ur'
              ? 'استاد پروفائل اور تصدیقی مرحلہ'
              : 'Technician Profile & KYC Onboarding'}
          </p>
          <h1 className="text-2xl font-extrabold text-zinc-950 dark:text-white">
            {copy.kycOnboarding}
          </h1>
          <p className="text-xs text-zinc-600 dark:text-slate-400">
            {lang === 'ur'
              ? 'اپنا موبائل نمبر، شناختی کارڈ، لائیو سیلفی، علاقہ اور مہارت مکمل کریں تاکہ ایڈمن تصدیق کے بعد 30 دن کا مفت پاس کھل سکے'
              : 'Complete your mobile number, CNIC, live selfie, Karachi area & trade skills to unlock live jobs + a 30-Day Free Trial Pass'}
          </p>
        </div>
      </div>

      {submittedId ? (
        <div className="liquid-glass-strong rounded-[32px] border-emerald-500/40 p-8 text-center space-y-4">
          <CheckCircle2 className="w-12 h-12 text-emerald-500 mx-auto" />
          <h2 className="text-xl font-extrabold text-zinc-950 dark:text-white">
            {lang === 'ur'
              ? 'KYC درخواست کامیابی سے جمع ہو گئی!'
              : 'KYC Application Submitted to Verification Queue'}
          </h2>
          <p className="text-sm text-zinc-600 dark:text-slate-300 max-w-md mx-auto">
            {state.authUser?.role === 'admin'
              ? lang === 'ur'
                ? 'اب آپ فلیٹ روم پورٹل میں جا کر اس درخواست کو منظور کر کے 30 دن کا پاس جاری کر سکتے ہیں۔'
                : 'Open the Fleetroom Ops Portal to inspect the side-by-side CNIC documents and approve your 30-Day Free Trial Pass immediately.'
              : lang === 'ur'
                ? 'آپ کی پروفائل، نمبر، شناختی کارڈ اور مہارت محفوظ ہو چکی ہیں۔ ایڈمن کی منظوری کے بعد آپ کو لائیو کام ملنا شروع ہو جائیں گے۔'
                : 'Your profile, phone, CNIC, selfie, area, and skills are saved. Once Fleetroom Ops verifies your documents, your 30-Day Free Pass and Karachi job feed unlock automatically.'}
          </p>
          <div className="flex flex-wrap justify-center gap-3 pt-2">
            {state.authUser?.role === 'admin' && (
              <button
                type="button"
                onClick={onGoToAdmin}
                className="min-h-[48px] px-5 py-2.5 rounded-2xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer"
              >
                {copy.adminPortalBtn}
              </button>
            )}
            <button
              type="button"
              onClick={() => {
                setSubmittedId(null);
                onBack();
              }}
              className="min-h-[48px] px-5 py-2.5 rounded-2xl bento-tile text-zinc-800 dark:text-slate-200 font-bold text-sm cursor-pointer"
            >
              {isLiveUser ? 'View Verification Status' : 'Back to Dashboard'}
            </button>
          </div>
        </div>
      ) : (
        <form
          onSubmit={handleSubmit}
          className="liquid-glass-strong rounded-[32px] p-6 space-y-5"
        >
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label
                htmlFor="kyc-fullname"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-300 mb-1.5"
              >
                {lang === 'ur' ? 'پورا نام (شناختی کارڈ کے مطابق)' : 'Full Name (as on CNIC)'}
              </label>
              <input
                id="kyc-fullname"
                type="text"
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                placeholder="e.g. Ustad Sohail Raza"
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-white"
              />
            </div>

            <div>
              <label
                htmlFor="kyc-phone"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-300 mb-1.5"
              >
                {lang === 'ur'
                  ? 'موبائل نمبر (کال / واٹس ایپ تصدیق)'
                  : 'Verified Mobile Number (+92 3XX-XXXXXXX)'}
              </label>
              <div className="flex gap-2">
                <input
                  id="kyc-phone"
                  name="karachiMobile"
                  autoComplete="off"
                  type="tel"
                  value={phone}
                  onChange={(e) => {
                    setPhone(e.target.value);
                    setPhoneConfirmed(validatePakistaniPhone(e.target.value));
                  }}
                  placeholder="+92 315-8829104"
                  className="flex-1 min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm font-mono-num text-zinc-950 dark:text-white"
                />
                <button
                  type="button"
                  onClick={handleSendPhoneOtp}
                  className="min-h-[48px] px-3.5 rounded-2xl bento-tile text-xs font-bold text-emerald-700 dark:text-emerald-400 inline-flex items-center gap-1.5 shrink-0 cursor-pointer"
                >
                  <Smartphone className="w-3.5 h-3.5" />
                  <span>{otpVerified ? 'Verified' : 'Verify #'}</span>
                </button>
              </div>
              {otpSent && (
                <div className="mt-2 flex gap-2">
                  <input
                    type="text"
                    value={otpToken}
                    onChange={(e) => setOtpToken(e.target.value)}
                    placeholder="Enter 6-digit OTP"
                    className="flex-1 min-h-[40px] rounded-xl bento-tile px-3 text-xs font-mono-num"
                  />
                  <button
                    type="button"
                    onClick={handleVerifyPhoneOtp}
                    className="px-3 rounded-xl bg-emerald-500 text-[#05140E] text-xs font-extrabold cursor-pointer"
                  >
                    Confirm OTP
                  </button>
                </div>
              )}
              {(otpNotice || phoneConfirmed) && (
                <p className="mt-1 text-[11px] font-medium text-emerald-700 dark:text-emerald-400">
                  {otpNotice || 'Valid +92 Pakistani mobile format confirmed.'}
                </p>
              )}
            </div>

            <div>
              <label
                htmlFor="kyc-cnic"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-300 mb-1.5"
              >
                {lang === 'ur' ? 'شناختی کارڈ نمبر' : 'CNIC Number (42101-XXXXXXX-X)'}
              </label>
              <input
                id="kyc-cnic"
                type="text"
                value={cnicNumber}
                onChange={(e) => setCnicNumber(formatCnic(e.target.value))}
                placeholder="42101-7482910-5"
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm font-mono-num text-zinc-950 dark:text-white"
              />
            </div>

            <div>
              <label
                htmlFor="kyc-trade"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-300 mb-1.5"
              >
                {lang === 'ur' ? 'ہنر / کام کی قسم' : 'Primary Trade'}
              </label>
              <select
                id="kyc-trade"
                value={trade}
                onChange={(e) => setTrade(e.target.value as TradeCategory)}
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-white"
              >
                {TRADE_LIST.map((item) => (
                  <option
                    key={item.id}
                    value={item.id}
                    className="bg-white dark:bg-[#111827] text-zinc-950 dark:text-white"
                  >
                    {lang === 'ur' ? item.labelUr : item.labelEn}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label
                htmlFor="kyc-experience"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-300 mb-1.5"
              >
                {lang === 'ur' ? 'تجربہ (سال)' : 'Experience (Years)'}
              </label>
              <input
                id="kyc-experience"
                type="number"
                min={0}
                max={45}
                value={experienceYears}
                onChange={(e) => setExperienceYears(Number(e.target.value))}
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm font-mono-num text-zinc-950 dark:text-white"
              />
            </div>

            <div>
              <label
                htmlFor="kyc-area"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-300 mb-1.5"
              >
                {lang === 'ur' ? 'بنیادی علاقہ (کراچی)' : 'Home Base Area (Karachi)'}
              </label>
              <select
                id="kyc-area"
                value={neighborhoodId}
                onChange={(e) => setNeighborhoodId(e.target.value)}
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-white"
              >
                {KARACHI_NEIGHBORHOODS.map((n) => (
                  <option
                    key={n.id}
                    value={n.id}
                    className="bg-white dark:bg-[#111827] text-zinc-950 dark:text-white"
                  >
                    {lang === 'ur' ? n.nameUr : n.nameEn}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label
                htmlFor="kyc-rate"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-300 mb-1.5"
              >
                {lang === 'ur'
                  ? 'ابتدائی وزٹ / معائنہ فیس (PKR)'
                  : 'Starting Inspection Fee (PKR)'}
              </label>
              <input
                id="kyc-rate"
                type="text"
                inputMode="numeric"
                value={startingRatePkr ? String(startingRatePkr) : ''}
                onChange={(e) => {
                  const digits = e.target.value.replace(/\D/g, '');
                  setStartingRatePkr(digits ? Number(digits) : 0);
                }}
                placeholder="700"
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm font-mono-num text-zinc-950 dark:text-white"
              />
            </div>

            <div className="sm:col-span-2 space-y-2.5">
              <label
                htmlFor="kyc-skills"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-300"
              >
                {lang === 'ur'
                  ? 'مہارت، تجربہ اور ٹولز کی تفصیل'
                  : 'Specific Skills, Certifications & Tools'}
              </label>

              {/* Profession-specific quick-tap suggestions */}
              <div className="space-y-1.5">
                <p className="text-[11px] font-bold text-emerald-700 dark:text-emerald-400">
                  {lang === 'ur'
                    ? `${TRADES[trade].labelUr} کے لیے تجویز کردہ مہارتیں (کلک کریں):`
                    : `Suggested skills & tools for ${TRADES[trade].labelEn} (tap to add):`}
                </p>
                <div className="flex flex-wrap gap-1.5">
                  {suggestedSkills.map((skill) => {
                    const selected = bioEn
                      .toLowerCase()
                      .includes(skill.toLowerCase());
                    return (
                      <button
                        key={skill}
                        type="button"
                        onClick={() => handleToggleSkillSuggestion(skill)}
                        className={`px-2.5 py-1 rounded-full text-[11px] font-bold border transition-colors cursor-pointer ${
                          selected
                            ? 'bg-emerald-500 border-emerald-500 text-[#05140E]'
                            : 'bento-tile text-zinc-700 dark:text-slate-200 hover:border-emerald-500/60'
                        }`}
                      >
                        {selected ? '✓ ' : '+ '}
                        {skill}
                      </button>
                    );
                  })}
                </div>
              </div>

              <textarea
                id="kyc-skills"
                rows={2}
                value={bioEn}
                onChange={(e) => setBioEn(e.target.value)}
                placeholder={`e.g. ${suggestedSkills.slice(0, 3).join(', ')}...`}
                className="w-full rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none p-3.5 text-sm text-zinc-950 dark:text-white"
              />
            </div>
          </div>

          {/* CNIC Front, CNIC Back & Live Selfie Uploads */}
          <div className="space-y-3 pt-2">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="text-sm font-extrabold text-zinc-900 dark:text-slate-100">
                {lang === 'ur'
                  ? 'شناختی کارڈ فرنٹ، بیک اور لائیو سیلفی'
                  : 'CNIC Front, CNIC Back & Live Selfie'}
              </span>
              {!isLiveUser && (
                <button
                  type="button"
                  onClick={attachDemoDocs}
                  className="text-xs font-bold text-emerald-700 dark:text-emerald-400 hover:underline cursor-pointer"
                >
                  {lang === 'ur' ? 'ڈیمو دستاویزات لگائیں' : 'Attach Sample Demo Docs'}
                </button>
              )}
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
              {[
                {
                  key: 'front',
                  label: lang === 'ur' ? 'شناختی کارڈ فرنٹ' : 'CNIC Front',
                  value: cnicFrontUrl,
                  setter: setCnicFrontUrl,
                  icon: Upload,
                },
                {
                  key: 'back',
                  label: lang === 'ur' ? 'شناختی کارڈ بیک' : 'CNIC Back',
                  value: cnicBackUrl,
                  setter: setCnicBackUrl,
                  icon: Upload,
                },
              ].map((slot) => {
                const Icon = slot.icon;
                const isBusy = uploadingField === slot.key;
                return (
                  <label
                    key={slot.key}
                    className="relative aspect-[4/3] rounded-2xl border border-dashed border-zinc-400/70 dark:border-slate-700 hover:border-emerald-500 bento-tile overflow-hidden flex flex-col items-center justify-center gap-2 cursor-pointer transition-colors"
                  >
                    {isBusy ? (
                      <Loader2 className="w-6 h-6 text-emerald-500 animate-spin" />
                    ) : slot.value ? (
                      <SafePhoto
                        src={slot.value}
                        alt={slot.label}
                        className="w-full h-full object-cover"
                      />
                    ) : (
                      <>
                        <Icon className="w-5 h-5 text-zinc-500 dark:text-slate-400" />
                        <span className="text-xs font-bold text-zinc-700 dark:text-slate-300">
                          {slot.label}
                        </span>
                      </>
                    )}
                    <input
                      type="file"
                      accept="image/*"
                      capture="environment"
                      onChange={(e) => readUpload(e, slot.setter, slot.key)}
                      className="sr-only"
                    />
                  </label>
                );
              })}

              {/* Dedicated Live Selfie Camera Capture Tile */}
              <button
                type="button"
                onClick={() => setSelfieCameraOpen(true)}
                className="relative aspect-[4/3] rounded-2xl border border-dashed border-emerald-500/70 hover:border-emerald-500 bento-tile overflow-hidden flex flex-col items-center justify-center gap-2 cursor-pointer transition-colors"
              >
                {uploadingField === 'selfie' ? (
                  <Loader2 className="w-6 h-6 text-emerald-500 animate-spin" />
                ) : selfieUrl ? (
                  <>
                    <SafePhoto
                      src={selfieUrl}
                      alt="Live Selfie"
                      className="w-full h-full object-cover"
                    />
                    <span className="absolute bottom-2 right-2 px-2.5 py-1 rounded-full bg-zinc-950/75 text-white text-[10px] font-bold">
                      Retake
                    </span>
                  </>
                ) : (
                  <>
                    <Camera className="w-5 h-5 text-emerald-600 dark:text-emerald-400" />
                    <span className="text-xs font-bold text-zinc-700 dark:text-slate-300">
                      {lang === 'ur' ? 'لائیو سیلفی کیمرہ' : 'Open Camera (Live Selfie)'}
                    </span>
                  </>
                )}
              </button>
            </div>
          </div>

          {error && (
            <div
              role="alert"
              className="rounded-2xl bg-rose-500/12 border border-rose-500/35 px-4 py-3 text-xs text-rose-800 dark:text-rose-200 flex items-center gap-2"
            >
              <AlertCircle className="w-4 h-4 text-rose-500 shrink-0" />
              <span>{error}</span>
            </div>
          )}

          <button
            type="submit"
            disabled={submitting || Boolean(uploadingField)}
            className="w-full min-h-[54px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 disabled:opacity-60 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm flex items-center justify-center gap-2 cursor-pointer shadow-lg"
          >
            {submitting ? (
              <Loader2 className="w-5 h-5 animate-spin" />
            ) : (
              <ShieldCheck className="w-5 h-5" />
            )}
            <span>
              {submitting
                ? lang === 'ur'
                  ? 'محفوظ ہو رہا ہے...'
                  : 'Saving Profile & KYC...'
                : lang === 'ur'
                  ? 'تصدیق کے لیے جمع کروائیں'
                  : 'Submit Profile & CNIC Verification'}
            </span>
          </button>
        </form>
      )}

      <LiveSelfieCameraModal
        isOpen={selfieCameraOpen}
        lang={lang}
        onClose={() => setSelfieCameraOpen(false)}
        onCaptureFile={(file) => void handleCapturedSelfieFile(file)}
        onFallbackUpload={(e) => void readUpload(e, setSelfieUrl, 'selfie')}
      />
    </div>
  );
}
