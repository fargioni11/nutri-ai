import '../../../core/models/json_utils.dart';

/// Limits mirrored from the API contract (validated again by the backend).
abstract final class ShoppingLimits {
  static const labelMax = 120;
  static const gramsMax = 100000;
  static const servingsMin = 0.5;
  static const servingsMax = 100.0;
  static const recipesMax = 20;
}

/// One line of the shopping list. `grams == null` means "amount not set".
class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.label,
    this.foodId,
    this.grams,
    this.checked = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ShoppingItem.fromJson(Map<String, dynamic> json) => ShoppingItem(
    id: json['id'] as String,
    label: json['label'] as String? ?? '',
    foodId: json['foodId'] as String?,
    grams: readNum(json['grams']),
    checked: json['checked'] as bool? ?? false,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  final String id;
  final String label;
  final String? foodId;
  final num? grams;
  final bool checked;
  final DateTime createdAt;
  final DateTime updatedAt;

  ShoppingItem copyWith({
    String? label,
    num? Function()? grams,
    bool? checked,
    DateTime? updatedAt,
  }) => ShoppingItem(
    id: id,
    label: label ?? this.label,
    foodId: foodId,
    grams: grams == null ? this.grams : grams(),
    checked: checked ?? this.checked,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// Body of `PUT /v1/shopping-list/items/{id}` (full state).
  Map<String, dynamic> toInputJson() => {
    'label': label,
    'foodId': foodId,
    'grams': grams,
    'checked': checked,
  };

  /// Same shape as the API DTO; used for the offline cache.
  Map<String, dynamic> toJson() => {
    'id': id,
    ...toInputJson(),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };
}

/// Pending first, then oldest first (same order as the API).
List<ShoppingItem> sortShoppingItems(Iterable<ShoppingItem> items) =>
    items.toList()..sort((a, b) {
      if (a.checked != b.checked) return a.checked ? 1 : -1;
      final byDate = a.createdAt.compareTo(b.createdAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

/// A recipe and how many servings of it to shop for.
class RecipeSelection {
  const RecipeSelection({required this.recipeId, required this.servings});

  final String recipeId;
  final num servings;

  Map<String, dynamic> toJson() => {'recipeId': recipeId, 'servings': servings};
}

enum ShoppingSyncStatus {
  /// Every local change reached the server and the list was refreshed.
  synced,

  /// Offline or server unreachable: showing the local copy.
  offline,
}

class ShoppingSyncResult {
  const ShoppingSyncResult(this.status, {this.dropped = 0});

  final ShoppingSyncStatus status;

  /// Local changes the server rejected for good (e.g. list full).
  final int dropped;
}
