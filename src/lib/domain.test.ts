import test from 'node:test';
import assert from 'node:assert/strict';
import {
  acceptBidAtomically,
  approveKycApplication,
  buildFamilySafetyCardText,
  completeJobAndRate,
  computeOpsMetrics,
  extendPassExpiry,
  formatCnic,
  formatPkr,
  getBusyWorkerIds,
  getJobDispatchState,
  getNearbyWorkers,
  getPassDaysRemaining,
  haversineDistanceKm,
  normalizePakistaniPhone,
  resolveAccountDisplayName,
  validateCnic,
  validatePakistaniPhone,
} from './domain';
import { createInitialSeedState } from './seedData';

test('haversineDistanceKm computes realistic Karachi neighborhood distance', () => {
  // Gulshan-e-Iqbal 13-D to Gulistan-e-Johar Block 7 (~4.3 km)
  const dist = haversineDistanceKm(24.9182, 67.0872, 24.9225, 67.1294);
  assert.ok(dist >= 3.8 && dist <= 4.8, `Expected ~4.3km, got ${dist}`);
  assert.equal(haversineDistanceKm(24.9182, 67.0872, 24.9182, 67.0872), 0);
});

test('Pakistani phone & CNIC formatting and validation', () => {
  assert.equal(validatePakistaniPhone('+92 300-2849102'), true);
  assert.equal(validatePakistaniPhone('03002849102'), true);
  assert.equal(validatePakistaniPhone('12345'), false);
  assert.equal(normalizePakistaniPhone('03002849102'), '+92 300-2849102');

  assert.equal(formatCnic('4210184729135'), '42101-8472913-5');
  assert.equal(validateCnic('42101-8472913-5'), true);
  assert.equal(validateCnic('42101-123'), false);
  assert.equal(formatPkr(1200), 'Rs. 1,200');
  assert.equal(formatPkr(null), 'Ask for Bids');
});

test('Zero-Commission pass expiry calculation and extension', () => {
  const baseNow = Date.UTC(2026, 5, 1, 12, 0, 0);
  const fiveDaysLater = new Date(baseNow + 5 * 86_400_000).toISOString();
  assert.equal(getPassDaysRemaining(fiveDaysLater, baseNow), 5);

  const extended = extendPassExpiry(fiveDaysLater, 7, baseNow);
  assert.equal(getPassDaysRemaining(extended, baseNow), 12);

  const expired = new Date(baseNow - 2 * 86_400_000).toISOString();
  assert.equal(getPassDaysRemaining(expired, baseNow), 0);
  const renewed = extendPassExpiry(expired, 30, baseNow);
  assert.equal(getPassDaysRemaining(renewed, baseNow), 30);
});

test('acceptBidAtomically locks job and rejects competing bids', () => {
  const seed = createInitialSeedState(Date.UTC(2026, 5, 1));
  const next = acceptBidAtomically(seed, 'job_gulshan_pipe', 'bid_seed_1');

  const job = next.jobs.find((j) => j.id === 'job_gulshan_pipe');
  assert.equal(job?.status, 'arriving');
  assert.equal(job?.acceptedBidId, 'bid_seed_1');
  assert.equal(job?.assignedWorkerId, 'wrk_zafar');

  const acceptedBid = next.bids.find((b) => b.id === 'bid_seed_1');
  const competingBid = next.bids.find((b) => b.id === 'bid_seed_2');
  assert.equal(acceptedBid?.status, 'accepted');
  assert.equal(competingBid?.status, 'rejected');

  // Calling again on already-assigned job is a safe no-op
  const repeat = acceptBidAtomically(next, 'job_gulshan_pipe', 'bid_seed_2');
  assert.equal(
    repeat.jobs.find((j) => j.id === 'job_gulshan_pipe')?.acceptedBidId,
    'bid_seed_1'
  );
});

test('completeJobAndRate updates worker completed count and rating', () => {
  const seed = createInitialSeedState(Date.UTC(2026, 5, 1));
  const assigned = acceptBidAtomically(seed, 'job_gulshan_pipe', 'bid_seed_1');
  const beforeWorker = assigned.workers.find((w) => w.id === 'wrk_zafar')!;

  const completed = completeJobAndRate(
    assigned,
    'job_gulshan_pipe',
    5,
    ['On Time', 'Fair Price'],
    'Great plumbing work'
  );
  const afterJob = completed.jobs.find((j) => j.id === 'job_gulshan_pipe')!;
  const afterWorker = completed.workers.find((w) => w.id === 'wrk_zafar')!;

  assert.equal(afterJob.status, 'completed');
  assert.equal(afterJob.reviewed, true);
  assert.equal(afterWorker.completedJobs, beforeWorker.completedJobs + 1);
  assert.equal(afterWorker.reviewCount, beforeWorker.reviewCount + 1);
  assert.equal(completed.reviews[0].rating, 5);
});

