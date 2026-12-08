import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/models/nutrients.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../domain/diary_models.dart';
import 'diary_providers.dart';
import 'edit_entry_sheet.dart';
import 'widgets/energy_ring.dart';
import 'widgets/meal_section.dart';
import 'widgets/nutrient_bar.dart';
import 'widgets/water_card.dart';
import '../../shopping/data/shopping_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncCoordinatorProvider);
    ref.watch(shoppingSyncCoordinatorProvider);
    final date = ref.watch(selectedDayProvider);
    final day = ref.watch(daySummaryProvider(date));
    final online = ref.watch(onlineStatusProvider).value ?? true;
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    final l10n = context.l10n;

    Future<void> refresh() async {
      try {
        ref.invalidate(daySummaryProvider(date));
        await ref.read(daySummaryProvider(date).future);
      } on Exception {
        // The error state is rendered by the provider.
      }
    }

    final result = day.value;
    final fromCache = result?.fromCache ?? false;
    final showOffline = !online || fromCache;

    return Scaffold(
      appBar: _DayAppBar(date: date),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: switch (day) {
          AsyncValue(:final value?) => _DayContent(
            result: value,
            offline: showOffline,
            pending: pending,
          ),
          AsyncValue(:final error?) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (showOffline)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: InfoBanner(
                    icon: Icons.wifi_off_rounded,
                    message: l10n.offlineBannerNoData,
                  ),
                ),
              SizedBox(
                height: 420,
                child: ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(daySummaryProvider(date)),
                ),
              ),
            ],
          ),
          _ => const _DashboardSkeleton(),
        },
      ),
    );
  }
}

class _DayAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _DayAppBar({required this.date});

  final String date;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider)();
    final current = parseApiDate(date);
    final isToday = isSameDay(current, today);
    final title = isToday
        ? l10n.today
        : isSameDay(current, addDays(today, -1))
        ? l10n.yesterday
        : DateFormat.MMMEd(context.localeName).format(current);
    final controller = ref.read(selectedDayProvider.notifier);
    return AppBar(
      title: Semantics(
        header: true,
        child: Text(title, key: const Key('dayTitle')),
      ),
      actions: [
        IconButton(
          key: const Key('previousDay'),
          tooltip: l10n.previousDay,
          onPressed: () => controller.shift(-1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        if (!isToday)
          IconButton(
            tooltip: l10n.goToToday,
            onPressed: controller.goToToday,
            icon: const Icon(Icons.today_rounded),
          ),
        IconButton(
          key: const Key('nextDay'),
          tooltip: l10n.nextDay,
          onPressed: isToday ? null : () => controller.shift(1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _DayContent extends ConsumerStatefulWidget {
  const _DayContent({
    required this.result,
    required this.offline,
    required this.pending,
  });

  final DayResult result;
  final bool offline;
  final int pending;

  @override
  ConsumerState<_DayContent> createState() => _DayContentState();
}

class _DayContentState extends ConsumerState<_DayContent> {
  /// Entries swiped away but possibly still present until the day reloads.
  final _removedIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final offline = widget.offline;
    final pending = widget.pending;
    final l10n = context.l10n;
    final summary = result.summary;
    final targets = summary.targets;
    final colors = context.nutritionColors;
    final actions = ref.read(diaryActionsProvider);

    void openSearch(MealType meal) =>
        context.push('/foods/search?meal=${meal.name}&date=${summary.date}');

    Future<void> addWater(int ml) async {
      confirmHaptic(ref);
      try {
        final r = await actions.addWater(summary.date, ml);
        if (!context.mounted) return;
        showMessage(
          context,
          r is WriteQueued ? l10n.entryQueued : l10n.waterAdded('$ml'),
        );
      } catch (e) {
        if (context.mounted) showMessage(context, failureMessage(l10n, e));
      }
    }

    Future<void> delete(DiaryEntry entry) async {
      setState(() => _removedIds.add(entry.id));
      try {
        await actions.deleteEntry(entry);
        if (!context.mounted) return;
        showMessage(
          context,
          l10n.entryDeleted,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => actions.restoreEntry(entry),
          ),
        );
      } catch (e) {
        if (mounted) setState(() => _removedIds.remove(entry.id));
        ref.invalidate(daySummaryProvider(summary.date));
        if (context.mounted) showMessage(context, failureMessage(l10n, e));
      }
    }

    return ListView(
      key: const Key('dashboardList'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (offline) ...[
          InfoBanner(
            key: const Key('offlineBanner'),
            icon: Icons.wifi_off_rounded,
            message: l10n.offlineBanner,
          ),
          const SizedBox(height: 12),
        ],
        if (pending > 0) ...[
          InfoBanner(
            icon: Icons.cloud_upload_outlined,
            message: l10n.pendingSync(pending),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SectionTitle(l10n.energy),
                ),
                EnergyRing(
                  consumed: summary.totals.energyKcal,
                  target: targets?.energyKcal,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(l10n.macrosTitle),
                NutrientBar(
                  label: l10n.protein,
                  value: summary.totals.proteinG,
                  target: targets?.proteinG,
                  color: colors.protein,
                  incomplete: summary.isIncomplete(NutrientKey.proteinG),
                ),
                NutrientBar(
                  label: l10n.carbs,
                  value: summary.totals.carbsG,
                  target: targets?.carbsG,
                  color: colors.carbs,
                  incomplete: summary.isIncomplete(NutrientKey.carbsG),
                ),
                NutrientBar(
                  label: l10n.fat,
                  value: summary.totals.fatG,
                  target: targets?.fatG,
                  color: colors.fat,
                  incomplete: summary.isIncomplete(NutrientKey.fatG),
                ),
                NutrientBar(
                  label: l10n.fiber,
                  value: summary.totals.fiberG,
                  target: targets?.fiberG,
                  color: colors.fiber,
                  incomplete: summary.isIncomplete(NutrientKey.fiberG),
                ),
                if (summary.hasIncompleteData) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '* ${l10n.incompleteDataHint}',
                          key: const Key('incompleteHint'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        WaterCard(water: summary.water, onAdd: addWater),
        const SizedBox(height: 12),
        if (summary.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Text(
              l10n.dayEmptyHint,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
        for (final meal in summary.orderedMeals) ...[
          MealSection(
            meal: MealSummary(
              mealType: meal.mealType,
              totals: meal.totals,
              entries: [
                for (final e in meal.entries)
                  if (!_removedIds.contains(e.id)) e,
              ],
            ),
            readOnly: result.fromCache,
            onAdd: () => openSearch(meal.mealType),
            onEdit: (entry) => showEditEntrySheet(context, entry),
            onDelete: delete,
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: ListTile(
            key: const Key('openHabits'),
            leading: const Icon(Icons.self_improvement_rounded),
            title: Text(l10n.habitsOpen),
            subtitle: Text(l10n.habitsOpenSubtitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/habits'),
          ),
        ),
      ],
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      child: ListView(
        key: const Key('dashboardSkeleton'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: const [
          SkeletonBox(height: 240, radius: 24),
          SizedBox(height: 12),
          SkeletonBox(height: 180, radius: 24),
          SizedBox(height: 12),
          SkeletonBox(height: 140, radius: 24),
          SizedBox(height: 12),
          SkeletonBox(height: 120, radius: 24),
        ],
      ),
    );
  }
}
