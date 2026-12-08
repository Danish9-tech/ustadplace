import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_pro/models/pro_models.dart';

void main() {
  test('ProWorkerProfile parses nested Supabase profile and computes priority', () {
    final future = DateTime.now().add(const Duration(days: 10));
    final worker = ProWorkerProfile.fromJson({
      'id': 'wrk-1',
      'trade': 'electrician',
      'kyc_status': 'verified',
      'is_online': true,
      'is_busy': false,
      'rating': 4.9,
      'completed_jobs': 8,
      'starting_rate_pkr': 700,
      'pass_expires_at': future.toIso8601String(),
      'profile': {
        'full_name': 'Ansar Ahmed',
        'phone': '+923362377416',
      },
    });
    expect(worker.fullName, 'Ansar Ahmed');
    expect(worker.phone, '+923362377416');
    expect(worker.trade, 'electrician');
    expect(worker.passDaysLeft, greaterThanOrEqualTo(9));
    expect(worker.priorityScore, greaterThanOrEqualTo(90));
  });

  test('haversineKm computes positive distance', () {
    final km = haversineKm(24.9180, 67.1245, 24.9140, 67.1310);
    expect(km, greaterThan(0.1));
  });
}
