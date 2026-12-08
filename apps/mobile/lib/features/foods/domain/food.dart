import '../../../core/models/json_utils.dart';
import '../../../core/models/nutrients.dart';

class FoodSource {
  const FoodSource({
    required this.code,
    required this.label,
    this.reference,
    required this.isSynthetic,
  });

  factory FoodSource.fromJson(Map<String, dynamic> json) => FoodSource(
    code: json['code'] as String? ?? 'USER',
    label: json['label'] as String? ?? '',
    reference: json['reference'] as String?,
    isSynthetic: json['isSynthetic'] as bool? ?? false,
  );

  /// `SYNTHETIC_DEMO` | `USDA_FDC` | `OFF` | `USER`.
  final String code;
  final String label;
  final String? reference;
  final bool isSynthetic;

  Map<String, dynamic> toJson() => {
    'code': code,
    'label': label,
    'reference': reference,
    'isSynthetic': isSynthetic,
  };
}

class Portion {
  const Portion({required this.id, required this.label, required this.grams});

  factory Portion.fromJson(Map<String, dynamic> json) => Portion(
    id: json['id'] as String,
    label: json['label'] as String? ?? '',
    grams: readRequiredNum(json['grams'], 'grams'),
  );

  static Portion? maybeFromJson(Object? json) =>
      json is Map<String, dynamic> ? Portion.fromJson(json) : null;

  final String id;
  final String label;
  final num grams;

  Map<String, dynamic> toJson() => {'id': id, 'label': label, 'grams': grams};
}

class FoodSummary {
  const FoodSummary({
    required this.id,
    required this.name,
    this.brand,
    this.state,
    required this.source,
    this.energyKcalPer100g,
    this.defaultPortion,
  });

  factory FoodSummary.fromJson(Map<String, dynamic> json) => FoodSummary(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    brand: json['brand'] as String?,
    state: json['state'] as String?,
    source: FoodSource.fromJson(asJsonMap(json['source'])),
    energyKcalPer100g: readNum(json['energyKcalPer100g']),
    defaultPortion: Portion.maybeFromJson(json['defaultPortion']),
  );

  final String id;
  final String name;
  final String? brand;

  /// `raw` | `cooked` | `prepared` | `packaged`.
  final String? state;
  final FoodSource source;
  final num? energyKcalPer100g;
  final Portion? defaultPortion;
}

class FoodDetail extends FoodSummary {
  const FoodDetail({
    required super.id,
    required super.name,
    super.brand,
    super.state,
    required super.source,
    super.energyKcalPer100g,
    super.defaultPortion,
    this.barcode,
    required this.nutrientsPer100g,
    this.portions = const [],
  });

  factory FoodDetail.fromJson(Map<String, dynamic> json) {
    final summary = FoodSummary.fromJson(json);
    return FoodDetail(
      id: summary.id,
      name: summary.name,
      brand: summary.brand,
      state: summary.state,
      source: summary.source,
      energyKcalPer100g: summary.energyKcalPer100g,
      defaultPortion: summary.defaultPortion,
      barcode: json['barcode'] as String?,
      nutrientsPer100g: Nutrients.fromJson(asJsonMap(json['nutrientsPer100g'])),
      portions: asJsonList(json['portions']).map(Portion.fromJson).toList(),
    );
  }

  final String? barcode;
  final Nutrients nutrientsPer100g;
  final List<Portion> portions;
}

class FoodPage {
  const FoodPage({required this.items, this.nextCursor});

  factory FoodPage.fromJson(Map<String, dynamic> json) => FoodPage(
    items: asJsonList(json['items']).map(FoodSummary.fromJson).toList(),
    nextCursor: json['nextCursor'] as String?,
  );

  final List<FoodSummary> items;
  final String? nextCursor;
}

class NewPortion {
  const NewPortion({required this.label, required this.grams});

  final String label;
  final num grams;

  Map<String, dynamic> toJson() => {'label': label, 'grams': grams};
}

/// Body for `POST /v1/foods` (user-created food).
class CreateFoodInput {
  const CreateFoodInput({
    required this.name,
    this.brand,
    this.barcode,
    required this.nutrientsPer100g,
    this.portions = const [],
  });

  final String name;
  final String? brand;
  final String? barcode;
  final Nutrients nutrientsPer100g;
  final List<NewPortion> portions;

  Map<String, dynamic> toJson() => {
    'name': name,
    if (brand != null && brand!.isNotEmpty) 'brand': brand,
    if (barcode != null && barcode!.isNotEmpty) 'barcode': barcode,
    'nutrientsPer100g': nutrientsPer100g.toJson(),
    if (portions.isNotEmpty) 'portions': [for (final p in portions) p.toJson()],
  };
}
