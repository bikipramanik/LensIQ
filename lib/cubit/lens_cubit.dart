import 'package:flutter_bloc/flutter_bloc.dart';

import 'lens_state.dart';

/// UI Cubit managing active mode selection, bottom tab, and insight actions.
class LensCubit extends Cubit<LensState> {
  LensCubit() : super(const LensState());

  void selectMode(AnalysisMode mode) {
    emit(state.copyWith(selectedMode: mode, clearInsightAction: true));
  }

  void selectTab(int index) {
    emit(state.copyWith(selectedTabIndex: index));
  }

  void triggerInsightAction(String action) {
    emit(state.copyWith(activeInsightAction: action));
  }
}
