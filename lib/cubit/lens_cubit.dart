import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import 'lens_state.dart';

/// Signature for picking an image from camera or gallery.
typedef PickImageCallback = Future<XFile?> Function(ImageSource source);

/// UI Cubit managing active mode selection, bottom tab, captured image, and insight actions.
class LensCubit extends Cubit<LensState> {
  LensCubit({PickImageCallback? pickImage})
      : _pickImage = pickImage ?? _defaultPickImage,
        super(const LensState());

  final PickImageCallback _pickImage;

  static Future<XFile?> _defaultPickImage(ImageSource source) {
    return ImagePicker().pickImage(
      source: source,
      imageQuality: 90,
    );
  }

  void selectMode(AnalysisMode mode) {
    emit(state.copyWith(selectedMode: mode, clearInsightAction: true));
  }

  void selectTab(int index) {
    emit(state.copyWith(selectedTabIndex: index));
  }

  void triggerInsightAction(String action) {
    emit(state.copyWith(activeInsightAction: action));
  }

  /// Picks an image from [source] and stores its bytes in state.
  /// Returns an error message if picking fails, or `null` on success/cancel.
  Future<String?> pickImage(ImageSource source) async {
    try {
      final file = await _pickImage(source);
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      emit(
        state.copyWith(
          capturedImageBytes: bytes,
          capturedImageName: file.name,
          clearInsightAction: true,
        ),
      );
      return null;
    } on PlatformException catch (e) {
      return e.message ?? 'Unable to access ${source.name}.';
    } catch (_) {
      return 'Failed to load image from ${source.name}.';
    }
  }

  void clearCapturedImage() {
    emit(state.copyWith(clearCapturedImage: true));
  }
}
