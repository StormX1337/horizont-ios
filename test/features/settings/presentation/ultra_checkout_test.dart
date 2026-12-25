import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxer_app/core/api/fluxer_client_provider.dart';
import 'package:fluxer_app/core/premium/current_user_entitlements_provider.dart';
import 'package:fluxer_app/core/router/shell_navigator_keys.dart';
import 'package:fluxer_app/core/theme/fluxer_layout_theme.dart';
import 'package:fluxer_app/core/theme/fluxer_text_theme.dart';
import 'package:fluxer_app/core/theme/fluxer_theme.dart';
import 'package:fluxer_app/core/theme/themes/dark.dart';
import 'package:fluxer_app/features/settings/domain/premium_page_info.dart';
import 'package:fluxer_app/features/settings/domain/premium_tier_limits.dart';
import 'package:fluxer_app/features/settings/domain/ultra_prices.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/tier_table.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/ultra_plans.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/user_plutonium_settings.dart';
import 'package:fluxer_app/features/settings/providers/commerce/premium_page_info_provider.dart';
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
  _Premium({this.tier, this.pending = false, this.currency = 'EUR'});

  /// Tier of the running subscription, or null without one.
  final String? tier;
  final bool pending;
  final String currency;

  @override
  Future<void> refresh({String? countryCode, bool silent = false}) async {}

  @override
  Future<PremiumStateResponse?> build() async {
    // Other providers may only change once this one has been built.
    await Future<void>.value();
    final PremiumStateResponse state = _state();
    ref
        .read(currentUserEntitlementsProvider(kTestAccountUserId).notifier)
        .applyPremiumState(state);
    return state;
  }

  PremiumStateResponse _state() =>
      PremiumStateResponse.fromJson(<String, Object?>{
        'actual': tier == null
            ? <String, Object?>{}
            : <String, Object?>{
                'premium_type': 1,
                'premium_until': '2099-01-25T00:00:00.000Z',
                'premium_billing_cycle': 'monthly',
                'has_active_paid_premium': true,
                'has_ever_purchased': true,
              },
        'effective': <String, Object?>{
          'self_hosted': true,
          if (tier != null) ...<String, Object?>{
            'is_premium': true,
            'premium_type': 1,
          },
        },
        'billing': tier == null
            ? <String, Object?>{}
            : <String, Object?>{
                'current_subscription_price': <String, Object?>{
                  'price_id': 'price_now',
                  'amount_minor': 299,
                  'currency': currency,
                  'billing_cycle': 'monthly',
                  'tier': tier,
                },
                'pending_subscription_change': pending
                    ? <String, Object?>{'schedule_id': 'sched'}
                    : null,
                'subscription': <String, Object?>{
                  'id': 'sub',
                  'status': 'active',
                },
              },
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
        'subscription_provider': tier == null ? null : 'stripe',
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

class _Server implements HttpClientAdapter {
  _Server({this.declined = false});

  final bool declined;
  final List<(String, Object?)> requests = <(String, Object?)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'POST') {
      requests.add((options.path, options.data));
    }
    return ResponseBody.fromString(
      declined ? '{"code":"STRIPE_ERROR","message":"Card declined."}' : '{}',
      declined ? 400 : 200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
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
  _Premium Function() premium = _Premium.new,
  _Server? server,
  PremiumPageInfo? info,
  Locale locale = const Locale('de'),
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
        premiumSettingsStateProvider.overrideWith(premium),
        fluxerDioProvider.overrideWithValue(
          Dio(BaseOptions(baseUrl: 'https://chat.test'))
            ..httpClientAdapter = server ?? _Server(),
        ),
        ultraPricesProvider.overrideWith((Ref ref) => ultra),
        if (info != null) premiumPageInfoProvider.overrideWithValue(info),
        userSettingsViewModelProvider.overrideWith(() => _User(verified: true)),
        currentUserPrivateReadProvider(
          kTestAccountUserId,
        ).overrideWith(() => _PrivateUser(verified: true)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: rootNavigatorKey,
        locale: locale,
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

  testWidgets('compares the plans for everyone', (WidgetTester tester) async {
    await _pump(tester);
    expect(find.byType(PremiumStoreTierTable), findsOneWidget);
    expect(find.text('25 MB'), findsOneWidget);
    expect(find.text('1 GB'), findsOneWidget);
    expect(find.text('6.000'), findsOneWidget);
    expect(find.text('Dein Plan'), findsOneWidget);
    expect(find.text('Upgrade auf Ultra'), findsNothing);
  });

  testWidgets('moves a Premium member up to Ultra', (
    WidgetTester tester,
  ) async {
    final _Server server = _Server();
    final _Billing billing = await _pump(
      tester,
      premium: () => _Premium(tier: 'plus'),
      server: server,
    );
    expect(find.byType(PremiumStoreTierTable), findsOneWidget);
    expect(find.byType(PremiumStoreUltraPlans), findsNothing);
    final Finder upgrade = find.text('Upgrade auf Ultra');
    expect(upgrade, findsOneWidget);
    await tester.ensureVisible(upgrade);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(upgrade);
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Upgrade auf Premium Ultra?'), findsOneWidget);
    expect(find.textContaining('nur die Differenz'), findsOneWidget);
    expect(server.requests, isEmpty);
    await tester.tap(find.text('Upgrade auf Ultra').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(server.requests, hasLength(1));
    expect(server.requests.single.$1, '/premium/change-subscription');
    expect(server.requests.single.$2, <String, Object?>{
      'billing_cycle': 'monthly',
      'tier': 'ultra',
      'effective_at': 'now',
    });
    expect(billing.prices, isEmpty);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('shows why an upgrade failed', (WidgetTester tester) async {
    await _pump(
      tester,
      premium: () => _Premium(tier: 'plus'),
      server: _Server(declined: true),
    );
    final Finder upgrade = find.text('Upgrade auf Ultra');
    await tester.ensureVisible(upgrade);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(upgrade);
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.tap(find.text('Upgrade auf Ultra').last);
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Upgrade nicht möglich'), findsOneWidget);
    expect(find.text('Card declined.'), findsOneWidget);
  });

  testWidgets('offers an Ultra member no upgrade', (WidgetTester tester) async {
    await _pump(tester, premium: () => _Premium(tier: 'ultra'));
    expect(find.byType(PremiumStoreTierTable), findsOneWidget);
    expect(find.text('Upgrade auf Ultra'), findsNothing);
    expect(find.text('Du hast Premium Ultra.'), findsOneWidget);
  });

  testWidgets('offers no upgrade the server would refuse', (
    WidgetTester tester,
  ) async {
    await _pump(tester, premium: () => _Premium(tier: 'plus', pending: true));
    expect(find.text('Upgrade auf Ultra'), findsNothing);
    await _pump(
      tester,
      premium: () => _Premium(tier: 'plus', currency: 'USD'),
    );
    expect(find.text('Upgrade auf Ultra'), findsNothing);
  });

  testWidgets('leaves Ultra out when the server does not sell it', (
    WidgetTester tester,
  ) async {
    await _pump(tester, ultra: null);
    expect(find.byType(PremiumStoreUltraPlans), findsNothing);
    expect(find.byType(PremiumStoreTierTable), findsNothing);
    expect(find.textContaining('29,99'), findsWidgets);
  });

  testWidgets('still compares the plans while nothing is for sale', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      ultra: null,
      premium: () => _Premium(tier: 'plus'),
      info: PremiumPageInfo(
        productName: 'Horizont',
        premiumProductName: 'Premium',
        selfHosted: true,
        official: false,
        uniqueUsernames: false,
        purchasesVisible: true,
        limits: PremiumTierLimits(
          const WellKnownFluxerResponseLimits(
            version: 2,
            traitDefinitions: <String>['premium', 'ultra'],
            defaultsHash: 'test',
            rules: <WellKnownFluxerResponseLimitsRules>[],
          ),
        ),
      ),
    );
    expect(find.byType(PremiumStoreTierTable), findsOneWidget);
    expect(find.text('Dein Plan'), findsOneWidget);
    expect(find.text('Upgrade auf Ultra'), findsNothing);
  });
}
