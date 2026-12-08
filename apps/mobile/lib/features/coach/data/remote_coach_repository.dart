import '../../../core/network/api_client.dart';
import '../domain/coach.dart';
import '../domain/coach_repository.dart';

/// Turns of history sent with each message (the server keeps nothing).
const coachHistoryTurns = 6;

class RemoteCoachRepository implements CoachRepository {
  RemoteCoachRepository(this._api);

  final ApiClient _api;

  @override
  Future<CoachReply> send(
    String message, {
    List<ChatMessage> history = const [],
    String? locale,
  }) async {
    final recent = history.length > coachHistoryTurns
        ? history.sublist(history.length - coachHistoryTurns)
        : history;
    return CoachReply.fromJson(
      await _api.postJson(
        '/v1/coach/messages',
        body: {
          'message': message,
          'history': [for (final m in recent) m.toHistoryJson()],
          'locale': ?locale,
        },
      ),
    );
  }

  @override
  Future<CoachSettings> settings() async =>
      CoachSettings.fromJson(await _api.getJson('/v1/coach/settings'));

  @override
  Future<CoachSettings> setMemoryEnabled(bool enabled) async =>
      CoachSettings.fromJson(
        await _api.putJson(
          '/v1/coach/settings',
          body: {'memoryEnabled': enabled},
        ),
      );

  @override
  Future<MemoryNote> addMemory(String text) async => MemoryNote.fromJson(
    await _api.postJson('/v1/coach/memory', body: {'text': text}),
  );

  @override
  Future<void> removeMemory(String id) => _api.delete('/v1/coach/memory/$id');

  @override
  Future<void> clearMemory() => _api.delete('/v1/coach/memory');
}
