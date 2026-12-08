import 'dart:typed_data';

import 'ai_models.dart';

abstract interface class AiRepository {
  /// Analyzes a free-text meal description (≤ 500 chars).
  Future<MealAnalysis> analyzeText(String text);

  /// Analyzes a meal photo (jpeg/png/webp ≤ 5 MB). The image is not stored.
  Future<MealAnalysis> analyzeImage(
    Uint8List bytes, {
    required String filename,
  });
}
