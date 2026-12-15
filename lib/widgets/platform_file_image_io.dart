import 'dart:io';

import 'package:material_ui/material_ui.dart';

Widget buildFileImage({
  required String path,
  double? width,
  double? height,
  int? cacheWidth,
  int? cacheHeight,
  BoxFit fit = BoxFit.cover,
  required Widget fallback,
}) {
  if (path.isEmpty) return fallback;
  return Image.file(
    File(path),
    width: width,
    height: height,
    cacheWidth: cacheWidth,
    cacheHeight: cacheHeight,
    fit: fit,
    errorBuilder: (_, _, _) => fallback,
  );
}
