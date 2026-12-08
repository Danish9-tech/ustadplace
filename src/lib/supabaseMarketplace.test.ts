import test from 'node:test';
import assert from 'node:assert/strict';
import {
  isUuid,
  mapBidRowToJobBid,
  mapJobRowToJobRequest,
  mapReviewRowToReview,
  mapWorkerRowToKycApplication,
  mapWorkerRowToWorkerProfile,
  mergeRecordsById,
  toPostGisPoint,
} from './supabaseMarketplace';

test('isUuid and toPostGisPoint handle valid UUIDs, seed IDs, and coordinates', () => {
  assert.equal(isUuid('550e8400-e29b-41d4-a716-446655440000'), true);
  assert.equal(isUuid('wrk_zafar'), false);
  assert.equal(isUuid('job_seed_1'), false);
  assert.equal(isUuid(null), false);

  assert.equal(
    toPostGisPoint(24.9182, 67.0872),
    'SRID=4326;POINT(67.0872 24.9182)'
  );
});

test('mergeRecordsById prefers live UUID rows and keeps non-UUID seed items', () => {
  const live = [
    { id: '550e8400-e29b-41d4-a716-446655440000', title: 'Live Job' },
  ];
  const existing = [
    { id: '550e8400-e29b-41d4-a716-446655440000', title: 'Stale Live' },
    { id: '660e8400-e29b-41d4-a716-446655440000', title: 'Deleted Live' },
    { id: 'job_seed_1', title: 'Demo Seed' },
  ];

  const merged = mergeRecordsById(live, existing);
  assert.deepEqual(merged, [
    { id: '550e8400-e29b-41d4-a716-446655440000', title: 'Live Job' },
    { id: 'job_seed_1', title: 'Demo Seed' },
  ]);
});

test('Supabase row mappers transform Postgres records into frontend domain models', () => {
  const job = mapJobRowToJobRequest({
    id: '550e8400-e29b-41d4-a716-446655440001',
    customer_name: 'Saad',
    customer_phone: '+92 300-1112233',
    trade: 'plumber',
    title_en: 'Fix sink trap',
    description: 'Water leaking under kitchen sink',
    urgency: 'emergency',
    neighborhood_id: 'johar-14',
    address_note: 'Street 4',
    lat: 24.92,
    lng: 67.09,
    offer_price_pkr: 1200,
    photo_urls: ['https://example.com/a.jpg'],
    status: 'open',
    worker_progress_pct: 50,
    created_at: '2026-12-05T12:00:00Z',
  });
  assert.equal(job.titleEn, 'Fix sink trap');
  assert.equal(job.offerPricePkr, 1200);
  assert.equal(job.workerProgressPct, 50);

  const bid = mapBidRowToJobBid({
    id: '550e8400-e29b-41d4-a716-446655440002',
    job_id: job.id,
    worker_id: '550e8400-e29b-41d4-a716-446655440003',
    amount_pkr: 1100,
    eta_minutes: 15,
    note: 'On my way',
    status: 'pending',
  });
  assert.equal(bid.amountPkr, 1100);
  assert.equal(bid.etaMinutes, 15);

  const worker = mapWorkerRowToWorkerProfile({
    id: '550e8400-e29b-41d4-a716-446655440003',
    full_name: 'Ustad Tariq',
    trade: 'plumber',
    kyc_status: 'verified',
    rating: 4.9,
    completed_jobs: 42,
    starting_rate_pkr: 800,
    lat: 24.919,
    lng: 67.088,
  });
  assert.equal(worker.fullName, 'Ustad Tariq');
  assert.equal(worker.completedJobs, 42);

  const kyc = mapWorkerRowToKycApplication({
    id: worker.id,
    full_name: 'Ustad Tariq',
    phone: '+92 300-9998877',
    trade: 'plumber',
    cnic_number: '42101-1234567-1',
    kyc_status: 'pending',
  });
  assert.equal(kyc.status, 'pending');
  assert.equal(kyc.cnicNumber, '42101-1234567-1');

  const review = mapReviewRowToReview({
    id: '550e8400-e29b-41d4-a716-446655440004',
    job_id: job.id,
    worker_id: worker.id,
    customer_name: 'danishsoomro990@gmail.com',
    rating: 5,
    tags: ['On Time'],
    comment: 'Great job',
  });
  assert.equal(review.rating, 5);
  assert.equal(review.customerName, 'danishsoomro990');
  assert.deepEqual(review.tags, ['On Time']);
});
