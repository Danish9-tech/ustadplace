import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_admin/models/admin_models.dart';

void main() {
  test('formatPkr formats Pakistani Rupee amounts cleanly', () {
    expect(formatPkr(800), 'PKR 800');
    expect(formatPkr(1500), 'PKR 1,500');
    expect(formatPkr(125000), 'PKR 125,000');
  });

  test('maskCnic redacts middle CNIC digits cleanly', () {
    expect(maskCnic('42101-7482910-1'), '42101-*******-1');
  });

  test('AdminWorker passDaysRemaining calculates remaining days accurately', () {
    final active = AdminWorker(
      id: 'w1',
      fullName: 'Ansar',
      phone: '+923362377416',
      trade: 'electrician',
      experienceYears: 5,
      cnicNumber: '42101-7482910-1',
      kycStatus: 'verified',
      isOnline: true,
      isSuspended: false,
      rating: 4.9,
      reviewCount: 20,
      completedJobs: 25,
      startingRatePkr: 700,
      neighborhoodId: 'johar-7',
      lat: 24.9225,
      lng: 67.1294,
      passExpiresAt: DateTime.now().add(const Duration(days: 10)),
      bioEn: 'UPS specialist',
    );
    expect(active.passDaysRemaining, greaterThanOrEqualTo(9));

    final expired = active.copyWith(
      passExpiresAt: DateTime.now().subtract(const Duration(days: 2)),
    );
    expect(expired.passDaysRemaining, 0);
  });

  test('AdminPlatformSettings defaults match pilot launch configuration', () {
    final defaults = AdminPlatformSettings.defaults();
    expect(defaults.autoDispatchEnabled, true);
    expect(defaults.dispatchTurnSeconds, 10);
    expect(defaults.weeklyPassPricePkr, 250);
    expect(defaults.monthlyPassPricePkr, 800);
    expect(defaults.trialPassDays, 30);
  });
}
