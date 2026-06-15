import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../shared/profile/domain/entities/site_visit_record.dart';

class DashboardRecentActivity extends StatelessWidget {
  final List<SiteVisitRecord> visits;
  final bool isLoading;
  final VoidCallback onOpenReceipts;

  const DashboardRecentActivity({
    super.key,
    required this.visits,
    required this.isLoading,
    required this.onOpenReceipts,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recent Activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDarkText,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Your latest site visits and account activity.',
                style:
                    TextStyle(fontSize: 12, color: AppColors.secondaryGrayText),
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderGray),
          ),
          child: isLoading
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppColors.mainPurple)),
                )
              : visits.isEmpty
                  ? _EmptyActivity(onOpenReceipts: onOpenReceipts)
                  : Column(
                      children: [
                        for (var i = 0; i < visits.take(3).length; i++) ...[
                          _VisitRow(visit: visits[i]),
                          if (i < visits.take(3).length - 1)
                            const Divider(
                                height: 18, color: AppColors.borderGray),
                        ],
                      ],
                    ),
        ),
      ],
    );
  }
}

class _EmptyActivity extends StatelessWidget {
  final VoidCallback onOpenReceipts;

  const _EmptyActivity({required this.onOpenReceipts});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'No recent visits yet',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDarkText,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your viewing and site history will appear here once available.',
          style: TextStyle(
              fontSize: 13, color: AppColors.secondaryGrayText, height: 1.4),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onOpenReceipts,
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text('Open Receipts'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              backgroundColor: AppColors.deepRoyalPurple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }
}

class _VisitRow extends StatelessWidget {
  final SiteVisitRecord visit;

  const _VisitRow({required this.visit});

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return AppColors.mintGreen;
      case 'pending':
        return AppColors.cyanBlue;
      case 'cancelled':
        return Colors.redAccent;
      default:
        return AppColors.secondaryGrayText;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.veryLightPurpleBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.location_on_outlined,
              color: AppColors.mainPurple, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                visit.propertyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDarkText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${visit.visitDate} at ${visit.visitTime}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.secondaryGrayText),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _statusColor(visit.status).withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            visit.status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _statusColor(visit.status),
            ),
          ),
        ),
      ],
    );
  }
}
