/// Plan state as computed by the backend from RevenueCat webhooks
/// (ADR-0015). The app never decides premium access on its own.
class SubscriptionStatus {
  const SubscriptionStatus({
    required this.premiumActive,
    required this.aiDaily,
    required this.coachDaily,
    required this.purchasesEnabled,
    required this.sandbox,
    this.expiresAt,
    this.willRenew = false,
    this.billingIssue = false,
    this.store,
    this.hadPremium = false,
  });

  factory SubscriptionStatus.fromJson(Map<String, dynamic> json) {
    final premium = json['premium'] as Map<String, dynamic>?;
    final limits = json['limits'] as Map<String, dynamic>? ?? const {};
    final expires = premium?['expiresAt'] as String?;
    return SubscriptionStatus(
      premiumActive: json['plan'] == 'premium',
      hadPremium: premium != null,
      expiresAt: expires == null ? null : DateTime.tryParse(expires)?.toLocal(),
      willRenew: premium?['willRenew'] == true,
      billingIssue: premium?['billingIssue'] == true,
      store: premium?['store'] as String?,
      aiDaily: (limits['aiDaily'] as num?)?.toInt() ?? 0,
      coachDaily: (limits['coachDaily'] as num?)?.toInt() ?? 0,
      purchasesEnabled: json['purchasesEnabled'] == true,
      sandbox: json['environment'] != 'production',
    );
  }

  final bool premiumActive;

  /// The account had premium at some point (expired, cancelled or active).
  final bool hadPremium;

  /// `null` with [premiumActive] means no expiry (lifetime).
  final DateTime? expiresAt;
  final bool willRenew;
  final bool billingIssue;
  final String? store;
  final int aiDaily;
  final int coachDaily;

  /// False until the server's RevenueCat webhook is configured.
  final bool purchasesEnabled;
  final bool sandbox;
}

/// A purchasable package as the store presents it (price already localized).
class PlanOffer {
  const PlanOffer({required this.id, required this.title, required this.price});

  final String id;
  final String title;
  final String price;
}

enum PurchaseOutcome { completed, cancelled }
