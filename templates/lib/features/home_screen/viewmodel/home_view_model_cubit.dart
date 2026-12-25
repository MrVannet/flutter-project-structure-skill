import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/app_language.dart';
import 'home_view_model_state.dart';

class HomeViewModelCubit extends Cubit<HomeViewModelState> {
  HomeViewModelCubit({Future<void> Function(String)? setLanguage})
      : _setLanguage = setLanguage ?? AppLanguage.setLanguage,
        super(HomeViewModelState.idle);

  final Future<void> Function(String) _setLanguage;

  Future<void> changeLanguage(String code) async {
    if (isClosed || state == HomeViewModelState.changingLanguage) return;
    if (code != 'en' && code != 'km') return;
    emit(HomeViewModelState.changingLanguage);
    try {
      await _setLanguage(code);
      if (!isClosed) emit(HomeViewModelState.idle);
    } catch (_) {
      if (!isClosed) emit(HomeViewModelState.failure);
    }
  }
}
