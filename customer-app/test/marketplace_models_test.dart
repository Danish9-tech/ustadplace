import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_customer/models/marketplace_models.dart';

void main() {
  test('TradeCategory maps DB strings cleanly', () {
    expect(TradeCategory.fromDb('ac_tech'), TradeCategory.acTech);
    expect(TradeCategory.fromDb('electrician'), TradeCategory.electrician);
    expect(TradeCategory.acTech.dbValue, 'ac_tech');
  });

  test('haversineKm and estimateEtaMinutes return realistic values', () {
    final km = haversineKm(24.9180, 67.1245, 24.9225, 67.1294);
    expect(km, greaterThan(0.1));
    expect(km, lessThan(2.0));
    expect(estimateEtaMinutes(km), greaterThanOrEqualTo(5));
  });

  test('formatPkr formats offers clearly', () {
    expect(formatPkr(1200), 'Rs. 1200');
    expect(formatPkr(null), 'Ask for Bids');
  });
}
