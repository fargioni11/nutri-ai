/// Reads a nullable number. `null` means UNKNOWN and must never become 0.
num? readNum(Object? value) => value is num ? value : null;

num readRequiredNum(Object? value, String field) {
  if (value is num) return value;
  throw FormatException('Expected number for "$field", got $value');
}

Map<String, dynamic> asJsonMap(Object? value) =>
    value is Map<String, dynamic> ? value : <String, dynamic>{};

List<Map<String, dynamic>> asJsonList(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : const [];
