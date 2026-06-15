import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

class HomeTrustStrip extends StatelessWidget {
  const HomeTrustStrip({super.key});

  static const _items = [
    _TrustItem(
      icon: Icons.verified_outlined,
      title: 'Verified Listings',
      subtitle:
          'All properties are thoroughly checked to ensure authenticity and save time.',
      color: AppColors.mintGreen,
      bg: AppColors.lightMint,
    ),
    _TrustItem(
      icon: Icons.public_rounded,
      title: 'Wide Reach',
      subtitle:
          'Access thousands of listings across top cities, towns, and emerging locations.',
      color: AppColors.cyanBlue,
      bg: AppColors.softSkyBlue,
    ),
    _TrustItem(
      icon: Icons.chat_bubble_outline_rounded,
      title: 'Direct Communication',
      subtitle:
          'Connect instantly with sellers, agents, or property managers — no middlemen.',
      color: AppColors.mainPurple,
      bg: AppColors.veryLightPurpleBg,
    ),
    _TrustItem(
      icon: Icons.access_time_rounded,
      title: 'Time-Saving',
      subtitle:
          'No need to hop between apps — find everything you need to discover and decide here.',
      color: AppColors.deepRoyalPurple,
      bg: AppColors.veryLightPurpleBg,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 185,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => _TrustCard(item: _items[i]),
      ),
    );
  }
}

class _TrustItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color bg;

  const _TrustItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.bg,
  });
}

class _TrustCard extends StatelessWidget {
  final _TrustItem item;

  const _TrustCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGray),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: item.bg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkText,
            ),
          ),
          const SizedBox(height: 5),
          Flexible(
            child: Text(
              item.subtitle,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.secondaryGrayText,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
