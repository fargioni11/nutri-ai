import 'diary_models.dart';

abstract interface class DiaryRepository {
  /// Fetches the day (flushing pending writes first). Falls back to the
  /// cached copy when offline; throws `AppFailure` if nothing is cached.
  Future<DayResult> getDay(String date);

  Future<WriteResult<DiaryEntry>> addEntry(NewDiaryEntry entry);

  Future<DiaryEntry> updateEntry(String id, DiaryEntryPatch patch);

  Future<void> deleteEntry(String id);

  Future<WriteResult<WaterEntry>> addWater({
    required String clientId,
    required String date,
    required int amountMl,
  });

  /// Replays queued writes; returns the dates that changed.
  Future<Set<String>> syncPending();

  Stream<int> watchPendingCount();
}
