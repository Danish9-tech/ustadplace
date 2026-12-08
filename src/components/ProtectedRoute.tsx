import React, { useState } from 'react';
import {
  AlertCircle,
  ArrowLeft,
  KeyRound,
  Lock,
  LogOut,
  ShieldAlert,
  ShieldCheck,
} from 'lucide-react';
import type { UserRole } from '../types';
import { useAuth } from '../lib/auth';
import { useMarketplaceStore } from '../lib/store';
import {
  canAccessRoute,
  getDefaultHomeForRole,
  type RoutePolicy,
} from '../lib/supabase';

interface ProtectedRouteProps {
  policy: RoutePolicy;
  onOpenLogin: (defaultRole: UserRole, returnTo: string) => void;
  onNavigate: (path: string) => void;
  children: React.ReactNode;
}

export function ProtectedRoute({
  policy,
  onOpenLogin,
  onNavigate,
  children,
}: ProtectedRouteProps) {
  const auth = useAuth();
  const lang = useMarketplaceStore().language;
  const [totpCode, setTotpCode] = useState('');
  const [mfaError, setMfaError] = useState<string | null>(null);
  const [verifyingMfa, setVerifyingMfa] = useState(false);

  // Loading state while verifying Supabase session server-side
  if (auth.loading) {
    return (
      <div
        aria-busy="true"
        aria-live="polite"
        className="max-w-xl mx-auto my-8 rounded-[32px] liquid-glass-strong p-8 space-y-4"
      >
        <div className="h-5 w-40 rounded-full bg-zinc-900/10 dark:bg-white/10 animate-pulse" />
        <div className="h-8 w-3/4 rounded-2xl bg-zinc-900/10 dark:bg-white/10 animate-pulse" />
        <div className="h-24 w-full rounded-2xl bg-zinc-900/5 dark:bg-white/5 animate-pulse" />
        <p className="text-xs font-semibold text-zinc-500 dark:text-slate-400">
          {lang === 'ur'
            ? 'آپ کے سیشن کی تصدیق ہو رہی ہے...'
            : 'Verifying your session with Supabase Auth...'}
        </p>
      </div>
    );
  }

  const access = canAccessRoute(auth.user, policy, {
    mfaRequiredButMissing: auth.mfaStatus.mfaRequiredButMissing,
  });

  if (access.allowed) {
    return <>{children}</>;
  }

  if (access.reason === 'unauthenticated') {
    const roleLabel =
      policy.defaultLoginRole === 'admin'
        ? 'Admin'
        : policy.defaultLoginRole === 'worker'
        ? 'Technician / استاد'
        : 'Customer / کسٹمر';

    return (
      <section
        aria-label="Sign in required"
        className="max-w-lg mx-auto my-6 rounded-[32px] liquid-glass-strong p-7 sm:p-8 space-y-5 text-center"
      >
        <div className="w-14 h-14 mx-auto rounded-2xl bg-emerald-500/15 border border-emerald-500/35 flex items-center justify-center text-emerald-700 dark:text-emerald-400">
          <Lock className="w-7 h-7" />
        </div>

        <div className="space-y-2">
          <p className="text-xs font-bold text-emerald-700 dark:text-emerald-400">
            Protected Route · {roleLabel} Access
          </p>
          <h1 className="text-2xl font-extrabold text-zinc-950 dark:text-white">
            {lang === 'ur'
              ? 'آگے بڑھنے کے لیے سائن ان کریں'
              : 'Sign in required to continue'}
          </h1>
          <p className="text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
            {lang === 'ur'
              ? 'یہ صفحہ محفوظ ہے۔ تصدیق کے بعد آپ خودکار طور پر اسی جگہ واپس آ جائیں گے۔'
              : `Sign in to access ${policy.normalizedPath}. You will return right back here once verified.`}
          </p>
        </div>

        <div className="flex flex-col sm:flex-row gap-3 pt-2">
          <button
            type="button"
            onClick={() =>
              onOpenLogin(policy.defaultLoginRole, policy.normalizedPath)
            }
            className="flex-1 min-h-[50px] px-5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer shadow-lg"
          >
            {lang === 'ur' ? 'سائن ان کریں' : `Sign In as ${roleLabel}`}
          </button>

          <button
            type="button"
            onClick={() => onNavigate('/')}
            className="min-h-[50px] px-5 rounded-2xl bento-tile text-zinc-800 dark:text-slate-200 font-bold text-sm inline-flex items-center justify-center gap-2 cursor-pointer"
          >
            <ArrowLeft className="w-4 h-4" />
            <span>{lang === 'ur' ? 'ہوم' : 'Back Home'}</span>
          </button>
        </div>
      </section>
    );
  }

  if (access.reason === 'mfa_required') {
    const handleVerifyTotp = async (e: React.FormEvent) => {
      e.preventDefault();
      setMfaError(null);
      if (totpCode.replace(/\D/g, '').length !== 6) {
        setMfaError('Enter the 6-digit code from your authenticator app.');
        return;
      }
      setVerifyingMfa(true);
      const res = await auth.verifyAdminTotp(totpCode.replace(/\D/g, ''));
      setVerifyingMfa(false);
      if (!res.ok) {
        setMfaError(res.error || 'Invalid authenticator code.');
      } else {
        setTotpCode('');
      }
    };

    return (
      <section
        aria-label="Admin two-factor verification required"
        className="max-w-md mx-auto my-6 rounded-[32px] liquid-glass-strong p-7 space-y-5"
      >
        <div className="flex items-center gap-3">
          <div className="w-12 h-12 rounded-2xl bg-amber-500/15 border border-amber-500/35 flex items-center justify-center text-amber-600 dark:text-amber-400">
            <KeyRound className="w-6 h-6" />
          </div>
          <div>
            <p className="text-xs font-bold text-amber-700 dark:text-amber-400">
              Admin Step-Up MFA (AAL2)
            </p>
            <h1 className="text-lg font-extrabold text-zinc-950 dark:text-white">
              Verify 2FA Authenticator Code
            </h1>
          </div>
        </div>

        <p className="text-xs text-zinc-600 dark:text-slate-300 leading-relaxed">
          Your admin account has TOTP 2FA enabled. Enter your current 6-digit
          code to unlock the Karachi Operations &amp; Trust Desk.
        </p>

        <form onSubmit={handleVerifyTotp} className="space-y-4">
          <input
            type="text"
            inputMode="numeric"
            maxLength={6}
            value={totpCode}
            onChange={(e) =>
              setTotpCode(e.target.value.replace(/\D/g, '').slice(0, 6))
            }
            placeholder="000000"
            aria-label="6-digit TOTP authenticator code"
            className="w-full min-h-[54px] rounded-2xl bento-tile px-4 text-center text-2xl font-bold font-mono-num tracking-[0.45em] text-zinc-950 dark:text-white focus:ring-2 focus:ring-amber-500/50 focus:outline-none"
          />

          {mfaError && (
            <p
              role="alert"
              className="text-xs font-medium text-rose-700 dark:text-rose-300 flex items-center gap-1.5"
            >
              <AlertCircle className="w-4 h-4 shrink-0" />
              <span>{mfaError}</span>
            </p>
          )}

          <div className="flex gap-2.5">
            <button
              type="button"
              onClick={() => onNavigate('/')}
              className="min-h-[48px] px-4 rounded-2xl bento-tile text-xs font-bold text-zinc-800 dark:text-slate-200 cursor-pointer"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={verifyingMfa}
              className="flex-1 min-h-[48px] rounded-2xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-sm font-extrabold cursor-pointer disabled:opacity-50 inline-flex items-center justify-center gap-2"
            >
              <ShieldCheck className="w-4 h-4" />
              <span>{verifyingMfa ? 'Verifying...' : 'Unlock Admin Desk'}</span>
            </button>
          </div>
        </form>
      </section>
    );
  }

  // Permission Denied (403) — authenticated with an unauthorized role
  const currentRole = auth.user?.role ?? 'customer';
  const fallbackHome = getDefaultHomeForRole(currentRole);

  return (
    <section
      aria-label="Permission denied"
      className="max-w-lg mx-auto my-6 rounded-[32px] liquid-glass-strong p-7 sm:p-8 space-y-5 text-center"
    >
      <div className="w-14 h-14 mx-auto rounded-2xl bg-rose-500/15 border border-rose-500/35 flex items-center justify-center text-rose-700 dark:text-rose-400">
        <ShieldAlert className="w-7 h-7" />
      </div>

      <div className="space-y-2">
        <p className="text-xs font-bold text-rose-700 dark:text-rose-400">
          403 · Permission Denied
        </p>
        <h1 className="text-2xl font-extrabold text-zinc-950 dark:text-white">
          {lang === 'ur'
            ? 'اس صفحے تک رسائی کی اجازت نہیں'
            : 'You do not have access to this route'}
        </h1>
        <p className="text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
          Signed in as{' '}
          <strong className="text-zinc-950 dark:text-white">
            {auth.user?.email || auth.user?.phone}
          </strong>{' '}
          with role{' '}
          <span className="font-mono-num uppercase font-bold">{currentRole}</span>.
          This route requires{' '}
          <span className="font-mono-num uppercase font-bold">
            {access.requiredRoles.join(' or ')}
          </span>
          .
        </p>
      </div>

      <div className="flex flex-col sm:flex-row gap-3 pt-2">
        <button
          type="button"
          onClick={() => onNavigate(fallbackHome)}
          className="flex-1 min-h-[50px] px-5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer"
        >
          Go to My Workspace
        </button>

        <button
          type="button"
          onClick={async () => {
            await auth.signOut();
            onOpenLogin(policy.defaultLoginRole, policy.normalizedPath);
          }}
          className="min-h-[50px] px-5 rounded-2xl bento-tile text-zinc-800 dark:text-slate-200 font-bold text-sm inline-flex items-center justify-center gap-2 cursor-pointer"
        >
          <LogOut className="w-4 h-4" />
          <span>Switch Account</span>
        </button>
      </div>
    </section>
  );
}
