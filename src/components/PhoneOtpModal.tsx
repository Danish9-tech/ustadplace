import React, { useEffect, useRef, useState } from 'react';
import { motion } from 'motion/react';
import {
  AlertCircle,
  CheckCircle2,
  KeyRound,
  LogOut,
  Mail,
  ShieldCheck,
  Smartphone,
  Timer,
  X,
} from 'lucide-react';
import type { UserRole } from '../types';
import { useAuth } from '../lib/auth';
import {
  normalizePakistaniPhone,
  validatePakistaniPhone,
} from '../lib/domain';
import { useMarketplaceStore } from '../lib/store';

interface PhoneOtpModalProps {
  isOpen: boolean;
  defaultRole?: UserRole;
  onClose: () => void;
  onVerified?: (role: UserRole) => void;
}

type AuthTab = 'phone' | 'email';
type EmailMode = 'password' | 'otp' | 'signup';

export function PhoneOtpModal({
  isOpen,
  defaultRole = 'customer',
  onClose,
  onVerified,
}: PhoneOtpModalProps) {
  const state = useMarketplaceStore();
  const lang = state.language;
  const auth = useAuth();

  const [tab, setTab] = useState<AuthTab>(
    defaultRole === 'admin' ? 'email' : 'phone'
  );
  const [emailMode, setEmailMode] = useState<EmailMode>('password');
  const [step, setStep] = useState<'input' | 'otp'>('input');

  const [name, setName] = useState(auth.user?.name || '');
  const [phone, setPhone] = useState(auth.user?.phone || '+92 300-8219402');
  const [email, setEmail] = useState(auth.user?.email || '');
  const [password, setPassword] = useState('');
  const [role, setRole] = useState<UserRole>(defaultRole);
  const [otp, setOtp] = useState('');

  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [infoNotice, setInfoNotice] = useState<string | null>(null);
  const [cooldownSec, setCooldownSec] = useState<number>(0);

  const closeBtnRef = useRef<HTMLButtonElement | null>(null);

  useEffect(() => {
    if (!isOpen) return;
    setRole(defaultRole);
    setTab(defaultRole === 'admin' ? 'email' : 'phone');
    setStep('input');
    setOtp('');
    setError(null);
    setInfoNotice(null);
    if (auth.user?.name && !auth.user.name.includes('@')) {
      setName(auth.user.name);
    } else {
      setName('');
    }
    if (auth.user?.phone && !auth.user.phone.includes('@')) {
      setPhone(auth.user.phone);
    }
    if (auth.user?.email) setEmail(auth.user.email);
  }, [isOpen, defaultRole, auth.user?.name, auth.user?.phone, auth.user?.email]);

  useEffect(() => {
    if (!isOpen) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        onClose();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [isOpen, onClose]);

  useEffect(() => {
    if (!auth.rateLimitUntilMs) {
      setCooldownSec(0);
      return;
    }
    const tick = () => {
      const remaining = Math.max(
        0,
        Math.ceil((auth.rateLimitUntilMs! - Date.now()) / 1000)
      );
      setCooldownSec(remaining);
      if (remaining === 0) {
        auth.clearRateLimit();
      }
    };
    tick();
    const timer = window.setInterval(tick, 1000);
    return () => window.clearInterval(timer);
  }, [auth.rateLimitUntilMs, auth]);

  if (!isOpen) return null;

  const isRateLimited = cooldownSec > 0;
  const selectableRoles: ReadonlyArray<{ id: UserRole; label: string }> = [
    { id: 'customer', label: 'Customer / کسٹمر' },
    { id: 'worker', label: 'Technician / استاد' },
  ];

  const handleSendPhoneOtp = async (e: React.FormEvent) => {
    e.preventDefault();
    if (isRateLimited || submitting) return;
    setError(null);
    setInfoNotice(null);

    if (!validatePakistaniPhone(phone)) {
      setError(
        'Enter a valid Pakistani mobile number (+92 3XX-XXXXXXX or 03XX-XXXXXXX).'
      );
      return;
    }

    const normalized = normalizePakistaniPhone(phone);
    setPhone(normalized);

    if (auth.mode === 'demo') {
      setStep('otp');
      return;
    }

    setSubmitting(true);
    const res = await auth.sendPhoneOtp({ phone: normalized, name, role });
    setSubmitting(false);

    if (!res.ok) {
      setError(res.error || 'Could not send SMS OTP.');
      return;
    }
    setInfoNotice(`6-digit SMS OTP sent to ${normalized}.`);
    setStep('otp');
  };

  const handleVerifyPhoneOtp = async (e: React.FormEvent) => {
    e.preventDefault();
    if (isRateLimited || submitting) return;
    setError(null);

    const cleaned = otp.replace(/\D/g, '');
    if (cleaned.length !== 6) {
      setError('Enter the 6-digit SMS OTP code.');
      return;
    }

    if (auth.mode === 'demo') {
      if (cleaned !== '123456') {
        setError(
          'Invalid 6-digit OTP. Use demo bypass code 123456 while Supabase env vars are unset.'
        );
        return;
      }
      const res = auth.signInDemo({ name, phone, role });
      setStep('input');
      setOtp('');
      onVerified?.(res.user?.role ?? role);
      onClose();
      return;
    }

    setSubmitting(true);
    const res = await auth.verifyPhoneOtp({
      phone,
      token: cleaned,
      name,
      role,
    });
    setSubmitting(false);

    if (!res.ok) {
      setError(res.error || 'Invalid or expired OTP code.');
      return;
    }

    setStep('input');
    setOtp('');
    onVerified?.(res.user?.role ?? role);
    onClose();
  };

  const handleEmailSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (isRateLimited || submitting) return;
    setError(null);
    setInfoNotice(null);

    const cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) {
      setError('Enter a valid email address.');
      return;
    }

    if (auth.mode === 'demo') {
      const res = auth.signInDemo({
        name,
        email: cleanEmail,
        phone,
        role,
      });
      onVerified?.(res.user?.role ?? role);
      onClose();
      return;
    }

    if (emailMode === 'otp') {
      if (step === 'input') {
        setSubmitting(true);
        const res = await auth.sendEmailOtp({
          email: cleanEmail,
          name,
          role,
        });
        setSubmitting(false);
        if (!res.ok) {
          setError(res.error || 'Could not send email verification code.');
          return;
        }
        setInfoNotice(`Verification code / magic link sent to ${cleanEmail}.`);
        setStep('otp');
        return;
      }

      const cleaned = otp.replace(/\D/g, '');
      if (cleaned.length < 6 || cleaned.length > 8) {
        setError('Enter the 6 to 8-digit verification code from your email.');
        return;
      }
      setSubmitting(true);
      const res = await auth.verifyEmailOtp({
        email: cleanEmail,
        token: cleaned,
        name,
        role,
      });
      setSubmitting(false);
      if (!res.ok) {
        setError(res.error || 'Invalid or expired email OTP.');
        return;
      }
      setStep('input');
      setOtp('');
      onVerified?.(res.user?.role ?? role);
      onClose();
      return;
    }

    if (password.length < 8) {
      setError('Password must be at least 8 characters.');
      return;
    }

    setSubmitting(true);
    const res =
      emailMode === 'signup'
        ? await auth.signUpWithEmailPassword({
            email: cleanEmail,
            password,
            name,
            role,
          })
        : await auth.signInWithEmailPassword({
            email: cleanEmail,
            password,
          });
    setSubmitting(false);

    if (!res.ok) {
      setError(res.error || 'Authentication failed.');
      return;
    }

    if (res.requiresEmailConfirmation) {
      setInfoNotice(
        'Check your email inbox to confirm your account, then sign in.'
      );
      setEmailMode('password');
      return;
    }

    setPassword('');
    onVerified?.(res.user?.role ?? role);
    onClose();
  };

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="UstadPlace Account Authentication"
      className="fixed inset-0 z-[700] bg-zinc-950/60 backdrop-blur-md flex items-end sm:items-center justify-center p-3 sm:p-6"
    >
      <motion.div
        initial={{ opacity: 0, y: 24, scale: 0.96 }}
        animate={{ opacity: 1, y: 0, scale: 1 }}
        transition={{ type: 'spring', stiffness: 400, damping: 32 }}
        className="w-full max-w-md rounded-[32px] liquid-glass-strong p-6 space-y-4 max-h-[92dvh] overflow-y-auto"
      >
        <div className="flex items-start justify-between gap-3">
          <div>
            <p className="text-xs font-bold text-emerald-700 dark:text-emerald-400">
              {auth.mode === 'supabase'
                ? 'Supabase Auth · PKCE Verified'
                : 'UstadPlace Local Auth (Demo Fallback)'}
            </p>
            <h2 className="text-xl font-extrabold text-zinc-950 dark:text-white mt-0.5">
              {lang === 'ur'
                ? 'اکاؤنٹ میں سائن ان کریں'
                : 'Sign In to UstadPlace'}
            </h2>
          </div>

          <button
            ref={closeBtnRef}
            type="button"
            aria-label="Close authentication modal"
            onClick={onClose}
            className="min-w-[44px] min-h-[44px] rounded-full bento-tile text-zinc-700 dark:text-slate-300 flex items-center justify-center cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Active session summary + explicit sign out */}
        {auth.user && (
          <div className="rounded-2xl bg-emerald-500/12 border border-emerald-500/30 px-4 py-3 space-y-2.5">
            <div className="flex items-center justify-between gap-3">
              <div className="min-w-0">
                <p className="text-xs font-bold text-emerald-800 dark:text-emerald-300 flex items-center gap-1.5">
                  <ShieldCheck className="w-4 h-4 shrink-0" />
                  <span className="truncate">
                    {auth.user.name} · {auth.user.role.toUpperCase()}
                  </span>
                </p>
                <p className="text-[11px] text-zinc-600 dark:text-slate-300 truncate mt-0.5">
                  {auth.user.email || auth.user.phone}
                </p>
              </div>
              <button
                type="button"
                onClick={async () => {
                  await auth.signOut();
                  setInfoNotice('Signed out cleanly.');
                }}
                className="min-h-[40px] px-3 rounded-xl bento-tile text-xs font-bold text-rose-700 dark:text-rose-300 inline-flex items-center gap-1.5 shrink-0 cursor-pointer"
              >
                <LogOut className="w-3.5 h-3.5" />
                <span>{lang === 'ur' ? 'سائن آؤٹ' : 'Sign Out'}</span>
              </button>
            </div>
            <div className="flex items-center gap-2 pt-1 border-t border-emerald-500/20">
              <input
                type="text"
                aria-label="Account display name"
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder="Your full name"
                className="flex-1 min-h-[38px] rounded-xl bento-tile px-3 text-xs font-semibold text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-emerald-500/40"
              />
              <button
                type="button"
                disabled={submitting}
                onClick={async () => {
                  setError(null);
                  setSubmitting(true);
                  const res = await auth.updateProfileName(name);
                  setSubmitting(false);
                  if (!res.ok) {
                    setError(res.error || 'Could not update name.');
                  } else {
                    setInfoNotice('Display name updated.');
                  }
                }}
                className="min-h-[38px] px-3 rounded-xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-bold shrink-0 cursor-pointer"
              >
                {lang === 'ur' ? 'نام محفوظ کریں' : 'Save Name'}
              </button>
            </div>
          </div>
        )}

        {/* Auth Method Switcher */}
        <div
          role="tablist"
          aria-label="Authentication method"
          className="grid grid-cols-2 gap-1.5 p-1 rounded-2xl bg-zinc-900/5 dark:bg-white/5"
        >
          <button
            type="button"
            role="tab"
            aria-selected={tab === 'phone'}
            onClick={() => {
              setTab('phone');
              setStep('input');
              setError(null);
              setInfoNotice(null);
            }}
            className={`min-h-[42px] rounded-xl text-xs font-bold inline-flex items-center justify-center gap-1.5 cursor-pointer transition-all ${
              tab === 'phone'
                ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                : 'text-zinc-600 dark:text-slate-300'
            }`}
          >
            <Smartphone className="w-3.5 h-3.5" />
            <span>+92 Phone OTP</span>
          </button>

          <button
            type="button"
            role="tab"
            aria-selected={tab === 'email'}
            onClick={() => {
              setTab('email');
              setStep('input');
              setError(null);
              setInfoNotice(null);
            }}
            className={`min-h-[42px] rounded-xl text-xs font-bold inline-flex items-center justify-center gap-1.5 cursor-pointer transition-all ${
              tab === 'email'
                ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                : 'text-zinc-600 dark:text-slate-300'
            }`}
          >
            <Mail className="w-3.5 h-3.5" />
            <span>Email & Password</span>
          </button>
        </div>

        {/* 429 Too Many Requests Banner */}
        {isRateLimited && (
          <div
            role="status"
            className="rounded-2xl bg-amber-500/15 border border-amber-500/40 px-4 py-3 text-xs text-amber-900 dark:text-amber-200 flex items-center gap-2.5"
          >
            <Timer className="w-4 h-4 shrink-0 text-amber-600 dark:text-amber-400" />
            <span>
              Too many auth attempts. Please wait{' '}
              <strong className="font-mono-num">{cooldownSec}s</strong> before
              retrying.
            </span>
          </div>
        )}

        {infoNotice && (
          <div
            role="status"
            className="rounded-2xl bg-emerald-500/12 border border-emerald-500/30 px-4 py-2.5 text-xs text-emerald-900 dark:text-emerald-200"
          >
            {infoNotice}
          </div>
        )}

        {tab === 'phone' ? (
          step === 'input' ? (
            <form onSubmit={handleSendPhoneOtp} className="space-y-4">
              <div>
                <label
                  htmlFor="otp-name"
                  className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
                >
                  Your Name
                </label>
                <input
                  id="otp-name"
                  type="text"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="e.g. Saad Siddiqui"
                  className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-white"
                />
              </div>

              <div>
                <label
                  htmlFor="otp-phone"
                  className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
                >
                  Mobile Number (+92 3XX-XXXXXXX)
                </label>
                <div className="relative">
                  <Smartphone className="w-4 h-4 text-emerald-600 dark:text-emerald-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
                  <input
                    id="otp-phone"
                    type="tel"
                    value={phone}
                    aria-describedby={error ? 'auth-form-error' : undefined}
                    onChange={(e) => setPhone(e.target.value)}
                    placeholder="+92 300-1234567"
                    className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none pl-10 pr-4 text-base font-mono-num text-zinc-950 dark:text-white"
                  />
                </div>
              </div>

              <div>
                <p className="text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5">
                  Account Role
                </p>
                <div
                  className={`grid gap-2 ${
                    selectableRoles.length === 3 ? 'grid-cols-3' : 'grid-cols-2'
                  }`}
                >
                  {selectableRoles.map((opt) => (
                    <button
                      key={opt.id}
                      type="button"
                      onClick={() => setRole(opt.id)}
                      className={`min-h-[46px] px-2 rounded-2xl border text-[11px] font-bold transition-all cursor-pointer ${
                        role === opt.id
                          ? 'bg-[#09090B] dark:bg-emerald-500 border-[#09090B] dark:border-emerald-400 text-white dark:text-[#05140E]'
                          : 'bento-tile text-zinc-700 dark:text-slate-300'
                      }`}
                    >
                      {opt.label}
                    </button>
                  ))}
                </div>
              </div>

              {error && (
                <p
                  id="auth-form-error"
                  role="alert"
                  className="text-xs font-medium text-rose-700 dark:text-rose-300 flex items-center gap-1.5"
                >
                  <AlertCircle className="w-4 h-4 shrink-0" />
                  <span>{error}</span>
                </p>
              )}

              <button
                type="submit"
                disabled={submitting || isRateLimited}
                className="w-full min-h-[52px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 disabled:opacity-50 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer shadow-lg"
              >
                {submitting ? 'Sending OTP...' : 'Send 6-Digit SMS OTP'}
              </button>
            </form>
          ) : (
            <form onSubmit={handleVerifyPhoneOtp} className="space-y-4">
              <div className="rounded-2xl bg-emerald-500/12 border border-emerald-500/30 px-4 py-3 text-xs text-emerald-900 dark:text-emerald-200 flex items-start gap-2">
                <KeyRound className="w-4 h-4 text-emerald-600 dark:text-emerald-400 shrink-0 mt-0.5" />
                <div>
                  <p>
                    Code sent to <strong className="font-mono-num">{phone}</strong>.
                  </p>
                  {auth.mode === 'demo' && (
                    <p className="mt-1 text-zinc-700 dark:text-slate-300">
                      Demo OTP bypass:{' '}
                      <button
                        type="button"
                        onClick={() => setOtp('123456')}
                        className="font-mono-num font-bold text-amber-700 dark:text-amber-300 underline cursor-pointer"
                      >
                        123456
                      </button>
                    </p>
                  )}
                </div>
              </div>

              <div>
                <label
                  htmlFor="otp-code"
                  className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
                >
                  6-Digit OTP Code
                </label>
                <input
                  id="otp-code"
                  type="text"
                  inputMode="numeric"
                  maxLength={6}
                  value={otp}
                  aria-describedby={error ? 'auth-form-error' : undefined}
                  onChange={(e) =>
                    setOtp(e.target.value.replace(/\D/g, '').slice(0, 6))
                  }
                  placeholder="123456"
                  className="w-full min-h-[54px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-4 text-center text-2xl font-bold font-mono-num tracking-[0.45em] text-emerald-700 dark:text-emerald-300"
                />
              </div>

              {error && (
                <p
                  id="auth-form-error"
                  role="alert"
                  className="text-xs font-medium text-rose-700 dark:text-rose-300 flex items-center gap-1.5"
                >
                  <AlertCircle className="w-4 h-4 shrink-0" />
                  <span>{error}</span>
                </p>
              )}

              <div className="flex gap-2.5">
                <button
                  type="button"
                  onClick={() => {
                    setStep('input');
                    setError(null);
                  }}
                  className="min-h-[50px] px-4 rounded-2xl bento-tile text-zinc-800 dark:text-slate-200 text-sm font-bold cursor-pointer"
                >
                  Back
                </button>
                <button
                  type="submit"
                  disabled={submitting || isRateLimited}
                  className="flex-1 min-h-[50px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 disabled:opacity-50 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm flex items-center justify-center gap-2 cursor-pointer"
                >
                  <CheckCircle2 className="w-4 h-4" />
                  <span>{submitting ? 'Verifying...' : 'Verify & Continue'}</span>
                </button>
              </div>
            </form>
          )
        ) : (
          <form onSubmit={handleEmailSubmit} className="space-y-4">
            {auth.mode === 'supabase' && (
              <div className="grid grid-cols-3 gap-1.5">
                {(
                  [
                    { id: 'password', label: 'Sign In' },
                    { id: 'signup', label: 'Create Account' },
                    { id: 'otp', label: 'Email OTP' },
                  ] as const
                ).map((m) => (
                  <button
                    key={m.id}
                    type="button"
                    onClick={() => {
                      setEmailMode(m.id);
                      setStep('input');
                      setError(null);
                      setInfoNotice(null);
                    }}
                    className={`min-h-[38px] rounded-xl border text-[11px] font-bold cursor-pointer transition-all ${
                      emailMode === m.id
                        ? 'bg-emerald-500/15 border-emerald-500/40 text-emerald-800 dark:text-emerald-300'
                        : 'bento-tile text-zinc-600 dark:text-slate-300'
                    }`}
                  >
                    {m.label}
                  </button>
                ))}
              </div>
            )}

            {(emailMode === 'signup' || auth.mode === 'demo') && (
              <div>
                <label
                  htmlFor="email-auth-name"
                  className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
                >
                  Full Name
                </label>
                <input
                  id="email-auth-name"
                  type="text"
                  autoComplete="name"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="e.g. Ayesha Khan"
                  className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-white"
                />
              </div>
            )}

            <div>
              <label
                htmlFor="auth-email"
                className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
              >
                Email Address
              </label>
              <input
                id="auth-email"
                type="email"
                value={email}
                aria-describedby={error ? 'auth-form-error' : undefined}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="you@ustadplace.pk"
                className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-white"
              />
            </div>

            {auth.mode === 'supabase' && emailMode !== 'otp' && (
              <div>
                <label
                  htmlFor="auth-password"
                  className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
                >
                  Password
                </label>
                <input
                  id="auth-password"
                  type="password"
                  value={password}
                  aria-describedby={error ? 'auth-form-error' : undefined}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="Minimum 8 characters"
                  className="w-full min-h-[48px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-3.5 text-sm text-zinc-950 dark:text-white"
                />
              </div>
            )}

            {auth.mode === 'supabase' && emailMode === 'otp' && step === 'otp' && (
              <div>
                <label
                  htmlFor="email-otp-code"
                  className="block text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5"
                >
                  Email OTP Code (6–8 digits)
                </label>
                <input
                  id="email-otp-code"
                  type="text"
                  inputMode="numeric"
                  maxLength={8}
                  value={otp}
                  onChange={(e) =>
                    setOtp(e.target.value.replace(/\D/g, '').slice(0, 8))
                  }
                  placeholder="12345678"
                  className="w-full min-h-[52px] rounded-2xl bento-tile focus:ring-2 focus:ring-emerald-500/50 focus:outline-none px-4 text-center text-xl font-bold font-mono-num tracking-[0.3em] text-emerald-700 dark:text-emerald-300"
                />
              </div>
            )}

            {(emailMode === 'signup' ||
              emailMode === 'otp' ||
              auth.mode === 'demo') && (
              <div>
                <p className="text-xs font-semibold text-zinc-600 dark:text-slate-400 mb-1.5">
                  Account Role
                </p>
                <div
                  className={`grid gap-2 ${
                    selectableRoles.length === 3 ? 'grid-cols-3' : 'grid-cols-2'
                  }`}
                >
                  {selectableRoles.map((opt) => (
                    <button
                      key={opt.id}
                      type="button"
                      onClick={() => setRole(opt.id)}
                      className={`min-h-[44px] px-2 rounded-2xl border text-[11px] font-bold transition-all cursor-pointer ${
                        role === opt.id
                          ? 'bg-[#09090B] dark:bg-emerald-500 border-[#09090B] dark:border-emerald-400 text-white dark:text-[#05140E]'
                          : 'bento-tile text-zinc-700 dark:text-slate-300'
                      }`}
                    >
                      {opt.label}
                    </button>
                  ))}
                </div>
              </div>
            )}

            {error && (
              <p
                id="auth-form-error"
                role="alert"
                className="text-xs font-medium text-rose-700 dark:text-rose-300 flex items-center gap-1.5"
              >
                <AlertCircle className="w-4 h-4 shrink-0" />
                <span>{error}</span>
              </p>
            )}

            <button
              type="submit"
              disabled={submitting || isRateLimited}
              className="w-full min-h-[52px] rounded-2xl bg-[#09090B] hover:bg-zinc-800 disabled:opacity-50 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer shadow-lg"
            >
              {submitting
                ? 'Authenticating...'
                : auth.mode === 'demo'
                ? `Continue as ${role.toUpperCase()} (Demo)`
                : emailMode === 'signup'
                ? 'Create Account'
                : emailMode === 'otp'
                ? step === 'input'
                  ? 'Send Email Code'
                  : 'Verify Email Code'
                : 'Sign In'}
            </button>
          </form>
        )}
      </motion.div>
    </div>
  );
}
