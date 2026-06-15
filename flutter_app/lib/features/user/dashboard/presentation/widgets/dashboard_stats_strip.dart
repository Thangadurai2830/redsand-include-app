import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

class DashboardStatsStrip extends StatelessWidget {
  final int visitCount;
  final int completeness;
  final bool isGuest;
  final VoidCallback? onProfileTap;
  final VoidCallback? onVisitsTap;
  final VoidCallback? onSupportTap;

  const DashboardStatsStrip({
    super.key,
    required this.visitCount,
    required this.completeness,
    this.isGuest = false,
    this.onProfileTap,
    this.onVisitsTap,
    this.onSupportTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Row(
        children: [
          _StatTile(
            icon: Icons.account_circle_outlined,
            label: 'Profile',
            value: isGuest ? '—' : '$completeness%',
            accent: AppColors.mainPurple,
            bg: AppColors.veryLightPurpleBg,
            onTap: onProfileTap,
          ),
          _Divider(),
          _StatTile(
            icon: Icons.history_rounded,
            label: 'Visits',
            value: isGuest ? '—' : '$visitCount',
            accent: AppColors.cyanBlue,
            bg: AppColors.softSkyBlue,
            onTap: onVisitsTap,
          ),
          _Divider(),
          _StatTile(
            icon: Icons.support_agent_rounded,
            label: 'Support',
            value: '24/7',
            accent: AppColors.mintGreen,
            bg: AppColors.lightMint,
            onTap: onSupportTap,
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 40,
      color: AppColors.borderGray,
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final Color bg;
  final VoidCallback? onTap;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.bg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(height: 7),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDarkText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.secondaryGrayText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
