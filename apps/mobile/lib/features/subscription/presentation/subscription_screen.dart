import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/common.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/subscription_providers.dart';
import '../domain/subscription.dart';

/// Plan and purchases (ADR-0015). Logging food, water and weight is always
/// free; premium only raises the daily AI and coach limits.
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  List<PlanOffer>? _offers;
  Object? _offersError;
  var _busy = false;

  /// Shown when the store confirmed a purchase the backend has not seen yet.
  var _pending = false;

  String? get _userId => switch (ref.read(authControllerProvider)) {
    AuthSignedIn(:final user) => user.id,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    // The session may still be restoring: load offers once the user is known.
    ref.listenManual(
      authControllerProvider.select(
        (s) => s is AuthSignedIn ? s.user.id : null,
      ),
      (_, id) {
        if (id != null && _offers == null) _loadOffers();
      },
      fireImmediately: true,
    );
  }

  Future<void> _loadOffers() async {
    final gateway = ref.read(purchasesGatewayProvider);
    final userId = _userId;
    if (!gateway.available || userId == null) return;
    try {
      final offers = await gateway.offers(userId);
      if (mounted) {
        setState(() {
          _offers = offers;
          _offersError = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _offersError = e);
    }
  }

  /// Waits for the webhook to reach the server; never assumes premium.
  Future<bool> _awaitPremium() async {
    final poll = ref.read(purchaseConfirmationPollProvider);
    final repo = ref.read(subscriptionRepositoryProvider);
    for (var i = 0; i < poll.attempts; i++) {
      if ((await repo.status()).premiumActive) return true;
      await Future<void>.delayed(poll.delay);
    }
    return false;
  }

  Future<void> _run(Future<bool> Function() storeAction) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      final proceeded = await storeAction();
      if (!proceeded || !mounted) return;
      final confirmed = await _awaitPremium();
      if (!mounted) return;
      setState(() => _pending = !confirmed);
      showMessage(
        context,
        confirmed ? l10n.subscriptionActivated : l10n.subscriptionPending,
      );
    } on PlatformException catch (e) {
      if (mounted) showMessage(context, l10n.subscriptionStoreError(e.code));
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    } finally {
      ref.invalidate(subscriptionStatusProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  void _buy(PlanOffer offer) => _run(() async {
    final userId = _userId;
    if (userId == null) return false;
    final outcome = await ref
        .read(purchasesGatewayProvider)
        .purchase(userId, offer.id);
    return outcome == PurchaseOutcome.completed;
  });

  void _restore() => _run(() async {
    final userId = _userId;
    if (userId == null) return false;
    await ref.read(purchasesGatewayProvider).restore(userId);
    return true;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = ref.watch(subscriptionStatusProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.subscriptionTitle)),
      body: switch (status) {
        AsyncValue(:final value?) => _content(context, value),
        AsyncValue(:final error?) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(subscriptionStatusProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _content(BuildContext context, SubscriptionStatus s) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final gateway = ref.watch(purchasesGatewayProvider);
    final canBuy = gateway.available && s.purchasesEnabled;
    String date(DateTime d) => DateFormat.yMMMd(locale).format(d);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (s.sandbox && canBuy) ...[
          InfoBanner(
            key: const Key('subscriptionSandbox'),
            icon: Icons.science_outlined,
            message: l10n.subscriptionSandbox,
          ),
          const SizedBox(height: 12),
        ],
        Card(
          key: const Key('subscriptionPlan'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.premiumActive ? l10n.planPremium : l10n.planFree,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                if (s.premiumActive)
                  Text(switch (s.expiresAt) {
                    null => l10n.planNoExpiry,
                    final d when s.willRenew => l10n.planRenewsOn(date(d)),
                    final d => l10n.planEndsOn(date(d)),
                  })
                else if (s.hadPremium && s.expiresAt != null)
                  Text(l10n.planEndedOn(date(s.expiresAt!))),
                const SizedBox(height: 12),
                Text(l10n.planLimits(s.aiDaily, s.coachDaily)),
              ],
            ),
          ),
        ),
        if (s.billingIssue) ...[
          const SizedBox(height: 12),
          InfoBanner(
            key: const Key('subscriptionBillingIssue'),
            icon: Icons.credit_card_outlined,
            message: l10n.subscriptionBillingIssue,
          ),
        ],
        if (_pending) ...[
          const SizedBox(height: 12),
          InfoBanner(
            key: const Key('subscriptionPending'),
            icon: Icons.hourglass_empty_rounded,
            message: l10n.subscriptionPending,
          ),
        ],
        const SizedBox(height: 16),
        SectionTitle(l10n.premiumIncludes),
        Text(l10n.premiumIncludesBody),
        const SizedBox(height: 16),
        if (!canBuy)
          InfoBanner(
            key: const Key('purchasesUnavailable'),
            icon: Icons.info_outline_rounded,
            message: l10n.purchasesUnavailable,
          )
        else ...[
          if (!s.premiumActive) ...[
            if (_offersError != null)
              ErrorView(error: _offersError!, onRetry: _loadOffers)
            else if (_offers == null)
              const Center(child: CircularProgressIndicator())
            else if (_offers!.isEmpty)
              Text(l10n.noOffers)
            else
              for (final offer in _offers!)
                Card(
                  child: ListTile(
                    key: Key('offer_${offer.id}'),
                    title: Text(offer.title),
                    subtitle: Text(offer.price),
                    trailing: FilledButton(
                      onPressed: _busy ? null : () => _buy(offer),
                      child: Text(l10n.subscribe),
                    ),
                  ),
                ),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('restorePurchases'),
              onPressed: _busy ? null : _restore,
              child: Text(l10n.restorePurchases),
            ),
          ),
          Text(l10n.manageInStore, style: theme.textTheme.bodySmall),
        ],
        if (_busy) ...[
          const SizedBox(height: 16),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }
}
