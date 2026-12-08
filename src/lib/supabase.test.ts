import test from 'node:test';
import assert from 'node:assert/strict';
import type { AuthUser, UserRole } from '../types';
import { toE164PakistaniPhone } from './domain';
import {
  canAccessRoute,
  getDefaultHomeForRole,
  getRoutePolicy,
  normalizeRoutePath,
  resolveAuthoritativeRole,
} from './supabase';
import {
  extractBearerToken,
  isSuspiciousProbePath,
  SlidingRateLimiter,
  verifySupabaseBearerToken,
} from './serverAuth';

function makeUser(role: UserRole): AuthUser {
  return {
    id: `user-${role}`,
    name: `Test ${role}`,
    phone: '+92 300-1234567',
    role,
    verifiedAt: '2026-12-05T00:00:00.000Z',
    provider: 'supabase',
    aal: role === 'admin' ? 'aal2' : 'aal1',
  };
}

test('toE164PakistaniPhone converts local and spaced formats to E.164', () => {
  assert.equal(toE164PakistaniPhone('0300-8219402'), '+923008219402');
  assert.equal(toE164PakistaniPhone('+92 321 4455667'), '+923214455667');
  assert.equal(toE164PakistaniPhone('3331234567'), '+923331234567');
  assert.equal(toE164PakistaniPhone('021-3456789'), null);
  assert.equal(toE164PakistaniPhone('invalid'), null);
});

test('resolveAuthoritativeRole never allows fallbackRole to escalate to admin', () => {
  assert.equal(
    resolveAuthoritativeRole({ fallbackRole: 'admin' }),
    'customer'
  );
  assert.equal(
    resolveAuthoritativeRole({ fallbackRole: 'worker' }),
    'worker'
  );
  assert.equal(
    resolveAuthoritativeRole({ appRole: 'admin', fallbackRole: 'customer' }),
    'admin'
  );
  assert.equal(
    resolveAuthoritativeRole({ dbRole: 'admin', appRole: 'customer' }),
    'admin'
  );
  assert.equal(
    resolveAuthoritativeRole({ dbRole: 'worker', fallbackRole: 'customer' }),
    'worker'
  );
});

test('route policies and RBAC guards enforce auth and role boundaries', () => {
  assert.equal(normalizeRoutePath('/customer'), '/customer/home');
  assert.equal(normalizeRoutePath('/worker/'), '/worker/dashboard');

  // Public discovery routes
  for (const pub of ['/', '/login', '/customer/home']) {
    const policy = getRoutePolicy(pub);
    assert.equal(policy.requiresAuth, false);
    assert.deepEqual(canAccessRoute(null, policy), { allowed: true });
  }

  // Protected customer routes
  for (const custPath of [
    '/customer/post-job',
    '/customer/bids/job_123',
    '/customer/active/job_123',
  ]) {
    const policy = getRoutePolicy(custPath);
    assert.equal(policy.requiresAuth, true);
    assert.equal(canAccessRoute(null, policy).allowed, false);
    assert.deepEqual(canAccessRoute(makeUser('worker'), policy), {
      allowed: false,
      reason: 'forbidden_role',
      requiredRoles: ['customer', 'admin'],
    });
    assert.deepEqual(canAccessRoute(makeUser('customer'), policy), {
      allowed: true,
    });
    assert.deepEqual(canAccessRoute(makeUser('admin'), policy), {
      allowed: true,
    });
  }

  // Protected worker routes
  for (const workerPath of [
    '/worker',
    '/worker/dashboard',
    '/worker/bid',
    '/worker/active',
    '/worker/wallet',
    '/worker/kyc',
  ]) {
    const policy = getRoutePolicy(workerPath);
    assert.equal(policy.requiresAuth, true);
    assert.deepEqual(canAccessRoute(null, policy), {
      allowed: false,
      reason: 'unauthenticated',
      requiredRoles: ['worker', 'admin'],
    });
    assert.deepEqual(canAccessRoute(makeUser('customer'), policy), {
      allowed: false,
      reason: 'forbidden_role',
      requiredRoles: ['worker', 'admin'],
    });
    assert.deepEqual(canAccessRoute(makeUser('worker'), policy), {
      allowed: true,
    });
  }

  // Protected admin route + AAL2 MFA step-up
  const adminPolicy = getRoutePolicy('/admin');
  assert.deepEqual(canAccessRoute(makeUser('customer'), adminPolicy), {
    allowed: false,
    reason: 'forbidden_role',
    requiredRoles: ['admin'],
  });
  assert.deepEqual(
    canAccessRoute(makeUser('admin'), adminPolicy, {
      mfaRequiredButMissing: true,
    }),
    {
      allowed: false,
      reason: 'mfa_required',
      requiredRoles: ['admin'],
    }
  );
  assert.deepEqual(
    canAccessRoute(makeUser('admin'), adminPolicy, {
      mfaRequiredButMissing: false,
    }),
    { allowed: true }
  );

  assert.equal(getDefaultHomeForRole('customer'), '/customer/home');
  assert.equal(getDefaultHomeForRole('worker'), '/worker/dashboard');
  assert.equal(getDefaultHomeForRole('admin'), '/admin');
});

