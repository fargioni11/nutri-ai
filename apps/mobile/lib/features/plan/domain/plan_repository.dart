import '../../diary/domain/diary_models.dart';
import 'plan.dart';

/// Online-only meal plan (planned ahead; quantities computed by the backend).
abstract interface class PlanRepository {
  Future<PlanRange> range(String from, {int days = PlanLimits.days});

  Future<PlanEntry> save(String id, PlanEntryInput input);

  Future<void> delete(String id);

  /// Logs the item in the diary; returns the created (or existing) entry.
  Future<DiaryEntry> log(String id);

  /// Adds what the not-yet-logged items of the range need; returns item count.
  Future<int> toShoppingList(String requestId, String from, int days);
}
