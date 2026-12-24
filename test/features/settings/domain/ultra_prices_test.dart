import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/core/build/app_build_config.dart';
import 'package:fluxer_app/core/premium/plutonium_store_gate.dart';
import 'package:fluxer_app/features/settings/domain/ultra_prices.dart';

void main() {
  const Map<String, Object?> json = {
    'currency': 'EUR',
    'monthly': 'price_a',
    'yearly': 'price_b',
    'ultra_monthly': 'price_c',
    'ultra_yearly': 'price_d',
    'ultra_monthly_amount_minor': 599,
    'ultra_yearly_amount_minor': 5999,
  };

  test('reads both Ultra prices', () {
    final UltraPrices prices = UltraPrices.fromJson(json)!;
    expect(prices.monthlyId, 'price_c');
    expect(prices.yearlyId, 'price_d');
    expect(prices.currency, 'EUR');
    expect(prices.monthlyAmountMinor, 599);
    expect(prices.yearlyAmountMinor, 5999);
  });

  test('hides Ultra unless both prices are on sale', () {
    expect(UltraPrices.fromJson(null), isNull);
    expect(UltraPrices.fromJson({...json, 'ultra_yearly': null}), isNull);
    expect(UltraPrices.fromJson({...json, 'ultra_monthly': ''}), isNull);
    expect(
      UltraPrices.fromJson({'currency': 'EUR', 'monthly': 'price_a'}),
      isNull,
    );
  });

  test(
    'the web checkout build sells through Stripe instead of the App Store',
    () {
      expect(AppBuildConfig.isWebCheckout, isTrue);
      expect(isPremiumStorePageActive(), isFalse);
      expect(isPremiumExternalSupportVisible(), isTrue);
    },
    // ignore: do_not_use_environment -- only this build sells on the web
    skip: !const bool.fromEnvironment('WEB_CHECKOUT'),
  );
}