test('serverAuth helpers parse Bearer tokens, block probe paths, and rate-limit bursts', () => {
  assert.equal(extractBearerToken('Bearer abc.def.ghi'), 'abc.def.ghi');
  assert.equal(extractBearerToken('bearer   xyz  '), 'xyz');
  assert.equal(extractBearerToken('Basic dXNlcjpwYXNz'), null);
  assert.equal(extractBearerToken(undefined), null);

  assert.equal(isSuspiciousProbePath('/.env'), true);
  assert.equal(isSuspiciousProbePath('/.env.production'), true);
  assert.equal(isSuspiciousProbePath('/.git/config'), true);
  assert.equal(isSuspiciousProbePath('/%2f.env'), true);
  assert.equal(isSuspiciousProbePath('/assets../.env'), true);
  assert.equal(isSuspiciousProbePath('/wp-admin/install.php'), true);
  assert.equal(isSuspiciousProbePath('/backup.sql'), true);
  assert.equal(isSuspiciousProbePath('/customer/home'), false);
  assert.equal(isSuspiciousProbePath('/api/health'), false);

  const limiter = new SlidingRateLimiter(2, 10_000);
  assert.equal(limiter.check('1.2.3.4', 1000).allowed, true);
  assert.equal(limiter.check('1.2.3.4', 2000).allowed, true);
  const blocked = limiter.check('1.2.3.4', 3000);
  assert.equal(blocked.allowed, false);
  assert.ok(blocked.retryAfterSec >= 1);
  assert.equal(limiter.check('1.2.3.4', 12_000).allowed, true);
});

test('verifySupabaseBearerToken rejects invalid JWTs and extracts verified claims', async () => {
  const payloadB64 = Buffer.from(JSON.stringify({ aal: 'aal2' })).toString(
    'base64url'
  );
  const fakeJwt = `header.${payloadB64}.sig`;

  const mockValidClient = {
    auth: {
      getUser: async (token: string) => {
        if (token !== fakeJwt) {
          return { data: { user: null }, error: { message: 'Invalid JWT' } };
        }
        return {
          data: {
            user: {
              id: 'uuid-admin-1',
              email: 'ops@ustadplace.pk',
              phone: '+923001234567',
              app_metadata: { role: 'admin' },
              user_metadata: { requested_role: 'customer' },
              factors: [{ status: 'verified' }],
            },
          },
          error: null,
        };
      },
    },
  } as unknown as Parameters<typeof verifySupabaseBearerToken>[1];

  const badRes = await verifySupabaseBearerToken('bad-token', mockValidClient);
  assert.equal(badRes.ok, false);
  if (!badRes.ok) {
    assert.equal(badRes.status, 401);
  }

  const okRes = await verifySupabaseBearerToken(fakeJwt, mockValidClient);
  assert.equal(okRes.ok, true);
  if (okRes.ok) {
    assert.equal(okRes.user.id, 'uuid-admin-1');
    assert.equal(okRes.user.role, 'admin');
    assert.equal(okRes.user.aal, 'aal2');
    assert.equal(okRes.user.mfaEnrolled, true);
  }
});
