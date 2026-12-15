import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'image_file_storage.dart';

ImageFileStorage createImageFileStorage({
  Future<String> Function()? directoryPathProvider,
}) {
  return IoImageFileStorage(directoryPathProvider: directoryPathProvider);
}

/// Native filesystem-backed [ImageFileStorage] storing scan images under
/// `<appSupportDir>/lensiq_scans/`.
class IoImageFileStorage extends ImageFileStorage {
  const IoImageFileStorage({
    this.directoryPathProvider,
  });

  final Future<String> Function()? directoryPathProvider;

  static const String _folderName = 'lensiq_scans';
  static const Set<String> _allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
  };

  @override
  bool get supportsFiles => true;

  Future<Directory?> _resolveScansDirectory({bool create = false}) async {
    try {
      final basePath = directoryPathProvider != null
          ? await directoryPathProvider!()
          : (await getApplicationSupportDirectory()).path;
      final dir = Directory('$basePath${Platform.pathSeparator}$_folderName');
      if (create && !await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  String _sanitizeId(String id) {
    final cleaned = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return cleaned.isEmpty ? 'scan' : cleaned;
  }

  String _resolveExtension(String? preferredName) {
    if (preferredName == null || !preferredName.contains('.')) {
      return 'jpg';
    }
    final ext = preferredName.split('.').last.toLowerCase().trim();
    if (_allowedExtensions.contains(ext)) {
      return ext;
    }
    return 'jpg';
  }

  @override
  Future<String?> saveImage(
    String id,
    Uint8List bytes, {
    String? preferredName,
  }) async {
    if (bytes.isEmpty) return null;
    try {
      final dir = await _resolveScansDirectory(create: true);
      if (dir == null) return null;

      final safeId = _sanitizeId(id);
      final ext = _resolveExtension(preferredName);
      final file = File('${dir.path}${Platform.pathSeparator}$safeId.$ext');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Uint8List?> readImage(String path) async {
    if (path.isEmpty) return null;
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteImage(String path) async {
    if (path.isEmpty) return;
    try {
      final dir = await _resolveScansDirectory();
      final file = File(path);
      if (!await file.exists()) return;
      if (dir != null) {
        final normalizedDir = dir.absolute.path;
        final normalizedFile = file.absolute.path;
        if (!normalizedFile.startsWith(normalizedDir)) {
          return;
        }
      }
      await file.delete();
    } catch (_) {
      // Ignore missing or locked files on cleanup.
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      final dir = await _resolveScansDirectory();
      if (dir != null && await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {
      // Ignore cleanup errors.
    }
  }
}
