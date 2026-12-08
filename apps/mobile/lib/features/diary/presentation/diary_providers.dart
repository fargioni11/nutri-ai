import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers.dart';
import '../../../core/utils/dates.dart';
import '../data/diary_providers.dart';
import '../domain/diary_models.dart';

/// Generates client-side idempotency keys (UUID v4). Overridable in tests.
final clientIdGeneratorProvider = Provider<String Function()>(
  (ref) =>
      () => const Uuid().v4(),
);

/// Current local date provider (overridable in tests).
final todayProvider = Provider<DateTime Function()>(
  (ref) =>
      () => dateOnly(DateTime.now()),
);

/// Selected day on the dashboard as `YYYY-MM-DD`.
class SelectedDay extends Notifier<String> {
  @override
  String build() => toApiDate(ref.read(todayProvider)());

  void select(String date) => state = date;

  void shift(int days) {
    final next = shiftApiDate(state, days);
    final today = toApiDate(ref.read(todayProvider)());
    if (next.compareTo(today) > 0) return;
    state = next;
  }

  void goToToday() => state = toApiDate(ref.read(todayProvider)());
}

final selectedDayProvider = NotifierProvider<SelectedDay, String>(
  SelectedDay.new,
);

/// Auto-disposed so a signed-out user never sees the previous user's data.
final daySummaryProvider = FutureProvider.autoDispose.family<DayResult, String>(
  (ref, date) => ref.watch(diaryRepositoryProvider).getDay(date),
);

final pendingSyncCountProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(diaryRepositoryProvider).watchPendingCount(),
);

/// Flushes the outbox when connectivity comes back and refreshes days.
final syncCoordinatorProvider = Provider<void>((ref) {
  ref.listen<AsyncValue<bool>>(onlineStatusProvider, (previous, next) async {
    if (previous?.value == false && next.value == true) {
      try {
        await ref.read(diaryRepositoryProvider).syncPending();
      } on Exception {
        return;
      }
      ref.invalidate(daySummaryProvider);
    }
  });
});

/// Diary mutations + cache invalidation, shared by several screens.
class DiaryActions {
  DiaryActions(this._ref);

  final Ref _ref;

  String newClientId() => _ref.read(clientIdGeneratorProvider)();

  Future<WriteResult<DiaryEntry>> addEntry(NewDiaryEntry entry) async {
    final result = await _ref.read(diaryRepositoryProvider).addEntry(entry);
    _ref.invalidate(daySummaryProvider(entry.date));
    return result;
  }

  Future<DiaryEntry> updateEntry(
    DiaryEntry entry,
    DiaryEntryPatch patch,
  ) async {
    final updated = await _ref
        .read(diaryRepositoryProvider)
        .updateEntry(entry.id, patch);
    _ref.invalidate(daySummaryProvider(entry.date));
    return updated;
  }

  Future<void> deleteEntry(DiaryEntry entry) async {
    await _ref.read(diaryRepositoryProvider).deleteEntry(entry.id);
    _ref.invalidate(daySummaryProvider(entry.date));
  }

  /// Re-creates a deleted entry with a NEW clientId (undo).
  Future<WriteResult<DiaryEntry>> restoreEntry(DiaryEntry entry) {
    final portion = entry.portion;
    final quantity = entry.quantity;
    return addEntry(
      NewDiaryEntry(
        clientId: newClientId(),
        date: entry.date,
        mealType: entry.mealType,
        foodId: entry.food.id,
        origin: entry.origin,
        amount: portion != null && quantity != null
            ? PortionAmount(portionId: portion.id, quantity: quantity)
            : GramsAmount(entry.grams),
      ),
    );
  }

  Future<WriteResult<WaterEntry>> addWater(String date, int amountMl) async {
    final result = await _ref
        .read(diaryRepositoryProvider)
        .addWater(clientId: newClientId(), date: date, amountMl: amountMl);
    _ref.invalidate(daySummaryProvider(date));
    return result;
  }
}

final diaryActionsProvider = Provider<DiaryActions>(DiaryActions.new);
