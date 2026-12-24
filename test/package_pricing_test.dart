import 'package:flutter_test/flutter_test.dart';
import 'package:spy_love/app/modules/subscription/models/subscription_models.dart';

void main() {
  test('package quote parses monthly total from seats and features', () {
    final quote = PackageQuote.fromJson({
      'plan_code': 'family',
      'plan_name': 'Family',
      'monitored_seats': 3,
      'feature_codes': ['location', 'sms'],
      'package_price_per_user_usd': 3.49,
      'feature_price_per_user_usd': 1.75,
      'unit_price_usd': 5.24,
      'price_monthly_usd': 15.72,
    });

    expect(quote.monitoredSeats, 3);
    expect(quote.unitPriceUsd, 5.24);
    expect(quote.priceMonthlyUsd, 15.72);
  });

  test('subscription info reads seats trial and monthly total', () {
    final info = SubscriptionInfo.fromJson({
      'plan_code': 'free',
      'plan_name': 'Free',
      'is_active': true,
      'price_monthly_usd': 0,
      'max_devices': 1,
      'max_members': 2,
      'monitored_seats': 1,
      'event_retention_days': 7,
      'features': ['location'],
      'trial_expired': false,
    });

    expect(info.planCode, 'free');
    expect(info.monitoredSeats, 1);
    expect(info.maxDevices, 1);
    expect(info.trialExpired, isFalse);
  });
}
