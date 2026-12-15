import 'dart:typed_data';

import 'image_file_storage.dart';

ImageFileStorage createImageFileStorage({
  Future<String> Function()? directoryPathProvider,
}) {
  return const WebImageFileStorage();
}

/// Web no-op [ImageFileStorage]; avoids storing raw image blobs in browser storage.
class WebImageFileStorage extends ImageFileStorage {
  const WebImageFileStorage();

  @override
  bool get supportsFiles => false;

  @override
  Future<String?> saveImage(
    String id,
    Uint8List bytes, {
    String? preferredName,
  }) async {
    return null;
  }

  @override
  Future<Uint8List?> readImage(String path) async {
    return null;
  }

  @override
  Future<void> deleteImage(String path) async {}

  @override
  Future<void> clearAll() async {}
}
