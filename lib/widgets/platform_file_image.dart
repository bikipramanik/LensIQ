import 'package:material_ui/material_ui.dart';

import 'platform_file_image_web.dart'
    if (dart.library.io) 'platform_file_image_io.dart' as platform;

/// Renders a local file image when supported by the platform, or [fallback].
Widget buildPlatformFileImage({
  required String path,
  double? width,
  double? height,
  int? cacheWidth,
  int? cacheHeight,
  BoxFit fit = BoxFit.cover,
  required Widget fallback,
}) {
  return platform.buildFileImage(
    path: path,
    width: width,
    height: height,
    cacheWidth: cacheWidth,
    cacheHeight: cacheHeight,
    fit: fit,
    fallback: fallback,
  );
}
