import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers.dart';
import '../../../core/utils/dates.dart';
import '../../diary/presentation/diary_providers.dart';
import '../domain/plan.dart';
import '../domain/plan_repository.dart';
import 'remote_plan_repository.dart';

final planRepositoryProvider = Provider<PlanRepository>(
  (ref) => RemotePlanRepository(ref.watch(apiClientProvider)),
);

/// Plan entry ids / request ids (UUID v4). Overridable in tests.
final planIdGeneratorProvider = Provider<String Function()>(
  (ref) =>
      () => const Uuid().v4(),
);

/// Monday (`YYYY-MM-DD`) of the week shown in the plan.
class SelectedPlanWeek extends Notifier<String> {
  @override
  String build() => toApiDate(startOfWeek(ref.read(todayProvider)()));

  void shift(int weeks) => state = shiftApiDate(state, 7 * weeks);

  void goToCurrent() => state = build();
}

final selectedPlanWeekProvider = NotifierProvider<SelectedPlanWeek, String>(
  SelectedPlanWeek.new,
);

/// Auto-disposed so a signed-out user never sees the previous user's plan.
final planWeekProvider = FutureProvider.autoDispose.family<PlanRange, String>(
  (ref, from) => ref.watch(planRepositoryProvider).range(from),
);
