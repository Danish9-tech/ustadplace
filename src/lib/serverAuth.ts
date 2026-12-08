import { createClient, type SupabaseClient, type User } from '@supabase/supabase-js';
import type { UserRole } from '../types';
import { resolveAuthoritativeRole } from './supabase';

export interface VerifiedServerUser {
  id: string;
  email?: string;
  phone?: string;
  role: UserRole;
  aal: 'aal1' | 'aal2';
  mfaEnrolled: boolean;
}

export function extractBearerToken(authHeader?: string): string | null {
  if (!authHeader || typeof authHeader !== 'string') return null;
  const trimmed = authHeader.trim();
  if (!/^Bearer\s+/i.test(trimmed)) return null;
  const token = trimmed.replace(/^Bearer\s+/i, '').trim();
  if (!token || token.length > 8192) return null;
  return token;
}

const PROBE_PREFIXES = [
  '/.env',
  '/.git',
  '/.aws',
  '/.ssh',
  '/wp-admin',
  '/wp-login',
  '/xmlrpc.php',
  '/phpinfo',
  '/actuator',
  '/server-status',
];

const PROBE_EXTENSIONS = ['.env', '.sql', '.bak', '.old', '.swp', '.php'];

export function isSuspiciousProbePath(rawPath: string): boolean {
  if (!rawPath || typeof rawPath !== 'string') return false;
  const lower = rawPath.split('?')[0].toLowerCase();
  if (lower.includes('..') || lower.includes('%2f') || lower.includes('%5c')) {
    return true;
  }
  let decoded = lower;
  try {
    decoded = decodeURIComponent(lower);
  } catch {
    return true;
  }
  if (decoded.includes('..')) return true;
  if (PROBE_PREFIXES.some((prefix) => decoded === prefix || decoded.startsWith(`${prefix}/`) || decoded.startsWith(`${prefix}.`))) {
    return true;
  }
  if (PROBE_EXTENSIONS.some((ext) => decoded.endsWith(ext))) {
    return true;
  }
  return false;
}

interface RateBucket {
  count: number;
  resetAt: number;
}

export class SlidingRateLimiter {
  private buckets = new Map<string, RateBucket>();

  constructor(
    private readonly maxRequests: number = 60,
    private readonly windowMs: number = 60_000
  ) {}

  check(key: string, nowMs: number = Date.now()): {
    allowed: boolean;
    retryAfterSec: number;
    remaining: number;
  } {
    const safeKey = (key || 'unknown').slice(0, 128);
    const existing = this.buckets.get(safeKey);
    if (!existing || existing.resetAt <= nowMs) {
      this.buckets.set(safeKey, { count: 1, resetAt: nowMs + this.windowMs });
      return {
        allowed: true,
        retryAfterSec: 0,
        remaining: Math.max(0, this.maxRequests - 1),
      };
    }

    if (existing.count >= this.maxRequests) {
      return {
        allowed: false,
        retryAfterSec: Math.max(1, Math.ceil((existing.resetAt - nowMs) / 1000)),
        remaining: 0,
      };
    }

    existing.count += 1;
    return {
      allowed: true,
      retryAfterSec: 0,
      remaining: Math.max(0, this.maxRequests - existing.count),
    };
  }
}

let cachedServerClient: SupabaseClient | null | undefined;

export function getSupabaseServerClient(): SupabaseClient | null {
  if (cachedServerClient !== undefined) return cachedServerClient;
  const url = (
    process.env.SUPABASE_URL ||
    process.env.VITE_SUPABASE_URL ||
    ''
  ).trim();
  const key = (
    process.env.SUPABASE_ANON_KEY ||
    process.env.VITE_SUPABASE_PUBLISHABLE_KEY ||
    process.env.VITE_SUPABASE_ANON_KEY ||
    ''
  ).trim();

  if (!url || !key) {
    cachedServerClient = null;
    return null;
  }

  cachedServerClient = createClient(url, key, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
      detectSessionInUrl: false,
    },
  });
  return cachedServerClient;
}

function decodeJwtPayloadUnsafe(token: string): Record<string, unknown> | null {
  try {
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    const base64 = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    const json = Buffer.from(base64, 'base64').toString('utf8');
    const parsed = JSON.parse(json);
    return parsed && typeof parsed === 'object'
      ? (parsed as Record<string, unknown>)
      : null;
  } catch {
    return null;
  }
}

export async function verifySupabaseBearerToken(
  token: string,
  client: SupabaseClient | null = getSupabaseServerClient()
): Promise<{ ok: true; user: VerifiedServerUser } | { ok: false; status: number; error: string }> {
  if (!client) {
    return {
      ok: false,
      status: 503,
      error: 'Supabase authentication is not configured on the server.',
    };
  }

  // Always verify token authenticity directly with Supabase Auth server
  const { data, error } = await client.auth.getUser(token);
  if (error || !data?.user) {
    return {
      ok: false,
      status: 401,
      error: 'Invalid or expired authentication token.',
    };
  }

  const supaUser: User = data.user;

  // Query profile role as the authenticated caller (RLS enforced)
  let dbRole: unknown;
  try {
    const url = (
      process.env.SUPABASE_URL ||
      process.env.VITE_SUPABASE_URL ||
      ''
    ).trim();
    const key = (
      process.env.SUPABASE_ANON_KEY ||
      process.env.VITE_SUPABASE_PUBLISHABLE_KEY ||
      process.env.VITE_SUPABASE_ANON_KEY ||
      ''
    ).trim();
    if (url && key) {
      const userScoped = createClient(url, key, {
        auth: {
          persistSession: false,
          autoRefreshToken: false,
          detectSessionInUrl: false,
        },
        global: {
          headers: { Authorization: `Bearer ${token}` },
        },
      });
      const { data: profile } = await userScoped
        .from('profiles')
        .select('role')
        .eq('id', supaUser.id)
        .maybeSingle();
      dbRole = profile?.role;
    }
  } catch {
    // ignore if profile lookup unavailable
  }

  const role = resolveAuthoritativeRole({
    appRole: supaUser.app_metadata?.role,
    dbRole,
    fallbackRole:
      supaUser.user_metadata?.requested_role === 'worker' ? 'worker' : 'customer',
  });

  // Safe to inspect AAL from verified token payload AFTER getUser(token) succeeded
  const payload = decodeJwtPayloadUnsafe(token);
  const aal = payload?.aal === 'aal2' ? 'aal2' : 'aal1';
  const mfaEnrolled = Array.isArray(supaUser.factors)
    ? supaUser.factors.some((f) => f.status === 'verified')
    : false;

  return {
    ok: true,
    user: {
      id: supaUser.id,
      email: supaUser.email ?? undefined,
      phone: supaUser.phone ?? undefined,
      role,
      aal,
      mfaEnrolled,
    },
  };
}
