import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/usecases/usecase.dart';
import '../../domain/entities/seller_profile_entity.dart';
import '../../domain/usecases/get_seller_profile.dart';

part 'seller_profile_event.dart';
part 'seller_profile_state.dart';

class SellerProfileBloc extends Bloc<SellerProfileEvent, SellerProfileState> {
  final GetSellerProfile getSellerProfile;

  SellerProfileBloc({required this.getSellerProfile})
      : super(const SellerProfileState.initial()) {
    on<SellerProfileStarted>(_onStarted);
    on<SellerProfileRefreshed>(_onRefreshed);
  }

  Future<void> _onStarted(
    SellerProfileStarted event,
    Emitter<SellerProfileState> emit,
  ) async {
    emit(state.copyWith(status: SellerProfileStatus.loading));
    final result = await getSellerProfile(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
        status: SellerProfileStatus.failure,
        message: 'Could not load seller profile.',
      )),
      (profile) => emit(state.copyWith(
        status: SellerProfileStatus.loaded,
        profile: profile,
        message: null,
      )),
    );
  }

  Future<void> _onRefreshed(
    SellerProfileRefreshed event,
    Emitter<SellerProfileState> emit,
  ) async {
    final result = await getSellerProfile(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
        status: SellerProfileStatus.failure,
        message: 'Could not refresh seller profile.',
      )),
      (profile) => emit(state.copyWith(
        status: SellerProfileStatus.loaded,
        profile: profile,
        message: null,
      )),
    );
  }
}
