import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_state.dart';

/// Root Cubit managing global application state for LensIQ.
class AppCubit extends Cubit<AppState> {
  AppCubit() : super(const AppState());

  void toggleTheme() {
    emit(state.copyWith(isDarkMode: !state.isDarkMode));
  }
}
