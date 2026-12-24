import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/core/api/fluxer_client_provider.dart';
import 'package:fluxer_app/core/theme/fluxer_layout_theme.dart';
import 'package:fluxer_app/core/theme/fluxer_text_theme.dart';
import 'package:fluxer_app/core/theme/fluxer_theme.dart';
import 'package:fluxer_app/core/theme/themes/dark.dart';
import 'package:fluxer_app/features/settings/domain/ultra_prices.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/ultra_plans.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/user_plutonium_settings.dart';
import 'package:fluxer_app/features/settings/providers/commerce/premium_settings_state_provider.dart';
import 'package:fluxer_app/features/settings/providers/commerce/ultra_prices_provider.dart';
import 'package:fluxer_app/features/settings/providers/view_models/user_settings_view_model.dart';
import 'package:fluxer_app/features/shell/providers/user/current_user_private_provider.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_dart/export.dart' hide Locale;

import '../../../helpers/instance_runtime_config_override.dart';
import '../../../helpers/test_account_user_id.dart';
import '../../../helpers/test_l10n.dart';

class _User extends UserSettingsViewModel {
  _User({required this.verified});

  final bool verified;

  @override
  UserSettingsViewState build() {
    return UserSettingsViewState(
      userId: '1',
      username: 'user',
      displayName: 'user',
      discriminator: '0001',
      avatar: null,
      avatarColor: null,
      memberSince: null,
      status: 'online',
      messageDisplayCompact: false,
      developerMode: false,
      trustedDomains: <String>[],
      email: 'user@example.com',
      verified: verified,
      isProfileLoaded: true,
    );
  }
}

class _PrivateUser extends CurrentUserPrivateRead {
  _PrivateUser({required this.verified});

  final bool verified;

  @override
  UserPrivateResponse? build(String accountUserId) {
    return UserPrivateResponse(
      hasVerifiedPhone: false,
      username: 'user',
      discriminator: '0001',
      globalName: null,
      avatar: null,
      avatarColor: null,
      privacyAgreedAt: null,
      termsAgreedAt: null,
      pendingBulkMessageDeletion: null,
      flags: 0,
      unreadGiftInventoryCount: 0,
      isStaff: false,
      acls: [],
      traits: [],
      email: 'user@example.com',
      hasUnreadGiftInventory: false,
      hasEverPurchased: false,
      id: '1',
      bio: null,
      pronouns: null,
      accentColor: null,
      banner: null,
      hasDismissedPremiumOnboarding: true,
      bannerColor: null,
      mfaEnabled: false,
      nsfwAllowed: true,
      verified: verified,
      premiumType: null,
      premiumSince: null,
      premiumUntil: null,
      premiumWillCancel: false,
      premiumBillingCycle: null,
      premiumLifetimeSequence: null,
      premiumGraceEndsAt: null,
      premiumDiscriminator: false,
      requiredActions: [],
      premiumBadgeMasked: false,
      premiumBadgeTimestampHidden: false,
      premiumBadgeSequenceHidden: false,
      premiumPurchaseDisabled: false,
      premiumEnabledOverride: false,
      passwordLastChangedAt: null,
      lastVoiceActivitySharingChangeAt: null,
      premiumBadgeHidden: false,
      premiumPerksDisabled: false,
      hiddenProfileBadges: <String>[],
    );
  }
}

class _Premium extends PremiumSettingsState {
  @override
  Future<PremiumStateResponse?> build() async =>
      PremiumStateResponse.fromJson(<String, Object?>{
        'actual': <String, Object?>{},
        'effective': <String, Object?>{'self_hosted': true},
        'billing': <String, Object?>{},
        'pricing': <String, Object?>{
          'country_code': 'DE',
          'localized': <String, Object?>{
            'currency': 'EUR',
            'gift_currency': 'EUR',
            'distribution': null,
            'monthly': 'price_monthly',
            'yearly': 'price_yearly',
            'monthly_amount_minor': 299,
            'yearly_amount_minor': 2999,
          },
        },
        'subscription_provider': null,
      });
}

class _Billing implements BillingApi {
  final List<String> prices = <String>[];

  @override
  Future<UrlResponse> createCheckoutSession({
    required CreateCheckoutSessionRequest body,
  }) async {
    prices.add(body.priceId);
    return const UrlResponse(url: 'https://checkout.stripe.com/c/pay/test');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Client implements FluxerClient {
  _Client(this.billing);

  @override
  final _Billing billing;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('offline');
}

const UltraPrices _ultra = UltraPrices(
  monthlyId: 'price_ultra_monthly',
  yearlyId: 'price_ultra_yearly',
  currency: 'EUR',
  monthlyAmountMinor: 599,
  yearlyAmountMinor: 5999,
);

Future<_Billing> _pump(
  WidgetTester tester, {
  UltraPrices? ultra = _ultra,
}) async {
  tester.view
    ..physicalSize = const Size(1179, 2556)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final _Billing billing = _Billing();
  final colorTheme = buildDarkColorTheme();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        instanceRuntimeConfigOverride(),
        fluxerClientProvider.overrideWithValue(_Client(billing)),
        isActiveInstanceOfficialProvider.overrideWithValue(true),
        premiumSettingsStateProvider.overrideWith(_Premium.new),
        ultraPricesProvider.overrideWith((Ref ref) async => ultra),
        userSettingsViewModelProvider.overrideWith(() => _User(verified: true)),
        currentUserPrivateReadProvider(
          kTestAccountUserId,
        ).overrideWith(() => _PrivateUser(verified: true)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('de'),
        localizationsDelegates: fluxerLocalizationsDelegates,
        supportedLocales: FluxerLocalizations.supportedLocales,
        theme: buildFluxerTheme(
          colorTheme: colorTheme,
          textTheme: FluxerTextTheme.fromColors(colorTheme),
          layoutTheme: FluxerLayoutTheme.scaled(),
        ),
        home: const Scaffold(body: UserPlutoniumSettings()),
      ),
    ),
  );
  for (int i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  return billing;
}

void main() {
  setUpAll(() async {
    for (final String family in ['IBMPlexSans', 'RadioCanadaBig']) {
      final FontLoader loader = FontLoader(family);
      for (final String weight in ['Regular', 'SemiBold']) {
        loader.addFont(rootBundle.load('assets/fonts/$family-$weight.ttf'));
      }
      await loader.load();
    }
  });

  testWidgets('sells both Ultra plans next to the normal ones', (
    WidgetTester tester,
  ) async {
    final _Billing billing = await _pump(tester);
    final Finder ultra = find.byType(PremiumStoreUltraPlans);
    expect(ultra, findsOneWidget);
    expect(find.textContaining('59,99'), findsOneWidget);
    expect(find.textContaining('5,99'), findsWidgets);
    final Finder buttons = find.descendant(
      of: ultra,
      matching: find.text(
        lookupFluxerLocalizations(
          const Locale('de'),
        ).premiumPageSubscribeYearly,
      ),
    );
    await tester.ensureVisible(buttons);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(buttons);
    await tester.pump(const Duration(milliseconds: 300));
    expect(billing.prices, ['price_ultra_yearly']);
  });

  testWidgets('leaves Ultra out when the server does not sell it', (
    WidgetTester tester,
  ) async {
    await _pump(tester, ultra: null);
    expect(find.byType(PremiumStoreUltraPlans), findsNothing);
    expect(find.textContaining('29,99'), findsWidgets);
  });
}
