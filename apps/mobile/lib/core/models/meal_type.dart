enum MealType {
  breakfast,
  lunch,
  dinner,
  snack;

  static MealType fromJson(String value) =>
      MealType.values.firstWhere((m) => m.name == value, orElse: () => snack);
}

enum EntryOrigin {
  search,
  barcode,
  manual,
  aiPhoto('ai_photo'),
  aiText('ai_text'),
  recipe,
  plan;

  const EntryOrigin([this._wire]);

  final String? _wire;

  String get wireName => _wire ?? name;

  static EntryOrigin fromJson(String? value) => EntryOrigin.values.firstWhere(
    (o) => o.wireName == value,
    orElse: () => search,
  );
}
