import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';

/// The person's data as returned by `GET /v1/me/export` (ADR-0014).
class ExportFile {
  const ExportFile({required this.bytes, required this.filename});

  final List<int> bytes;
  final String filename;
}

class DataExportRepository {
  DataExportRepository(this._api);

  final ApiClient _api;

  Future<ExportFile> download({DateTime? now}) async {
    final result = await _api.getBytes('/v1/me/export');
    final day = (now ?? DateTime.now()).toIso8601String().substring(0, 10);
    return ExportFile(
      bytes: result.bytes,
      filename: _safeName(result.filename) ?? 'nutri-ai-export-$day.json',
    );
  }

  /// Only a plain file name is accepted from the server (no paths).
  static String? _safeName(String? name) =>
      name != null && RegExp(r'^[\w.-]{1,100}\.json$').hasMatch(name)
      ? name
      : null;
}

/// Hands the file to the OS share sheet (save to Files/Drive, send, …).
abstract interface class ExportSharer {
  /// True when the person completed the share; false when dismissed.
  Future<bool> share(ExportFile file);
}

/// Writes the file to a dedicated folder of the app's cache only for the
/// share. The receiving app may still be reading it after the sheet closes, so
/// earlier exports are deleted when a new one starts (the OS also clears the
/// cache).
class SystemExportSharer implements ExportSharer {
  @override
  Future<bool> share(ExportFile file) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/exports');
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final path = File('${dir.path}/${file.filename}');
    await path.writeAsBytes(file.bytes, flush: true);
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path.path, mimeType: 'application/json')],
        fileNameOverrides: [file.filename],
      ),
    );
    return result.status == ShareResultStatus.success;
  }
}

final dataExportRepositoryProvider = Provider<DataExportRepository>(
  (ref) => DataExportRepository(ref.watch(apiClientProvider)),
);

final exportSharerProvider = Provider<ExportSharer>(
  (ref) => SystemExportSharer(),
);
