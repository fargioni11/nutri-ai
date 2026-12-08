import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/food_providers.dart';
import '../domain/food.dart';

final foodDetailProvider = FutureProvider.autoDispose
    .family<FoodDetail, String>(
      (ref, id) => ref.watch(foodRepositoryProvider).getFood(id),
    );
