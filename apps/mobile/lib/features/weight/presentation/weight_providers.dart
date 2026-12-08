import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/dates.dart';
import '../../diary/presentation/diary_providers.dart';
import '../data/weight_providers.dart';
import '../domain/weight.dart';

/// Number of days shown in the chart and list.
const weightWindowDays = 30;

/// Weights for the last [weightWindowDays] days, ascending by date.
final recentWeightsProvider = FutureProvider.autoDispose<List<WeightEntry>>((
  ref,
) async {
  final today = ref.watch(todayProvider)();
  final items = await ref
      .watch(weightRepositoryProvider)
      .list(
        from: toApiDate(addDays(today, -(weightWindowDays - 1))),
        to: toApiDate(today),
      );
  return [...items]..sort((a, b) => a.date.compareTo(b.date));
});
