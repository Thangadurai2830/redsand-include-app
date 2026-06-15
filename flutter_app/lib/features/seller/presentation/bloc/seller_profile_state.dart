part of 'seller_profile_bloc.dart';

enum SellerProfileStatus { initial, loading, loaded, failure }

const _profileUnset = Object();

class SellerProfileState extends Equatable {
  final SellerProfileStatus status;
  final SellerProfileEntity? profile;
  final String? message;

  const SellerProfileState({
    required this.status,
    required this.profile,
    required this.message,
  });

  const SellerProfileState.initial()
      : status = SellerProfileStatus.initial,
        profile = null,
        message = null;

  bool get isLoading => status == SellerProfileStatus.loading;

  SellerProfileState copyWith({
    SellerProfileStatus? status,
    Object? profile = _profileUnset,
    Object? message = _profileUnset,
  }) {
    return SellerProfileState(
      status: status ?? this.status,
      profile: profile == _profileUnset
          ? this.profile
          : profile as SellerProfileEntity?,
      message: message == _profileUnset ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [status, profile, message];
}
