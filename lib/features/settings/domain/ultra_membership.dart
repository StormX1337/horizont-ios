import 'package:fluxer_app/features/settings/domain/premium_tier_limits.dart';
import 'package:fluxer_app/features/settings/domain/ultra_prices.dart';
import 'package:fluxer_app/features/settings/utils/commerce/premium_subscription_status.dart';
import 'package:fluxer_dart/export.dart';

/// Whether the user has Ultra now. The subscription knows its tier, and the
/// trait covers accounts that got Ultra without paying.
bool hasUltra({
  required PremiumStateResponse? premiumState,
  required Iterable<String> traits,
}) {
  final Object? tier = premiumState?.billing.currentSubscriptionPrice
      ?.toJson()['tier'];
  return tier == kUltraTrait || traits.contains(kUltraTrait);
}

/// The billing cycle an upgrade to Ultra keeps, or null while the running
/// subscription can not be upgraded.
String? ultraUpgradeCycle({
  required PremiumStateResponse? premiumState,
  required PremiumSubscriptionStatus status,
  required UltraPrices? prices,
  required bool alreadyUltra,
}) {
  final PremiumStateResponseBilling? billing = premiumState?.billing;
  final String? cycle = status.billingCycle;
  if (billing == null ||
      prices == null ||
      alreadyUltra ||
      !status.shouldUseCancelQuickAction ||
      billing.subscription?.status != 'active' ||
      billing.pendingSubscriptionChange != null ||
      (cycle != 'monthly' && cycle != 'yearly')) {
    return null;
  }
  // Stripe can not change the currency of a running subscription.
  final Object? currency = billing.currentSubscriptionPrice
      ?.toJson()['currency'];
  return currency == prices.currency ? cycle : null;
}
