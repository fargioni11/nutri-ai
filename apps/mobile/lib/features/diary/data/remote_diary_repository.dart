import '../../../core/db/day_cache_store.dart';
import '../../../core/db/outbox_store.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/app_failure.dart';
import '../domain/diary_models.dart';
import '../domain/diary_repository.dart';

/// API-backed diary with an offline cache (per day) and an outbox for
/// idempotent creates (diary entries and hydration, keyed by `clientId`).
class RemoteDiaryRepository implements DiaryRepository {
  RemoteDiaryRepository({
    required this._api,
    required this._cache,
    required this._outbox,
  });

  final ApiClient _api;
  final DayCacheStore _cache;
  final OutboxStore _outbox;

  static const _entriesPath = '/v1/diary/entries';
  static const _hydrationPath = '/v1/hydration/entries';

  @override
  Future<DayResult> getDay(String date) async {
    try {
      await syncPending();
    } on AppFailure {
      // A failed sync must not block reading the day.
    }
    try {
      final json = await _api.getJson('/v1/diary/days/$date');
      final summary = DaySummary.fromJson(json);
      await _cache.save(date, json);
      return DayResult(summary: summary, fromCache: false);
    } on AppFailure catch (failure) {
      if (!failure.isNetwork) rethrow;
      final cached = await _cache.read(date);
      if (cached == null) rethrow;
      return DayResult(
        summary: DaySummary.fromJson(cached.json),
        fromCache: true,
        cachedAt: cached.fetchedAt,
      );
    }
  }

  @override
  Future<WriteResult<DiaryEntry>> addEntry(NewDiaryEntry entry) async {
    final body = entry.toJson();
    try {
      final json = await _api.postJson(_entriesPath, body: body);
      return WriteDone(DiaryEntry.fromJson(json));
    } on AppFailure catch (failure) {
      if (!failure.isNetwork) rethrow;
      await _outbox.enqueue(
        kind: OutboxKind.diaryEntry,
        clientId: entry.clientId,
        date: entry.date,
        payload: body,
      );
      return const WriteQueued();
    }
  }

  @override
  Future<DiaryEntry> updateEntry(String id, DiaryEntryPatch patch) async =>
      DiaryEntry.fromJson(
        await _api.patchJson('$_entriesPath/$id', body: patch.toJson()),
      );

  @override
  Future<void> deleteEntry(String id) => _api.delete('$_entriesPath/$id');

  @override
  Future<WriteResult<WaterEntry>> addWater({
    required String clientId,
    required String date,
    required int amountMl,
  }) async {
    final body = {'clientId': clientId, 'date': date, 'amountMl': amountMl};
    try {
      final json = await _api.postJson(_hydrationPath, body: body);
      return WriteDone(WaterEntry.fromJson(json));
    } on AppFailure catch (failure) {
      if (!failure.isNetwork) rethrow;
      await _outbox.enqueue(
        kind: OutboxKind.hydrationEntry,
        clientId: clientId,
        date: date,
        payload: body,
      );
      return const WriteQueued();
    }
  }

  @override
  Future<Set<String>> syncPending() async {
    final result = await _outbox.flush((kind, payload) async {
      final path = switch (kind) {
        OutboxKind.diaryEntry => _entriesPath,
        OutboxKind.hydrationEntry => _hydrationPath,
        // Not in [OutboxKind.diary]; flushed by the shopping repository.
        OutboxKind.shoppingPut || OutboxKind.shoppingDelete => throw StateError(
          'not a diary kind: $kind',
        ),
      };
      await _api.postJson(path, body: payload);
    }, kinds: OutboxKind.diary);
    return result.affectedDates;
  }

  @override
  Stream<int> watchPendingCount() =>
      _outbox.watchPendingCount(kinds: OutboxKind.diary);
}
