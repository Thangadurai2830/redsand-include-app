part of 'company_profile_bloc.dart';

abstract class CompanyProfileEvent extends Equatable {
  const CompanyProfileEvent();
  @override
  List<Object?> get props => [];
}

class CompanyProfileLoadRequested extends CompanyProfileEvent {
  const CompanyProfileLoadRequested();
}

class CompanyProfileCreateRequested extends CompanyProfileEvent {
  final String name;
  final String reraId;
  final String? logo;

  const CompanyProfileCreateRequested({
    required this.name,
    required this.reraId,
    this.logo,
  });

  @override
  List<Object?> get props => [name, reraId, logo];
}

class CompanyProfileUpdateRequested extends CompanyProfileEvent {
  final String? name;
  final String? reraId;
  final String? logo;

  const CompanyProfileUpdateRequested({this.name, this.reraId, this.logo});

  @override
  List<Object?> get props => [name, reraId, logo];
}
