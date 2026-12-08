import 'dart:typed_data';

import '../../../core/network/api_client.dart';
import '../domain/ai_models.dart';
import '../domain/ai_repository.dart';

class RemoteAiRepository implements AiRepository {
  RemoteAiRepository(this._api);

  static const path = '/v1/ai/meal-analysis';

  final ApiClient _api;

  @override
  Future<MealAnalysis> analyzeText(String text) async =>
      MealAnalysis.fromJson(await _api.postJson(path, body: {'text': text}));

  @override
  Future<MealAnalysis> analyzeImage(
    Uint8List bytes, {
    required String filename,
  }) async => MealAnalysis.fromJson(
    await _api.postMultipartFile(
      path,
      field: 'image',
      bytes: bytes,
      filename: filename,
    ),
  );
}
