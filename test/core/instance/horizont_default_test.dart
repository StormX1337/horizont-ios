import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/core/instance/config_snapshot.dart';
import 'package:fluxer_app/core/instance/endpoint_normalizer.dart';
import 'package:fluxer_app/core/instance/instance_endpoints.dart';
import 'package:fluxer_app/core/instance/runtime_config.dart';
import 'package:fluxer_app/core/push/web_push/web_push_relay.dart';

void main() {
  const InstanceEndpointNormalizer normalizer = InstanceEndpointNormalizer();

  test('starts on the Horizont server', () {
    final InstanceConfigSnapshot snapshot =
        InstanceConfigSnapshot.officialDefault();
    expect(snapshot.apiBaseUrl, 'https://chat.horizontmc.eu/api');
    expect(snapshot.gatewayUrl, 'wss://chat.horizontmc.eu/gateway');
    expect(
      normalizer.buildWellKnownUrl(snapshot.apiBaseUrl),
      'https://chat.horizontmc.eu/api/.well-known/fluxer',
    );
    expect(normalizer.isOfficialInstanceInput('chat.horizontmc.eu'), isTrue);
    expect(normalizer.isOfficialInstanceInput('fluxer.com'), isFalse);
  });

  test('never falls back to Fluxer servers or purchases', () {
    InstanceEndpoints.resetToDefaults();
    for (final String url in <String>[
      InstanceEndpoints.media,
      InstanceEndpoints.staticCdn,
      InstanceEndpoints.invite,
      InstanceEndpoints.gift,
      InstanceEndpoints.webApp,
    ]) {
      expect(Uri.parse(url).host, 'chat.horizontmc.eu');
    }
    expect(InstanceRuntimeConfig.defaults.selfHosted, isTrue);
    expect(InstanceRuntimeConfig.defaults.productName, 'Horizont');
  });

  test('push address belongs to the Horizont server', () {
    expect(
      apnsRelayUrl(
        appId: 'stable',
        environment: 'production',
        deviceTokenHex: 'ab',
      ),
      'https://chat.horizontmc.eu/relay/v1/apns/stable/production/ab',
    );
  });
}
