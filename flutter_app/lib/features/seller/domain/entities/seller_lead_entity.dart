import 'package:equatable/equatable.dart';

class SellerLeadEntity extends Equatable {
  final String id;
  final String buyerName;
  final String buyerEmail;
  final String buyerPhone;
  final String listingId;
  final String listingTitle;
  final double offerAmount;
  final double? counterOfferAmount;
  final String status;
  final String message;
  final DateTime? createdAt;

  const SellerLeadEntity({
    required this.id,
    required this.buyerName,
    required this.buyerEmail,
    required this.buyerPhone,
    required this.listingId,
    required this.listingTitle,
    required this.offerAmount,
    required this.counterOfferAmount,
    required this.status,
    required this.message,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        buyerName,
        buyerEmail,
        buyerPhone,
        listingId,
        listingTitle,
        offerAmount,
        counterOfferAmount,
        status,
        message,
        createdAt,
      ];
}
