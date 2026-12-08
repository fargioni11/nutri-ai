import 'coach.dart';

abstract interface class CoachRepository {
  Future<CoachReply> send(
    String message, {
    List<ChatMessage> history = const [],
    String? locale,
  });

  Future<CoachSettings> settings();

  /// `false` deletes every memory note on the server.
  Future<CoachSettings> setMemoryEnabled(bool enabled);

  Future<MemoryNote> addMemory(String text);

  Future<void> removeMemory(String id);

  Future<void> clearMemory();
}
