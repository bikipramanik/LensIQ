import 'package:flutter/foundation.dart';

/// Immutable state for [AppCubit].
@immutable
class AppState {
  const AppState({
    this.isDarkMode = true,
  });

  final bool isDarkMode;

  AppState copyWith({
    bool? isDarkMode,
  }) {
    return AppState(
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppState &&
          runtimeType == other.runtimeType &&
          isDarkMode == other.isDarkMode;

  @override
  int get hashCode => isDarkMode.hashCode;
}
