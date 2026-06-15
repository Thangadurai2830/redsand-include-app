import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../owner/add_listing/domain/entities/created_listing_entity.dart';

class SellerAddListingSuccessPage extends StatelessWidget {
  final CreatedListingEntity listing;

  const SellerAddListingSuccessPage({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final isApproved = listing.moderationStatus == ModerationStatus.approved;
    final isFlagged = listing.moderationStatus == ModerationStatus.flagged;

    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              _StatusIcon(status: listing.moderationStatus),
              const SizedBox(height: 28),
              Text(
                isApproved
                    ? 'Your listing is live!'
                    : isFlagged
                        ? 'Sent for Review'
                        : 'Listing Submitted',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryDarkText,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isApproved
                    ? 'Buyers can now discover "${listing.title}" on Redsand. Great job!'
                    : isFlagged
                        ? '"${listing.title}" has been flagged for manual review. Our team will get back to you shortly.'
                        : '"${listing.title}" is under review. We\'ll notify you once it\'s approved.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.secondaryGrayText,
                  fontSize: 15,
                  height: 1.55,
                ),
              ),
              if (listing.moderationNote != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline,
                          color: Colors.orange, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          listing.moderationNote!,
                          style: const TextStyle(
                              color: AppColors.primaryDarkText,
                              fontSize: 13,
                              height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    // Pop back to seller home (pop all the way to it)
                    Navigator.of(context).popUntil((route) => route.isFirst ||
                        route.settings.name == '/seller/dashboard');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Back to Dashboard',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () {
                    // Pop back to seller home, then immediately re-open add listing
                    Navigator.of(context).pop();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.mainPurple,
                    side: const BorderSide(color: AppColors.mainPurple),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(
                    'Add Another Listing',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final ModerationStatus status;

  const _StatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color bg;
    Color fg;

    switch (status) {
      case ModerationStatus.approved:
        icon = Icons.check_circle_rounded;
        bg = AppColors.lightMint;
        fg = AppColors.mintGreen;
        break;
      case ModerationStatus.flagged:
        icon = Icons.flag_rounded;
        bg = Colors.orange.shade50;
        fg = Colors.orange;
        break;
      case ModerationStatus.pending:
        icon = Icons.hourglass_top_rounded;
        bg = AppColors.veryLightPurpleBg;
        fg = AppColors.mainPurple;
        break;
    }

    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, size: 60, color: fg),
    );
  }
}
