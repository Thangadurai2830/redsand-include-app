import 'package:equatable/equatable.dart';

class CompanyClientInquiryEntity extends Equatable {
  final String id;
  final String clientName;
  final String listingTitle;
  final String budget;
  final String phone;
  final String email;
  final String note;
  final DateTime? requestedAt;

  const CompanyClientInquiryEntity({
    required this.id,
    required this.clientName,
    required this.listingTitle,
    required this.budget,
    required this.phone,
    required this.email,
    required this.note,
    required this.requestedAt,
  });

  @override
  List<Object?> get props => [
        id,
        clientName,
        listingTitle,
        budget,
        phone,
        email,
        note,
        requestedAt,
      ];
}
