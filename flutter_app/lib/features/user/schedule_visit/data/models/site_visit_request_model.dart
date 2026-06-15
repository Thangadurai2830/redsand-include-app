import '../../domain/entities/site_visit_request.dart';

class SiteVisitRequestModel {
  final String listingId;
  final DateTime visitDate;
  final String visitTime;
  final String message;

  const SiteVisitRequestModel({
    required this.listingId,
    required this.visitDate,
    required this.visitTime,
    required this.message,
  });

  factory SiteVisitRequestModel.fromEntity(SiteVisitRequest request) {
    return SiteVisitRequestModel(
      listingId: request.listingId,
      visitDate: request.visitDate,
      visitTime: request.visitTime,
      message: request.message,
    );
  }

  Map<String, dynamic> toJson() => {
        'listingId': listingId,
        'scheduledAt': _toIso8601(visitDate, visitTime),
      };

  String _toIso8601(DateTime date, String time) {
    final parts = time.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final dt = DateTime.utc(date.year, date.month, date.day, hour, minute);
    return dt.toIso8601String();
  }
}
