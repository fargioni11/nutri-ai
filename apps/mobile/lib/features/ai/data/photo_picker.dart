import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;
}

/// Returns the chosen photo, or `null` if the user cancelled.
typedef PhotoPicker = Future<PickedPhoto?> Function(PhotoSource source);

/// Downscaled + recompressed on device to stay well under the 5 MB API limit.
Future<PickedPhoto?> _pickWithImagePicker(PhotoSource source) async {
  final file = await ImagePicker().pickImage(
    source: source == PhotoSource.camera
        ? ImageSource.camera
        : ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  return PickedPhoto(bytes: await file.readAsBytes(), filename: file.name);
}

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => _pickWithImagePicker,
);
