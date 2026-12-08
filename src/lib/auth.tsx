import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from 'react';
import type { Session, User } from '@supabase/supabase-js';
import type { AuthUser, UserRole } from '../types';
import { normalizePakistaniPhone, toE164PakistaniPhone } from './domain';
import { marketplaceStore, useMarketplaceStore } from './store';
import {
  isSupabaseConfigured,
  resolveAuthoritativeRole,
  supabase,
} from './supabase';
import { subscribeToMarketplaceRealtime } from './supabaseMarketplace';

export interface MfaStatus {
  currentLevel: 'aal1' | 'aal2' | null;
  nextLevel: 'aal1' | 'aal2' | null;
  mfaRequiredButMissing: boolean;
}

export interface AuthActionResult {
  ok: boolean;
  error?: string;
  requiresEmailConfirmation?: boolean;
  rateLimitedSeconds?: number;
  user?: AuthUser;
}

interface AuthContextValue {
  user: AuthUser | null;
  session: Session | null;
  loading: boolean;
  mode: 'supabase' | 'demo';
  mfaStatus: MfaStatus;
  rateLimitUntilMs: number | null;
  clearRateLimit: () => void;
  sendPhoneOtp: (params: {
    phone: string;
    name?: string;
    role: UserRole;
  }) => Promise<AuthActionResult>;
  verifyPhoneOtp: (params: {
    phone: string;
    token: string;
    name?: string;
    role: UserRole;
  }) => Promise<AuthActionResult>;
  sendLinkPhoneOtp: (phone: string) => Promise<AuthActionResult>;
  verifyLinkPhoneOtp: (
    phone: string,
    token: string
  ) => Promise<AuthActionResult>;
  signInWithEmailPassword: (params: {
    email: string;
    password: string;
  }) => Promise<AuthActionResult>;
  signUpWithEmailPassword: (params: {
    email: string;
    password: string;
    name?: string;
    role: UserRole;
  }) => Promise<AuthActionResult>;
  sendEmailOtp: (params: {
    email: string;
    name?: string;
    role: UserRole;
  }) => Promise<AuthActionResult>;
  verifyEmailOtp: (params: {
    email: string;
    token: string;
    name?: string;
    role: UserRole;
  }) => Promise<AuthActionResult>;
  signInDemo: (params: {
    name?: string;
    phone?: string;
    email?: string;
    role: UserRole;
  }) => AuthActionResult;
  verifyAdminTotp: (code: string) => Promise<AuthActionResult>;
  updateProfileName: (fullName: string) => Promise<AuthActionResult>;
  signOut: () => Promise<void>;
  refreshAuth: () => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | null>(null);

function extractRateLimitSeconds(err: unknown): number | null {
  if (!err || typeof err !== 'object') return null;
  const record = err as { status?: number; message?: string };
  const msg = (record.message || '').toLowerCase();
  if (
    record.status === 429 ||
    msg.includes('rate limit') ||
    msg.includes('too many requests') ||
    msg.includes('for security purposes')
  ) {
    const match = msg.match(/(\d+)\s*second/);
    return match ? Math.max(10, Math.min(300, Number(match[1]))) : 60;
  }
  return null;
}

function safeNonAdminRole(role?: UserRole): 'customer' | 'worker' {
  return role === 'worker' ? 'worker' : 'customer';
}

async function hydrateSupabaseAuthUser(
  supaUser: User,
  fallbackRole?: UserRole,
  fallbackName?: string
): Promise<{ authUser: AuthUser; mfaStatus: MfaStatus }> {
  const client = supabase!;
  let dbRole: unknown;
  let dbName: string | undefined;
  let dbPhone: string | undefined;

  try {
    const { data: profile } = await client
      .from('profiles')
      .select('full_name, phone, role')
      .eq('id', supaUser.id)
      .maybeSingle();

    if (profile) {
      dbRole = profile.role;
      dbName = typeof profile.full_name === 'string' ? profile.full_name : undefined;
      dbPhone = typeof profile.phone === 'string' ? profile.phone : undefined;
    } else {
      const requestedRaw = supaUser.user_metadata?.requested_role;
      const safeInitialRole = safeNonAdminRole(
        requestedRaw === 'worker' || fallbackRole === 'worker'
          ? 'worker'
          : 'customer'
      );
      const displayName =
        (typeof supaUser.user_metadata?.full_name === 'string' &&
          supaUser.user_metadata.full_name.trim()) ||
        fallbackName?.trim() ||
        (safeInitialRole === 'worker' ? 'Karachi Technician' : 'Karachi Homeowner');
      const phoneValue =
        supaUser.phone ||
        normalizePakistaniPhone(
          typeof supaUser.user_metadata?.phone === 'string'
            ? supaUser.user_metadata.phone
            : ''
        ) ||
        `user-${supaUser.id.slice(0, 8)}`;

      await client.from('profiles').upsert(
        {
          id: supaUser.id,
          full_name: displayName,
          phone: phoneValue,
          role: safeInitialRole,
        },
        { onConflict: 'id' }
      );
      dbRole = safeInitialRole;
      dbName = displayName;
      dbPhone = phoneValue;
    }
  } catch {
    // Profiles table may not be provisioned yet in a fresh Supabase project;
    // fall back to verified app_metadata / non-admin onboarding choice.
  }

  let currentLevel: 'aal1' | 'aal2' | null = null;
  let nextLevel: 'aal1' | 'aal2' | null = null;
  try {
    const { data: aalData } =
      await client.auth.mfa.getAuthenticatorAssuranceLevel();
    currentLevel =
      aalData?.currentLevel === 'aal2'
        ? 'aal2'
        : aalData?.currentLevel === 'aal1'
        ? 'aal1'
        : null;
    nextLevel =
      aalData?.nextLevel === 'aal2'
        ? 'aal2'
        : aalData?.nextLevel === 'aal1'
        ? 'aal1'
        : null;
  } catch {
    // ignore if MFA API unavailable
  }

  const resolvedRole = resolveAuthoritativeRole({
    appRole: supaUser.app_metadata?.role,
    dbRole,
    fallbackRole: safeNonAdminRole(
      supaUser.user_metadata?.requested_role === 'worker'
        ? 'worker'
        : fallbackRole
    ),
  });

  const phoneDisplay = supaUser.phone
    ? normalizePakistaniPhone(supaUser.phone)
    : dbPhone && !dbPhone.startsWith('user-')
    ? normalizePakistaniPhone(dbPhone)
    : supaUser.email || 'Verified User';

  const nonEmailName = (raw: unknown): string | undefined => {
    if (typeof raw !== 'string') return undefined;
    const trimmed = raw.trim();
    if (!trimmed || trimmed.includes('@')) return undefined;
    return trimmed;
  };

  const resolvedName =
    nonEmailName(dbName) ||
    nonEmailName(supaUser.user_metadata?.full_name) ||
    nonEmailName(fallbackName) ||
    (resolvedRole === 'admin'
      ? 'UstadPlace Admin'
      : resolvedRole === 'worker'
      ? 'Karachi Technician'
      : 'Karachi Homeowner');

  const authUser: AuthUser = {
    id: supaUser.id,
    phone: phoneDisplay,
    email: supaUser.email ?? undefined,
    name: resolvedName,
    role: resolvedRole,
    verifiedAt: supaUser.confirmed_at || new Date().toISOString(),
    provider: 'supabase',
    aal: currentLevel ?? 'aal1',
  };

  return {
    authUser,
    mfaStatus: {
      currentLevel,
      nextLevel,
      mfaRequiredButMissing: currentLevel === 'aal1' && nextLevel === 'aal2',
    },
  };
}

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const storeState = useMarketplaceStore();
  const configured = isSupabaseConfigured();

