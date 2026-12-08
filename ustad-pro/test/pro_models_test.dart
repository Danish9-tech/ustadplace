import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_pro/models/pro_models.dart';

void main() {
  test('ProWorkerProfile parses Supabase row and computes pass days left', () {
    final future = DateTime.now().add(const Duration(days: 10));
    final worker = ProWorkerProfile.fromJson({
      'id': 'wrk-1',
      'full_name': 'Ansar',
      'trade': 'electrician',
      'kyc_status': 'verified',
      'is_online': true,
      'is_busy': false,
      'starting_rate_pkr': 700,
      'pass_expires_at': future.toIso8601String(),
    });
    expect(worker.fullName, 'Ansar');
    expect(worker.trade, 'electrician');
    expect(worker.passDaysLeft, greaterThanOrEqualTo(9));
  });

  test('haversineKm computes positive distance', () {
    final km = haversineKm(24.9180, 67.1245, 24.9140, 67.1310);
    expect(km, greaterThan(0.1));
  });
}
