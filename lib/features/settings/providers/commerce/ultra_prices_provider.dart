import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/api/fluxer_client_provider.dart';
import 'package:fluxer_app/features/settings/domain/ultra_prices.dart';
import 'package:fluxer_app/features/settings/providers/commerce/premium_settings_state_provider.dart';

// ignore: specify_nonobvious_property_types -- Riverpod names the type.
final ultraPricesProvider = FutureProvider.autoDispose<UltraPrices?>((
  Ref ref,
) async {
  final Dio dio = ref.watch(fluxerDioProvider);
  final String? countryCode = ref.watch(
    premiumSettingsStateProvider.select(
      (state) => state.value?.pricing.countryCode,
    ),
  );
  try {
    final Response<Map<String, dynamic>> response = await dio
        .get<Map<String, dynamic>>(
          '/premium/price-ids',
          queryParameters: <String, String>{'country_code': ?countryCode},
        );
    return UltraPrices.fromJson(response.data);
  } on DioException {
    return null;
  }
});
