import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/core/network/api_client.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/features/auth/data/auth_providers.dart';
import 'package:nutri_ai/features/subscription/data/purchases_gateway.dart';
import 'package:nutri_ai/features/subscription/data/subscription_providers.dart';
import 'package:nutri_ai/features/subscription/domain/subscription.dart';
import 'package:nutri_ai/features/subscription/presentation/subscription_screen.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

Map<String, dynamic> statusJson({
  String plan = 'free',
  Map<String, dynamic>? premium,
  bool purchasesEnabled = true,
  String environment = 'sandbox',
}) => {
  'plan': plan,
  'premium': premium,
  'limits': plan == 'premium'
      ? {'aiDaily': 60, 'coachDaily': 60}
      : {'aiDaily': 20, 'coachDaily': 20},
  'purchasesEnabled': purchasesEnabled,
  'environment': environment,
};

Map<String, dynamic> premiumJson({
  String? expiresAt = '2027-01-07T12:00:00.000Z',
  bool willRenew = true,
  bool billingIssue = false,
  bool active = true,
}) => {
  'active': active,
  'expiresAt': expiresAt,
  'willRenew': willRenew,
  'billingIssue': billingIssue,
  'store': 'PLAY_STORE',
  'productId': 'premium_monthly',
};

class FakeSubscriptionRepository implements SubscriptionRepository {
  FakeSubscriptionRepository(this.responses);

  /// Served in order; the last one repeats.
  final List<Map<String, dynamic>> responses;
  int calls = 0;

  @override
  Future<SubscriptionStatus> status() async {
    final json =
        responses[calls < responses.length ? calls : responses.length - 1];
    calls++;
    return SubscriptionStatus.fromJson(json);
  }
}

class FakePurchasesGateway implements PurchasesGateway {
  FakePurchasesGateway({this.available = true});

  @override
  final bool available;
  PurchaseOutcome outcome = PurchaseOutcome.completed;
  PlatformException? storeError;
  final purchases = <(String, String)>[];
  final restores = <String>[];

  @override
  Future<List<PlanOffer>> offers(String userId) async => const [
    PlanOffer(id: 'monthly', title: 'Premium mensual', price: r'$ 4.999'),
  ];

  @override
  Future<PurchaseOutcome> purchase(String userId, String offerId) async {
    purchases.add((userId, offerId));
    if (storeError case final e?) throw e;
    return outcome;
  }

  @override
  Future<void> restore(String userId) async => restores.add(userId);
}