test('approveKycApplication verifies worker and grants 30-day free trial pass', () => {
  const nowMs = Date.UTC(2026, 5, 1);
  const seed = createInitialSeedState(nowMs);
  const approved = approveKycApplication(
    seed,
    'kyc_pending_1',
    { lat: 24.9182, lng: 67.0872 },
    nowMs
  );

  const app = approved.kycApplications.find((a) => a.id === 'kyc_pending_1')!;
  assert.equal(app.status, 'verified');
  assert.ok(app.workerId);

  const newWorker = approved.workers.find((w) => w.id === app.workerId)!;
  assert.equal(newWorker.kycStatus, 'verified');
  assert.equal(newWorker.isOnline, true);
  assert.equal(getPassDaysRemaining(newWorker.passExpiresAt, nowMs), 30);
});

test('getNearbyWorkers sorts by distance and respects trade filter', () => {
  const seed = createInitialSeedState();
  const plumbers = getNearbyWorkers(seed.workers, 24.9182, 67.0872, 10, 'plumber');
  assert.ok(plumbers.length >= 2);
  assert.ok(plumbers.every((w) => w.trade === 'plumber'));
  assert.ok(plumbers[0].distanceKm <= plumbers[1].distanceKm);
});

test('buildFamilySafetyCardText masks CNIC and includes verification details', () => {
  const seed = createInitialSeedState();
  const card = buildFamilySafetyCardText(
    seed.jobs[0],
    seed.workers[0],
    'Gulshan-e-Iqbal Block 13-D',
    800
  );
  assert.match(card, /UstadPlace Family Safety Card/);
  assert.match(card, /NADRA CNIC Verified/);
  assert.match(card, /Ustad Zafar Khan/);
  assert.match(card, /Rs\. 800/);
  assert.ok(!card.includes(seed.workers[0].cnicNumber), 'Full CNIC should be masked');
});

test('getNearbyWorkers excludes suspended workers and acceptBidAtomically sets 4-digit startPin', () => {
  const seed = createInitialSeedState();
  const plumber = seed.workers.find((w) => w.trade === 'plumber')!;
  const suspendedWorkers = seed.workers.map((w) =>
    w.id === plumber.id ? { ...w, isSuspended: true, suspensionReason: 'RQC audit' } : w
  );
  const nearby = getNearbyWorkers(suspendedWorkers, 24.9182, 67.0872, 10, 'plumber');
  assert.ok(!nearby.some((w) => w.id === plumber.id), 'Suspended worker must not appear in radar');

  const openJob = seed.jobs.find((j) => j.status === 'open')!;
  const pendingBid = seed.bids.find((b) => b.jobId === openJob.id && b.status === 'pending')!;
  const acceptedState = acceptBidAtomically(seed, openJob.id, pendingBid.id);
  const updatedJob = acceptedState.jobs.find((j) => j.id === openJob.id)!;
  assert.match(updatedJob.startPin ?? '', /^\d{4}$/);
});

test('computeOpsMetrics aggregates GMV, fill rate, pass revenue, SOS tickets, and zone balance', () => {
  const nowMs = Date.UTC(2026, 5, 1, 12, 0, 0);
  const seed = createInitialSeedState(nowMs);
  const metrics = computeOpsMetrics(seed, nowMs);

  assert.equal(metrics.onlineWorkers, seed.workers.filter((w) => w.isOnline && !w.isSuspended).length);
  assert.ok(metrics.fillRatePct >= 0 && metrics.fillRatePct <= 100);
  assert.ok(metrics.gmvPkr > 0);
  assert.equal(metrics.verifiedPassRevenuePkr, 1499);
  assert.equal(metrics.pendingPassTxCount, 1);
  assert.equal(metrics.openTicketsCount, 1);
  assert.equal(metrics.criticalSosCount, 0);

  const sosMetrics = computeOpsMetrics(
    {
      ...seed,
      supportTickets: [
        ...(seed.supportTickets ?? []),
        {
          id: 'tkt_sos_test',
          reporterName: 'Test Customer',
          reporterRole: 'customer',
          category: 'sos',
          priority: 'critical',
          subject: 'SOS alert',
          description: 'Urgent safety ping',
          status: 'open',
          createdAt: new Date(nowMs).toISOString(),
        },
      ],
    },
    nowMs
  );
  assert.equal(sosMetrics.openTicketsCount, 2);
  assert.equal(sosMetrics.criticalSosCount, 1);
  assert.ok(metrics.tradeBreakdown.length === 6);
  assert.ok(metrics.zoneBreakdown.length >= 5);
  assert.ok(
    metrics.zoneBreakdown.every((z) =>
      ['shortage', 'balanced', 'surplus'].includes(z.supplyRatio)
    )
  );
});

