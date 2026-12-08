import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../domain/subscription.dart';

/// Store purchases through RevenueCat (ADR-0015). The app only starts
/// purchases; access is granted by the backend once RevenueCat's webhook
/// arrives, so the gateway never reports "premium" itself.
abstract interface class PurchasesGateway {
  /// False when this build has no RevenueCat key (no fake purchases).
  bool get available;

  Future<List<PlanOffer>> offers(String userId);
  Future<PurchaseOutcome> purchase(String userId, String offerId);
  Future<void> restore(String userId);
}

/// Builds without a RevenueCat public SDK key.
class UnavailablePurchasesGateway implements PurchasesGateway {
  const UnavailablePurchasesGateway();

  @override
  bool get available => false;

  @override
  Future<List<PlanOffer>> offers(String userId) async => const [];

  @override
  Future<PurchaseOutcome> purchase(String userId, String offerId) =>
      throw StateError('Purchases are not available in this build');

  @override
  Future<void> restore(String userId) =>
      throw StateError('Purchases are not available in this build');
}

/// Public SDK keys per platform, passed at build time:
/// `--dart-define=REVENUECAT_APPLE_KEY=appl_…` / `REVENUECAT_GOOGLE_KEY=goog_…`.
/// They are public identifiers, not secrets; secrets stay on the server.
PurchasesGateway createPurchasesGateway() {
  const apple = String.fromEnvironment('REVENUECAT_APPLE_KEY');
  const google = String.fromEnvironment('REVENUECAT_GOOGLE_KEY');
  final key = Platform.isIOS
      ? apple
      : Platform.isAndroid
      ? google
      : '';
  return key.isEmpty
      ? const UnavailablePurchasesGateway()
      : RevenueCatPurchasesGateway(key);
}

class RevenueCatPurchasesGateway implements PurchasesGateway {
  RevenueCatPurchasesGateway(this._apiKey);

  final String _apiKey;
  final _packages = <String, Package>{};

  @override
  bool get available => true;

  /// RevenueCat's app user id is our account id, so webhooks map to the user.
  Future<void> _identify(String userId) async {
    if (!await Purchases.isConfigured) {
      await Purchases.configure(
        PurchasesConfiguration(_apiKey)..appUserID = userId,
      );
    } else if (await Purchases.appUserID != userId) {
      await Purchases.logIn(userId);
    }
  }

  @override
  Future<List<PlanOffer>> offers(String userId) async {
    await _identify(userId);
    final current = (await Purchases.getOfferings()).current;
    _packages
      ..clear()
      ..addEntries(
        (current?.availablePackages ?? const <Package>[]).map(
          (p) => MapEntry(p.identifier, p),
        ),
      );
    return [
      for (final p in _packages.values)
        PlanOffer(
          id: p.identifier,
          title: p.storeProduct.title,
          price: p.storeProduct.priceString,
        ),
    ];
  }

  @override
  Future<PurchaseOutcome> purchase(String userId, String offerId) async {
    await _identify(userId);
    final package = _packages[offerId];
    if (package == null) throw StateError('Unknown offer $offerId');
    try {
      await Purchases.purchase(PurchaseParams.package(package));
      return PurchaseOutcome.completed;
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseOutcome.cancelled;
      }
      rethrow;
    }
  }

  @override
  Future<void> restore(String userId) async {
    await _identify(userId);
    await Purchases.restorePurchases();
  }
}
