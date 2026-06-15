import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'admin_audit_logs_page.dart';
import 'admin_cron_page.dart';
import 'admin_overview_page.dart';
import 'admin_disputes_page.dart';
import 'admin_feature_flags_page.dart';
import 'admin_listings_page.dart';
import 'admin_metrics_page.dart';
import 'admin_moderation_page.dart';
import 'admin_reports_page.dart';
import 'admin_users_page.dart';

class AdminShellPage extends StatefulWidget {
  const AdminShellPage({super.key});

  @override
  State<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends State<AdminShellPage> {
  int _selectedIndex = 0;

  static const _navItems = [
    (icon: Icons.dashboard_outlined, label: 'Dashboard'),
    (icon: Icons.people_outline, label: 'Users'),
    (icon: Icons.home_work_outlined, label: 'Listings'),
    (icon: Icons.gavel_outlined, label: 'Moderation'),
    (icon: Icons.flag_outlined, label: 'Reports'),
    (icon: Icons.balance_outlined, label: 'Disputes'),
    (icon: Icons.toggle_on_outlined, label: 'Flags'),
    (icon: Icons.history_outlined, label: 'Audit'),
    (icon: Icons.bar_chart_rounded, label: 'Metrics'),
    (icon: Icons.schedule_rounded, label: 'Cron'),
  ];

  Widget _page(int index) => switch (index) {
        0 => const AdminOverviewPage(),
        1 => const AdminUsersPage(),
        2 => const AdminListingsPage(),
        3 => const AdminModerationPage(),
        4 => const AdminReportsPage(),
        5 => const AdminDisputesPage(),
        6 => const AdminFeatureFlagsPage(),
        7 => const AdminAuditLogsPage(),
        8 => const AdminMetricsPage(),
        9 => const AdminCronPage(),
        _ => const AdminOverviewPage(),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            backgroundColor: AppColors.deepRoyalPurple,
            selectedIconTheme: const IconThemeData(color: AppColors.white),
            unselectedIconTheme: const IconThemeData(color: AppColors.lightLavender),
            selectedLabelTextStyle: const TextStyle(color: AppColors.white, fontSize: 11),
            unselectedLabelTextStyle: const TextStyle(color: AppColors.lightLavender, fontSize: 11),
            indicatorColor: AppColors.mainPurple,
            leading: const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Icon(Icons.admin_panel_settings, color: AppColors.white, size: 28),
            ),
            destinations: _navItems
                .map((e) => NavigationRailDestination(
                      icon: Icon(e.icon),
                      label: Text(e.label),
                    ))
                .toList(),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _page(_selectedIndex)),
        ],
      ),
    );
  }
}