test('booked worker is hidden from getNearbyWorkers until job completes (Yango mode)', () => {
  const seed = createInitialSeedState(Date.UTC(2026, 5, 1));
  const before = getNearbyWorkers(seed.workers, 24.9182, 67.0872, 15, 'plumber');
  assert.ok(before.some((w) => w.id === 'wrk_zafar'));

  const booked = acceptBidAtomically(seed, 'job_gulshan_pipe', 'bid_seed_1');
  const whileEnRoute = getNearbyWorkers(
    booked.workers,
    24.9182,
    67.0872,
    15,
    'plumber'
  );
  assert.ok(!whileEnRoute.some((w) => w.id === 'wrk_zafar'));

  const completed = completeJobAndRate(
    booked,
    'job_gulshan_pipe',
    5,
    ['On Time'],
    'Done!'
  );
  const afterComplete = getNearbyWorkers(
    completed.workers,
    24.9182,
    67.0872,
    15,
    'plumber'
  );
  assert.ok(afterComplete.some((w) => w.id === 'wrk_zafar'));
});

test('resolveAccountDisplayName shows customer name for customers and technician name for workers', () => {
  const customerName = resolveAccountDisplayName({
    id: 'cust-1',
    name: 'Danish Soomro',
    role: 'customer',
    email: 'danishsoomro990@gmail.com',
    phone: '+92 336-2377416',
  });
  assert.equal(customerName, 'Danish Soomro');

  const emailInName = resolveAccountDisplayName({
    id: 'cust-2',
    name: 'danishsoomro990@gmail.com',
    role: 'customer',
    email: 'danishsoomro990@gmail.com',
    phone: 'danishsoomro990@gmail.com',
  });
  assert.ok(!emailInName.includes('@'));
  assert.equal(emailInName, 'Danishsoomro');

  const workerName = resolveAccountDisplayName(
    {
      id: 'wrk-1',
      name: 'Karachi Technician',
      role: 'worker',
      email: 'danishhussain9991@gmail.com',
      phone: '+92 336-2377416',
    },
    [{ id: 'wrk-1', fullName: 'Ansar' }]
  );
  assert.equal(workerName, 'Ansar');
});

test('getJobDispatchState escalates every 10s across multiple techs and stays continuous for a single online tech', () => {
  const baseMs = Date.UTC(2026, 5, 1, 12, 0, 0);
  const seed = createInitialSeedState(baseMs);
  const openJob = {
    ...seed.jobs.find((j) => j.status === 'open')!,
    createdAt: new Date(baseMs).toISOString(),
  };

  // Multi-worker dispatch: rings nearest for 0..9s, then switches to next online tech at 10s
  const multiT0 = getJobDispatchState(openJob, seed.workers, [], baseMs);
  assert.ok(multiT0.eligibleWorkers.length >= 2);
  assert.equal(multiT0.isSingleOnlineContinuous, false);
  assert.equal(multiT0.turnSecondsRemaining, 10);
  const firstTargetId = multiT0.activeTargetWorker?.id;

  const multiT10 = getJobDispatchState(openJob, seed.workers, [], baseMs + 10_000);
  assert.equal(multiT10.turnIndex, 1);
  assert.notEqual(multiT10.activeTargetWorker?.id, firstTargetId);

  // Single online technician: stays locked continuously even past 10s, 30s, 60s
  const singlePool = seed.workers.map((w) =>
    w.id === firstTargetId ? { ...w, isOnline: true } : { ...w, isOnline: false }
  );
  const singleT0 = getJobDispatchState(openJob, singlePool, [], baseMs);
  const singleT45 = getJobDispatchState(openJob, singlePool, [], baseMs + 45_000);
  assert.equal(singleT0.isSingleOnlineContinuous, true);
  assert.equal(singleT45.isSingleOnlineContinuous, true);
  assert.equal(singleT0.activeTargetWorker?.id, firstTargetId);
  assert.equal(singleT45.activeTargetWorker?.id, firstTargetId);
  assert.equal(getBusyWorkerIds(seed.jobs).size >= 0, true);
});