  const [session, setSession] = useState<Session | null>(null);
  const [supabaseUser, setSupabaseUser] = useState<AuthUser | null>(null);
  const [loading, setLoading] = useState<boolean>(configured);
  const [rateLimitUntilMs, setRateLimitUntilMs] = useState<number | null>(null);
  const [mfaStatus, setMfaStatus] = useState<MfaStatus>({
    currentLevel: null,
    nextLevel: null,
    mfaRequiredButMissing: false,
  });

  const applyRateLimitIfNeeded = useCallback((err: unknown): number | undefined => {
    const seconds = extractRateLimitSeconds(err);
    if (seconds) {
      setRateLimitUntilMs(Date.now() + seconds * 1000);
      return seconds;
    }
    return undefined;
  }, []);

  const refreshAuth = useCallback(async () => {
    if (!supabase) {
      setLoading(false);
      return;
    }
    setLoading(true);
    try {
      // Server-validated user check (more trustworthy than cached getSession alone)
      const [{ data: userData, error: userErr }, { data: sessionData }] =
        await Promise.all([supabase.auth.getUser(), supabase.auth.getSession()]);

      if (userErr || !userData?.user) {
        setSession(null);
        setSupabaseUser(null);
        setMfaStatus({
          currentLevel: null,
          nextLevel: null,
          mfaRequiredButMissing: false,
        });
        marketplaceStore.setAuthUser(null);
        void marketplaceStore.syncFromSupabase({});
      } else {
        setSession(sessionData?.session ?? null);
        const hydrated = await hydrateSupabaseAuthUser(userData.user);
        setSupabaseUser(hydrated.authUser);
        setMfaStatus(hydrated.mfaStatus);
        marketplaceStore.setAuthUser(hydrated.authUser);
        void marketplaceStore.syncFromSupabase({
          userId: hydrated.authUser.id,
          role: hydrated.authUser.role,
        });
      }
    } catch {
      setSession(null);
      setSupabaseUser(null);
    } finally {
      setLoading(false);
      if (
        typeof window !== 'undefined' &&
        new URLSearchParams(window.location.search).has('code')
      ) {
        window.history.replaceState({}, '', window.location.pathname || '/');
      }
    }
  }, []);

