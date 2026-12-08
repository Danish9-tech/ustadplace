import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import type { AuthUser, UserRole } from '../types';

function readViteEnv(key: string): string {
  if (typeof import.meta !== 'undefined' && import.meta.env) {
    const val = (import.meta.env as Record<string, string | undefined>)[key];
    if (typeof val === 'string') return val.trim();
  }
  return '';
}

const supabaseUrl = readViteEnv('VITE_SUPABASE_URL');
const supabaseKey =
  readViteEnv('VITE_SUPABASE_PUBLISHABLE_KEY') ||
  readViteEnv('VITE_SUPABASE_ANON_KEY');

export const SUPABASE_CONFIG = {
  url: supabaseUrl,
  anonKey: supabaseKey,
  isConfigured: Boolean(supabaseUrl && supabaseKey),
};

export const supabase: SupabaseClient | null = SUPABASE_CONFIG.isConfigured
  ? createClient(SUPABASE_CONFIG.url, SUPABASE_CONFIG.anonKey, {
      auth: {
        flowType: 'pkce',
        detectSessionInUrl: true,
        persistSession: true,
        autoRefreshToken: true,
      },
    })
  : null;

export function isSupabaseConfigured(): boolean {
  return Boolean(supabase);
}

export async function getCurrentAccessToken(): Promise<string | null> {
  if (!supabase) return null;
  try {
    const { data, error } = await supabase.auth.getSession();
    if (error) return null;
    return data.session?.access_token ?? null;
  } catch {
    return null;
  }
}

/**
 * Authoritative role resolution.
 * Never trusts mutable user_metadata for privilege elevation (especially 'admin').
 */
export function resolveAuthoritativeRole(params: {
  appRole?: unknown;
  dbRole?: unknown;
  fallbackRole?: UserRole;
}): UserRole {
  const { appRole, dbRole, fallbackRole } = params;
  if (appRole === 'admin' || dbRole === 'admin') {
    return 'admin';
  }
  if (dbRole === 'worker' || appRole === 'worker') {
    return 'worker';
  }
  if (dbRole === 'customer' || appRole === 'customer') {
    return 'customer';
  }
  if (fallbackRole === 'worker') {
    return 'worker';
  }
  return 'customer';
}

export interface RoutePolicy {
  normalizedPath: string;
  section: 'home' | 'customer' | 'worker' | 'admin' | 'auth';
  requiresAuth: boolean;
  allowedRoles: UserRole[];
  defaultLoginRole: UserRole;
  requireMfaIfEnrolled: boolean;
}

export type RouteAccessResult =
  | { allowed: true }
  | {
      allowed: false;
      reason: 'unauthenticated' | 'forbidden_role' | 'mfa_required';
      requiredRoles: UserRole[];
    };

export function normalizeRoutePath(pathname: string): string {
  let clean = (pathname || '/').split('?')[0].split('#')[0] || '/';
  if (clean.length > 1 && clean.endsWith('/')) {
    clean = clean.slice(0, -1);
  }
  if (clean === '/customer') return '/customer/home';
  if (clean === '/worker') return '/worker/dashboard';
  return clean;
}

export function getRoutePolicy(pathname: string): RoutePolicy {
  const normalizedPath = normalizeRoutePath(pathname);

  if (normalizedPath === '/login') {
    return {
      normalizedPath,
      section: 'auth',
      requiresAuth: false,
      allowedRoles: ['customer', 'worker', 'admin'],
      defaultLoginRole: 'customer',
      requireMfaIfEnrolled: false,
    };
  }

  if (normalizedPath === '/admin' || normalizedPath.startsWith('/admin/')) {
    return {
      normalizedPath,
      section: 'admin',
      requiresAuth: true,
      allowedRoles: ['admin'],
      defaultLoginRole: 'admin',
      requireMfaIfEnrolled: true,
    };
  }

  if (normalizedPath.startsWith('/worker')) {
    return {
      normalizedPath,
      section: 'worker',
      requiresAuth: true,
      allowedRoles: ['worker', 'admin'],
      defaultLoginRole: 'worker',
      requireMfaIfEnrolled: false,
    };
  }

  if (
    normalizedPath === '/customer/post-job' ||
    normalizedPath.startsWith('/customer/bids/') ||
    normalizedPath.startsWith('/customer/active/')
  ) {
    return {
      normalizedPath,
      section: 'customer',
      requiresAuth: true,
      allowedRoles: ['customer', 'admin'],
      defaultLoginRole: 'customer',
      requireMfaIfEnrolled: false,
    };
  }

  if (normalizedPath === '/customer/home') {
    return {
      normalizedPath,
      section: 'customer',
      requiresAuth: false,
      allowedRoles: ['customer', 'worker', 'admin'],
      defaultLoginRole: 'customer',
      requireMfaIfEnrolled: false,
    };
  }

  return {
    normalizedPath,
    section: 'home',
    requiresAuth: false,
    allowedRoles: ['customer', 'worker', 'admin'],
    defaultLoginRole: 'customer',
    requireMfaIfEnrolled: false,
  };
}

export function canAccessRoute(
  user: AuthUser | null,
  policy: RoutePolicy,
  options?: { mfaRequiredButMissing?: boolean }
): RouteAccessResult {
  if (!policy.requiresAuth) {
    return { allowed: true };
  }

  if (!user) {
    return {
      allowed: false,
      reason: 'unauthenticated',
      requiredRoles: policy.allowedRoles,
    };
  }

  if (!policy.allowedRoles.includes(user.role)) {
    return {
      allowed: false,
      reason: 'forbidden_role',
      requiredRoles: policy.allowedRoles,
    };
  }

  if (policy.requireMfaIfEnrolled && options?.mfaRequiredButMissing) {
    return {
      allowed: false,
      reason: 'mfa_required',
      requiredRoles: policy.allowedRoles,
    };
  }

  return { allowed: true };
}

export function getDefaultHomeForRole(role?: UserRole): string {
  if (role === 'admin') return '/admin';
  if (role === 'worker') return '/worker/dashboard';
  return '/customer/home';
}
