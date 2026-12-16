import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/admin/data/models/analytics_models.dart';

void main() {
  group('SalesAnalytics conversion tracking', () {
    test('does not claim conversion data when telemetry is unavailable', () {
      final analytics = SalesAnalytics.fromJson({
        'totalRevenue': 0,
        'monthlyRevenue': 0,
        'dailyRevenue': 0,
        'totalOrders': 0,
        'monthlyOrders': 0,
        'dailyOrders': 0,
        'averageOrderValue': 0,
        'conversionRate': 0,
      });
      expect(analytics.conversionRateAvailable, isFalse);
    });

    test('accepts an explicit conversion telemetry availability flag', () {
      final analytics = SalesAnalytics.fromJson({
        'totalRevenue': 0,
        'monthlyRevenue': 0,
        'dailyRevenue': 0,
        'totalOrders': 0,
        'monthlyOrders': 0,
        'dailyOrders': 0,
        'averageOrderValue': 0,
        'conversionRate': 2.5,
        'conversionRateAvailable': true,
      });
      expect(analytics.conversionRateAvailable, isTrue);
      expect(analytics.conversionRate, 2.5);
    });
  });
}
