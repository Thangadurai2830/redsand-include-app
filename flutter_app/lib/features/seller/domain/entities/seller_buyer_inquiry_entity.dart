import 'package:equatable/equatable.dart';

class SellerBuyerInquiryEntity extends Equatable {
  final String id;
  final String buyerName;
  final String listingTitle;
  final String budget;
  final String phone;
  final String email;
  final String note;
  final DateTime? requestedAt;

  const SellerBuyerInquiryEntity({
    required this.id,
    required this.buyerName,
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
        buyerName,
        listingTitle,
        budget,
        phone,
        email,
        note,
        requestedAt,
      ];
}
