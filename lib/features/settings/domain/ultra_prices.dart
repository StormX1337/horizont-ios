import 'package:flutter/foundation.dart';

/// Prices of the Ultra tier, which only the Horizont server sells. The
/// generated API models do not know these fields.
@immutable
class UltraPrices {
  const UltraPrices({
    required this.monthlyId,
    required this.yearlyId,
    required this.currency,
    this.monthlyAmountMinor,
    this.yearlyAmountMinor,
  });

  /// Returns null unless both Ultra prices are on sale.
  static UltraPrices? fromJson(Map<String, Object?>? json) {
    final Object? monthly = json?['ultra_monthly'];
    final Object? yearly = json?['ultra_yearly'];
    final Object? currency = json?['currency'];
    if (monthly is! String ||
        monthly.isEmpty ||
        yearly is! String ||
        yearly.isEmpty ||
        currency is! String) {
      return null;
    }
    final Object? monthlyAmount = json?['ultra_monthly_amount_minor'];
    final Object? yearlyAmount = json?['ultra_yearly_amount_minor'];
    return UltraPrices(
      monthlyId: monthly,
      yearlyId: yearly,
      currency: currency,
      monthlyAmountMinor: monthlyAmount is int ? monthlyAmount : null,
      yearlyAmountMinor: yearlyAmount is int ? yearlyAmount : null,
    );
  }

  final String monthlyId;
  final String yearlyId;
  final String currency;
  final int? monthlyAmountMinor;
  final int? yearlyAmountMinor;
}