void main() {
  late FakePurchasesGateway gateway;

  setUp(() => gateway = FakePurchasesGateway());

  Future<FakeSubscriptionRepository> pumpSub(
    WidgetTester tester,
    List<Map<String, dynamic>> responses,
  ) async {
    final repo = FakeSubscriptionRepository(responses);
    await pumpScreen(
      tester,
      const SubscriptionScreen(),
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(user: testUser),
        ),
        subscriptionRepositoryProvider.overrideWithValue(repo),
        purchasesGatewayProvider.overrideWithValue(gateway),
        purchaseConfirmationPollProvider.overrideWithValue((
          attempts: 3,
          delay: Duration.zero,
        )),
      ],
    );
    await tester.pumpAndSettle();
    return repo;
  }

  test(
    'parses the backend plan; a missing environment is treated as sandbox',
    () {
      final free = SubscriptionStatus.fromJson(statusJson());
      expect(
        (free.premiumActive, free.hadPremium, free.aiDaily),
        (false, false, 20),
      );
      final premium = SubscriptionStatus.fromJson(
        statusJson(
          plan: 'premium',
          premium: premiumJson(),
          environment: 'production',
        ),
      );
      expect(
        (premium.premiumActive, premium.willRenew, premium.sandbox),
        (true, true, false),
      );
      expect(premium.expiresAt, DateTime.utc(2027, 1, 7, 12).toLocal());
      expect(SubscriptionStatus.fromJson({'plan': 'free'}).sandbox, isTrue);
    },
  );

  test('repository reads GET /v1/billing/subscription', () async {
    final adapter = FakeHttpAdapter(
      (_, _) async => FakeResponse(200, statusJson()),
    );
    final repo = SubscriptionRepository(
      ApiClient(
        createAuthenticatedDio(
          baseUrl: 'http://test',
          storage: InMemoryTokenStorage(
            tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
          ),
          onSessionExpired: () {},
          adapter: adapter,
        ),
      ),
    );
    expect((await repo.status()).aiDaily, 20);
    expect(adapter.requests.single.path, '/v1/billing/subscription');
  });

  testWidgets(
    'a build without a store key shows the plan but no fake purchase',
    (tester) async {
      gateway = FakePurchasesGateway(available: false);
      await pumpSub(tester, [statusJson()]);
      expect(find.text('Plan gratuito'), findsOneWidget);
      expect(find.textContaining('20 análisis con IA'), findsOneWidget);
      expect(find.byKey(const Key('purchasesUnavailable')), findsOneWidget);
      expect(find.text('Suscribirme'), findsNothing);
      expect(find.byKey(const Key('restorePurchases')), findsNothing);
    },
  );

  testWidgets('server without webhook disables purchases too', (tester) async {
    await pumpSub(tester, [statusJson(purchasesEnabled: false)]);
    expect(find.byKey(const Key('purchasesUnavailable')), findsOneWidget);
    expect(find.text('Suscribirme'), findsNothing);
  });

  testWidgets('buying waits for the backend to confirm premium', (
    tester,
  ) async {
    final repo = await pumpSub(tester, [
      statusJson(),
      statusJson(), // first poll: webhook not processed yet
      statusJson(plan: 'premium', premium: premiumJson()),
    ]);
    expect(find.byKey(const Key('subscriptionSandbox')), findsOneWidget);
    expect(find.text(r'$ 4.999'), findsOneWidget);
    await tester.tap(find.text('Suscribirme'));
    await tester.pumpAndSettle();
    expect(gateway.purchases, [(testUser.id, 'monthly')]);
    expect(repo.calls, greaterThanOrEqualTo(3));
    expect(find.text('¡Listo! Premium está activo.'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);
    expect(find.textContaining('Se renueva el'), findsOneWidget);
    expect(find.text('Suscribirme'), findsNothing);
  });

  testWidgets(
    'a store purchase the backend has not confirmed is shown as pending',
    (tester) async {
      await pumpSub(tester, [statusJson()]);
      await tester.tap(find.text('Suscribirme'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('subscriptionPending')), findsOneWidget);
      expect(
        find.text('Plan gratuito'),
        findsOneWidget,
      ); // never assumed premium
    },
  );

  testWidgets(
    'cancelling in the store does nothing; store errors are reported',
    (tester) async {
      final repo = await pumpSub(tester, [statusJson()]);
      gateway.outcome = PurchaseOutcome.cancelled;
      await tester.tap(find.text('Suscribirme'));
      await tester.pumpAndSettle();
      expect(repo.calls, 2); // initial load + refresh, no confirmation polling
      expect(find.byType(SnackBar), findsNothing);

      gateway.storeError = PlatformException(code: '3');
      await tester.tap(find.text('Suscribirme'));
      await tester.pumpAndSettle();
      expect(
        find.text('La tienda no pudo completar la operación (3).'),
        findsOneWidget,
      );
    },
  );

  testWidgets('restore asks the store and then the backend', (tester) async {
    await pumpSub(tester, [
      statusJson(),
      statusJson(plan: 'premium', premium: premiumJson()),
    ]);
    await tester.tap(find.byKey(const Key('restorePurchases')));
    await tester.pumpAndSettle();
    expect(gateway.restores, [testUser.id]);
    expect(find.text('Premium'), findsOneWidget);
  });

  testWidgets(
    'cancelled-but-active, billing issue and ended plans are explained',
    (tester) async {
      await pumpSub(tester, [
        statusJson(
          plan: 'premium',
          premium: premiumJson(willRenew: false, billingIssue: true),
        ),
      ]);
      expect(find.textContaining('no se renueva'), findsOneWidget);
      expect(find.byKey(const Key('subscriptionBillingIssue')), findsOneWidget);
    },
  );

  testWidgets('an ended premium shows its end date on the free plan', (
    tester,
  ) async {
    await pumpSub(tester, [
      statusJson(
        premium: premiumJson(
          active: false,
          expiresAt: '2026-11-01T00:00:00.000Z',
          willRenew: false,
        ),
      ),
    ]);
    expect(find.text('Plan gratuito'), findsOneWidget);
    expect(find.textContaining('Premium terminó el'), findsOneWidget);
  });
}
