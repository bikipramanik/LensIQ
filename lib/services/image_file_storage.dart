import 'dart:typed_data';

import 'image_file_storage_web.dart'
    if (dart.library.io) 'image_file_storage_io.dart' as platform;

/// Local file persistence contract for captured/uploaded scan images.
abstract class ImageFileStorage {
  const ImageFileStorage();

  /// Whether local file storage is supported on the active platform.
  bool get supportsFiles;

  /// Saves [bytes] for scan [id] and returns the persisted file path, or `null`
  /// when local file storage is unavailable or fails.
  Future<String?> saveImage(
    String id,
    Uint8List bytes, {
    String? preferredName,
  });

  /// Reads persisted bytes from [path], or returns `null` if unavailable.
  Future<Uint8List?> readImage(String path);

  /// Deletes the persisted image at [path] if it exists.
  Future<void> deleteImage(String path);

  /// Deletes all persisted scan images managed by this storage.
  Future<void> clearAll();
}

/// Creates the platform-appropriate [ImageFileStorage] implementation.
ImageFileStorage createPlatformImageFileStorage({
  Future<String> Function()? directoryPathProvider,
}) {
  return platform.createImageFileStorage(
    directoryPathProvider: directoryPathProvider,
  );
}