  useEffect(() => {
    if (!supabase) {
      setLoading(false);
      return;
    }

    let active = true;
    void refreshAuth();

    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange(async (_event, nextSession) => {
      if (!active) return;
      setSession(nextSession);
      if (!nextSession?.user) {
        setSupabaseUser(null);
        setMfaStatus({
          currentLevel: null,
          nextLevel: null,
          mfaRequiredButMissing: false,
        });
        marketplaceStore.setAuthUser(null);
        setLoading(false);
        void marketplaceStore.syncFromSupabase({});
        return;
      }

      const hydrated = await hydrateSupabaseAuthUser(nextSession.user);
      if (!active) return;
      setSupabaseUser(hydrated.authUser);
      setMfaStatus(hydrated.mfaStatus);
      marketplaceStore.setAuthUser(hydrated.authUser);
      setLoading(false);
      void marketplaceStore.syncFromSupabase({
        userId: hydrated.authUser.id,
        role: hydrated.authUser.role,
      });
    });

    const unsubscribeRealtime = subscribeToMarketplaceRealtime(() => {
      if (!active) return;
      void marketplaceStore.syncFromSupabase();
    });

    return () => {
      active = false;
      subscription.unsubscribe();
      unsubscribeRealtime();
    };
  }, [refreshAuth]);

