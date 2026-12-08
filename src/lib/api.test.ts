import test from 'node:test';
import assert from 'node:assert/strict';
import { buildApiUrl, normalizeApiBaseUrl } from './api';
import { isAllowedCorsOrigin } from './cors';
import { findNearestKarachiNeighborhood } from './devicePermissions';

test('buildApiUrl supports relative web paths and Capacitor HTTPS API base URLs', () => {
  assert.equal(buildApiUrl('/api/analyze-job', ''), '/api/analyze-job');
  assert.equal(buildApiUrl('api/health', ''), '/api/health');
  assert.equal(
    buildApiUrl('/api/analyze-job', 'https://api.ustadplace.pk/'),
    'https://api.ustadplace.pk/api/analyze-job'
  );
  assert.equal(
    buildApiUrl('api/health', 'https://api.ustadplace.pk///'),
    'https://api.ustadplace.pk/api/health'
  );
  // Reject non-http(s) schemes safely
  assert.equal(normalizeApiBaseUrl('javascript:alert(1)'), '');
});

test('isAllowedCorsOrigin permits Capacitor iOS/Android, localhost, and configured web origins', () => {
  assert.equal(isAllowedCorsOrigin(undefined), true);
  assert.equal(isAllowedCorsOrigin('capacitor://localhost'), true);
  assert.equal(isAllowedCorsOrigin('ionic://localhost'), true);
  assert.equal(isAllowedCorsOrigin('http://localhost'), true);
  assert.equal(isAllowedCorsOrigin('https://localhost'), true);
  assert.equal(isAllowedCorsOrigin('http://localhost:3000'), true);
  assert.equal(
    isAllowedCorsOrigin('https://ustadplace.pk', {
      appUrl: 'https://ustadplace.pk',
    }),
    true
  );
  assert.equal(
    isAllowedCorsOrigin('https://staging.ustadplace.pk', {
      allowedOrigins: 'https://staging.ustadplace.pk, https://admin.ustadplace.pk',
    }),
    true
  );
  assert.equal(
    isAllowedCorsOrigin('https://evil.example.com', {
      appUrl: 'https://ustadplace.pk',
      requestHost: 'ustadplace.pk',
    }),
    false
  );
});

test('findNearestKarachiNeighborhood resolves GPS coordinates to nearest Gulistan-e-Johar block', () => {
  // Near Gulistan-e-Johar Block 7 (Kamran Chowrangi)
  const block7 = findNearestKarachiNeighborhood(24.9225, 67.1294);
  assert.equal(block7.neighborhood.id, 'johar-7');
  assert.ok(block7.distanceKm < 0.5);

  // Near Gulistan-e-Johar Block 16 (Johar Chowrangi / Continental)
  const block16 = findNearestKarachiNeighborhood(24.9184, 67.1135);
  assert.equal(block16.neighborhood.id, 'johar-16');
  assert.ok(block16.distanceKm < 0.5);
});
