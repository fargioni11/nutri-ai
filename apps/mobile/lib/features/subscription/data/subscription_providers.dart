import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import '../domain/subscription.dart';
import 'purchases_gateway.dart';

class SubscriptionRepository {
  SubscriptionRepository(this._api);

  final ApiClient _api;

  Future<SubscriptionStatus> status() async => SubscriptionStatus.fromJson(
    await _api.getJson('/v1/billing/subscription'),
  );
}

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => SubscriptionRepository(ref.watch(apiClientProvider)),
);

final subscriptionStatusProvider =
    FutureProvider.autoDispose<SubscriptionStatus>(
      (ref) => ref.watch(subscriptionRepositoryProvider).status(),
    );

final purchasesGatewayProvider = Provider<PurchasesGateway>(
  (ref) => createPurchasesGateway(),
);

/// How long to wait for the backend to reflect a purchase (webhook latency).
final purchaseConfirmationPollProvider =
    Provider<({int attempts, Duration delay})>(
      (ref) => (attempts: 6, delay: const Duration(seconds: 2)),
    );
