/// Coach models (ADR-0013). Conversations live only in memory on the device.
library;

import '../../../core/models/json_utils.dart';

enum SafetyCategory {
  crisis,
  urgent,
  eatingDisorder('eating_disorder'),
  pregnancy,
  medical;

  const SafetyCategory([this._wire]);

  final String? _wire;

  String get wireName => _wire ?? name;

  static SafetyCategory? fromWire(Object? value) {
    for (final c in values) {
      if (c.wireName == value) return c;
    }
    return null;
  }
}

class CoachReply {
  const CoachReply({
    required this.isSafety,
    required this.reply,
    this.category,
    this.suggestions = const [],
    this.memoryProposal,
    this.isSimulated = false,
    this.remainingToday,
  });

  factory CoachReply.fromJson(Map<String, dynamic> json) => CoachReply(
    isSafety: json['kind'] == 'safety',
    category: SafetyCategory.fromWire(json['category']),
    reply: json['reply'] as String? ?? '',
    suggestions: switch (json['suggestions']) {
      final List<Object?> list => list.whereType<String>().toList(),
      _ => const [],
    },
    memoryProposal: json['memoryProposal'] as String?,
    // Absent ⇒ treated as simulated (never claim a real provider by default).
    isSimulated: json['isSimulated'] as bool? ?? true,
    remainingToday: readNum(json['remainingToday'])?.toInt(),
  );

  /// A fixed referral written by the backend (not by a model).
  final bool isSafety;
  final SafetyCategory? category;
  final String reply;
  final List<String> suggestions;
  final String? memoryProposal;
  final bool isSimulated;
  final int? remainingToday;
}

enum ChatRole { user, coach }

class ChatMessage {
  const ChatMessage.user(this.text) : role = ChatRole.user, reply = null;

  ChatMessage.coach(CoachReply this.reply)
    : role = ChatRole.coach,
      text = reply.reply;

  final ChatRole role;
  final String text;

  /// Set for coach messages.
  final CoachReply? reply;

  /// Wire shape for the `history` field.
  Map<String, String> toHistoryJson() => {
    'role': role == ChatRole.user ? 'user' : 'coach',
    'text': text.length > 1200 ? text.substring(0, 1200) : text,
  };
}

class MemoryNote {
  const MemoryNote({required this.id, required this.text});

  factory MemoryNote.fromJson(Map<String, dynamic> json) =>
      MemoryNote(id: json['id'] as String, text: json['text'] as String);

  final String id;
  final String text;
}

class CoachSettings {
  const CoachSettings({
    required this.memoryEnabled,
    required this.memory,
    required this.memoryMaxItems,
    required this.dailyLimit,
    required this.usedToday,
    required this.isSimulated,
  });

  factory CoachSettings.fromJson(Map<String, dynamic> json) => CoachSettings(
    memoryEnabled: json['memoryEnabled'] as bool? ?? false,
    memory: asJsonList(json['memory']).map(MemoryNote.fromJson).toList(),
    memoryMaxItems: readNum(json['memoryMaxItems'])?.toInt() ?? 20,
    dailyLimit: readNum(json['dailyLimit'])?.toInt() ?? 0,
    usedToday: readNum(json['usedToday'])?.toInt() ?? 0,
    isSimulated: json['isSimulated'] as bool? ?? true,
  );

  final bool memoryEnabled;
  final List<MemoryNote> memory;
  final int memoryMaxItems;
  final int dailyLimit;
  final int usedToday;
  final bool isSimulated;
}