  const sendPhoneOtp = useCallback(
    async ({
      phone,
      name,
      role,
    }: {
      phone: string;
      name?: string;
      role: UserRole;
    }): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const e164 = toE164PakistaniPhone(phone);
      if (!e164) {
        return {
          ok: false,
          error:
            'Enter a valid Pakistani mobile number (+92 3XX-XXXXXXX or 03XX-XXXXXXX).',
        };
      }
      const { error } = await supabase.auth.signInWithOtp({
        phone: e164,
        options: {
          shouldCreateUser: true,
          data: {
            full_name: name?.trim() || undefined,
            requested_role: safeNonAdminRole(role),
          },
        },
      });
      if (error) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return { ok: false, error: error.message, rateLimitedSeconds };
      }
      return { ok: true };
    },
    [applyRateLimitIfNeeded]
  );

  const verifyPhoneOtp = useCallback(
    async ({
      phone,
      token,
      name,
      role,
    }: {
      phone: string;
      token: string;
      name?: string;
      role: UserRole;
    }): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const e164 = toE164PakistaniPhone(phone);
      if (!e164) {
        return { ok: false, error: 'Invalid Pakistani phone number.' };
      }
      const { data, error } = await supabase.auth.verifyOtp({
        phone: e164,
        token: token.trim(),
        type: 'sms',
      });
      if (error || !data.user) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return {
          ok: false,
          error: error?.message || 'OTP verification failed.',
          rateLimitedSeconds,
        };
      }
      const hydrated = await hydrateSupabaseAuthUser(data.user, role, name);
      setSession(data.session ?? null);
      setSupabaseUser(hydrated.authUser);
      setMfaStatus(hydrated.mfaStatus);
      marketplaceStore.setAuthUser(hydrated.authUser);
      return { ok: true, user: hydrated.authUser };
    },
    [applyRateLimitIfNeeded]
  );

  const sendLinkPhoneOtp = useCallback(
    async (phone: string): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const e164 = toE164PakistaniPhone(phone);
      if (!e164) {
        return {
          ok: false,
          error:
            'Enter a valid Pakistani mobile number (+92 3XX-XXXXXXX or 03XX-XXXXXXX).',
        };
      }
      const { error } = await supabase.auth.updateUser({ phone: e164 });
      if (error) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return { ok: false, error: error.message, rateLimitedSeconds };
      }
      return { ok: true };
    },
    [applyRateLimitIfNeeded]
  );

  const verifyLinkPhoneOtp = useCallback(
    async (phone: string, token: string): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const e164 = toE164PakistaniPhone(phone);
      if (!e164) {
        return { ok: false, error: 'Invalid Pakistani phone number.' };
      }
      const { data, error } = await supabase.auth.verifyOtp({
        phone: e164,
        token: token.trim(),
        type: 'phone_change',
      });
      if (error || !data.user) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return {
          ok: false,
          error: error?.message || 'Phone OTP verification failed.',
          rateLimitedSeconds,
        };
      }
      await supabase
        .from('profiles')
        .update({ phone: normalizePakistaniPhone(e164) })
        .eq('id', data.user.id);
      const hydrated = await hydrateSupabaseAuthUser(data.user);
      setSession(data.session ?? null);
      setSupabaseUser(hydrated.authUser);
      setMfaStatus(hydrated.mfaStatus);
      marketplaceStore.setAuthUser(hydrated.authUser);
      return { ok: true, user: hydrated.authUser };
    },
    [applyRateLimitIfNeeded]
  );

  const signInWithEmailPassword = useCallback(
    async ({
      email,
      password,
    }: {
      email: string;
      password: string;
    }): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const { data, error } = await supabase.auth.signInWithPassword({
        email: email.trim().toLowerCase(),
        password,
      });
      if (error || !data.user) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return {
          ok: false,
          error: error?.message || 'Invalid email or password.',
          rateLimitedSeconds,
        };
      }
      const hydrated = await hydrateSupabaseAuthUser(data.user);
      setSession(data.session ?? null);
      setSupabaseUser(hydrated.authUser);
      setMfaStatus(hydrated.mfaStatus);
      marketplaceStore.setAuthUser(hydrated.authUser);
      return { ok: true, user: hydrated.authUser };
    },
    [applyRateLimitIfNeeded]
  );

  const signUpWithEmailPassword = useCallback(
    async ({
      email,
      password,
      name,
      role,
    }: {
      email: string;
      password: string;
      name?: string;
      role: UserRole;
    }): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const redirectTo =
        typeof window !== 'undefined' ? window.location.origin : undefined;
      const { data, error } = await supabase.auth.signUp({
        email: email.trim().toLowerCase(),
        password,
        options: {
          emailRedirectTo: redirectTo,
          data: {
            full_name: name?.trim() || undefined,
            requested_role: safeNonAdminRole(role),
          },
        },
      });
      if (error) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return { ok: false, error: error.message, rateLimitedSeconds };
      }
      if (!data.session && data.user) {
        return { ok: true, requiresEmailConfirmation: true };
      }
      if (data.user) {
        const hydrated = await hydrateSupabaseAuthUser(data.user, role, name);
        setSession(data.session ?? null);
        setSupabaseUser(hydrated.authUser);
        setMfaStatus(hydrated.mfaStatus);
        marketplaceStore.setAuthUser(hydrated.authUser);
        return { ok: true, user: hydrated.authUser };
      }
      return { ok: true, requiresEmailConfirmation: true };
    },
    [applyRateLimitIfNeeded]
  );

  const sendEmailOtp = useCallback(
    async ({
      email,
      name,
      role,
    }: {
      email: string;
      name?: string;
      role: UserRole;
    }): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const redirectTo =
        typeof window !== 'undefined' ? window.location.origin : undefined;
      const { error } = await supabase.auth.signInWithOtp({
        email: email.trim().toLowerCase(),
        options: {
          shouldCreateUser: true,
          emailRedirectTo: redirectTo,
          data: {
            full_name: name?.trim() || undefined,
            requested_role: safeNonAdminRole(role),
          },
        },
      });
      if (error) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return { ok: false, error: error.message, rateLimitedSeconds };
      }
      return { ok: true };
    },
    [applyRateLimitIfNeeded]
  );

  const verifyEmailOtp = useCallback(
    async ({
      email,
      token,
      name,
      role,
    }: {
      email: string;
      token: string;
      name?: string;
      role: UserRole;
    }): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const { data, error } = await supabase.auth.verifyOtp({
        email: email.trim().toLowerCase(),
        token: token.trim(),
        type: 'email',
      });
      if (error || !data.user) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return {
          ok: false,
          error: error?.message || 'Email OTP verification failed.',
          rateLimitedSeconds,
        };
      }
      const hydrated = await hydrateSupabaseAuthUser(data.user, role, name);
      setSession(data.session ?? null);
      setSupabaseUser(hydrated.authUser);
      setMfaStatus(hydrated.mfaStatus);
      marketplaceStore.setAuthUser(hydrated.authUser);
      return { ok: true, user: hydrated.authUser };
    },
    [applyRateLimitIfNeeded]
  );

  const verifyAdminTotp = useCallback(
    async (code: string): Promise<AuthActionResult> => {
      if (!supabase) {
        return { ok: false, error: 'Supabase is not configured.' };
      }
      const { data: factorsData, error: factorsErr } =
        await supabase.auth.mfa.listFactors();
      if (factorsErr) {
        return { ok: false, error: factorsErr.message };
      }
      const totpFactor = factorsData?.totp?.find((f) => f.status === 'verified');
      if (!totpFactor) {
        return {
          ok: false,
          error: 'No verified TOTP authenticator factor found on this admin account.',
        };
      }
      const { error } = await supabase.auth.mfa.challengeAndVerify({
        factorId: totpFactor.id,
        code: code.trim(),
      });
      if (error) {
        const rateLimitedSeconds = applyRateLimitIfNeeded(error);
        return { ok: false, error: error.message, rateLimitedSeconds };
      }
      await refreshAuth();
      return { ok: true };
    },
    [applyRateLimitIfNeeded, refreshAuth]
  );

  const signInDemo = useCallback(
    ({
      name,
      phone,
      email,
      role,
    }: {
      name?: string;
      phone?: string;
      email?: string;
      role: UserRole;
    }): AuthActionResult => {
      const id =
        typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function'
          ? `demo-${crypto.randomUUID()}`
          : 'demo-user';
      const defaultName =
        role === 'admin'
          ? 'Karachi Ops Admin'
          : role === 'worker'
          ? 'Karachi Technician'
          : 'Karachi Homeowner';
      const demoUser: AuthUser = {
        id,
        name: name?.trim() || defaultName,
        phone: normalizePakistaniPhone(phone || '+92 300-8219402'),
        email: email?.trim() || undefined,
        role,
        verifiedAt: new Date().toISOString(),
        provider: 'demo',
        aal: role === 'admin' ? 'aal2' : 'aal1',
      };
      marketplaceStore.setAuthUser(demoUser);
      return { ok: true, user: demoUser };
    },
    []
  );

  const updateProfileName = useCallback(
    async (fullName: string): Promise<AuthActionResult> => {
      const trimmed = fullName.trim();
      if (trimmed.length < 2) {
        return { ok: false, error: 'Please enter at least 2 characters.' };
      }
      if (trimmed.includes('@')) {
        return {
          ok: false,
          error: 'Please enter your name, not an email address.',
        };
      }
      if (!configured || !supabase || !supabaseUser) {
        if (!storeState.authUser) {
          return { ok: false, error: 'Sign in first to update your name.' };
        }
        const updated = { ...storeState.authUser, name: trimmed };
        marketplaceStore.setAuthUser(updated);
        return { ok: true, user: updated };
      }

      const { error } = await supabase
        .from('profiles')
        .update({ full_name: trimmed })
        .eq('id', supabaseUser.id);
      if (error) {
        return { ok: false, error: error.message };
      }
      await supabase.auth.updateUser({ data: { full_name: trimmed } });
      const updatedUser: AuthUser = { ...supabaseUser, name: trimmed };
      setSupabaseUser(updatedUser);
      marketplaceStore.setAuthUser(updatedUser);
      return { ok: true, user: updatedUser };
    },
    [configured, supabaseUser, storeState.authUser]
  );

  const signOut = useCallback(async () => {
    if (supabase) {
      await supabase.auth.signOut();
    }
    setSession(null);
    setSupabaseUser(null);
    setMfaStatus({
      currentLevel: null,
      nextLevel: null,
      mfaRequiredButMissing: false,
    });
    marketplaceStore.setAuthUser(null);
  }, []);

  const value = useMemo<AuthContextValue>(() => {
    const activeUser = configured ? supabaseUser : storeState.authUser;
    return {
      user: activeUser,
      session,
      loading,
      mode: configured ? 'supabase' : 'demo',
      mfaStatus,
      rateLimitUntilMs,
      clearRateLimit: () => setRateLimitUntilMs(null),
      sendPhoneOtp,
      verifyPhoneOtp,
      sendLinkPhoneOtp,
      verifyLinkPhoneOtp,
      signInWithEmailPassword,
      signUpWithEmailPassword,
      sendEmailOtp,
      verifyEmailOtp,
      signInDemo,
      verifyAdminTotp,
      updateProfileName,
      signOut,
      refreshAuth,
    };
  }, [
    configured,
    supabaseUser,
    storeState.authUser,
    session,
    loading,
    mfaStatus,
    rateLimitUntilMs,
    sendPhoneOtp,
    verifyPhoneOtp,
    sendLinkPhoneOtp,
    verifyLinkPhoneOtp,
    signInWithEmailPassword,
    signUpWithEmailPassword,
    sendEmailOtp,
    verifyEmailOtp,
    signInDemo,
    verifyAdminTotp,
    updateProfileName,
    signOut,
    refreshAuth,
  ]);

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth must be used inside an AuthProvider.');
  }
  return ctx;
}
