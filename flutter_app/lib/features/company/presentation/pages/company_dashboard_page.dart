import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/theme/app_colors.dart';
import '../bloc/agents/company_agents_bloc.dart';
import '../bloc/analytics/company_analytics_bloc.dart';
import '../bloc/campaigns/company_campaigns_bloc.dart';
import '../bloc/leads/company_leads_bloc.dart';
import '../bloc/profile/company_profile_bloc.dart';
import '../bloc/projects/company_projects_bloc.dart';
import 'company_agents_page.dart';
import 'company_analytics_page.dart';
import 'company_campaigns_page.dart';
import 'company_leads_page.dart';
import 'company_profile_page.dart';
import 'company_projects_page.dart';

class CompanyDashboardPage extends StatelessWidget {
  const CompanyDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => di.sl<CompanyProfileBloc>()
            ..add(const CompanyProfileLoadRequested()),
        ),
        BlocProvider(
          create: (_) => di.sl<CompanyProjectsBloc>()
            ..add(const CompanyProjectsLoadRequested()),
        ),
        BlocProvider(
          create: (_) => di.sl<CompanyAgentsBloc>()
            ..add(const CompanyAgentsLoadRequested()),
        ),
        BlocProvider(
          create: (_) => di.sl<CompanyLeadsBloc>()
            ..add(const CompanyLeadsLoadRequested()),
        ),
        BlocProvider(
          create: (_) => di.sl<CompanyAnalyticsBloc>()
            ..add(const CompanyAnalyticsLoadRequested()),
        ),
        BlocProvider(
          create: (_) => di.sl<CompanyCampaignsBloc>()
            ..add(const CompanyCampaignsLoadRequested()),
        ),
      ],
      child: const _CompanyDashboardShell(),
    );
  }
}

class _CompanyDashboardShell extends StatefulWidget {
  const _CompanyDashboardShell();

  @override
  State<_CompanyDashboardShell> createState() =>
      _CompanyDashboardShellState();
}

class _CompanyDashboardShellState extends State<_CompanyDashboardShell> {
  int _selectedIndex = 0;

  static const _tabs = [
    _TabMeta(
      label: 'Projects',
      icon: Icons.location_city_outlined,
      activeIcon: Icons.location_city,
    ),
    _TabMeta(
      label: 'Agents',
      icon: Icons.people_outline_rounded,
      activeIcon: Icons.people_rounded,
    ),
    _TabMeta(
      label: 'Leads',
      icon: Icons.trending_up_outlined,
      activeIcon: Icons.trending_up,
    ),
    _TabMeta(
      label: 'Campaigns',
      icon: Icons.campaign_outlined,
      activeIcon: Icons.campaign,
    ),
    _TabMeta(
      label: 'Analytics',
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights,
    ),
    _TabMeta(
      label: 'Profile',
      icon: Icons.business_outlined,
      activeIcon: Icons.business,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        backgroundColor: AppColors.deepRoyalPurple,
        foregroundColor: Colors.white,
        title: Text(
          _tabs[_selectedIndex].label,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _refresh(context),
          ),
          if (_selectedIndex == 0)
            IconButton(
              tooltip: 'New Project',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () =>
                  _showNewProjectShortcut(context),
            ),
          if (_selectedIndex == 1)
            IconButton(
              tooltip: 'Add Agent',
              icon: const Icon(Icons.person_add_outlined),
              onPressed: () =>
                  _showAddAgentShortcut(context),
            ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          CompanyProjectsPage(),
          CompanyAgentsPage(),
          CompanyLeadsPage(),
          CompanyCampaignsPage(),
          CompanyAnalyticsPage(),
          CompanyProfilePage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) =>
            setState(() => _selectedIndex = i),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.mainPurple.withOpacity(0.12),
        labelBehavior:
            NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon:
                  Icon(tab.activeIcon, color: AppColors.mainPurple),
              label: tab.label,
            ),
        ],
      ),
    );
  }

  void _refresh(BuildContext context) {
    switch (_selectedIndex) {
      case 0:
        context.read<CompanyProjectsBloc>().add(const CompanyProjectsLoadRequested());
      case 1:
        context.read<CompanyAgentsBloc>().add(const CompanyAgentsLoadRequested());
      case 2:
        context.read<CompanyLeadsBloc>().add(const CompanyLeadsLoadRequested());
      case 3:
        context.read<CompanyCampaignsBloc>().add(const CompanyCampaignsLoadRequested());
      case 4:
        context.read<CompanyAnalyticsBloc>().add(const CompanyAnalyticsLoadRequested());
      case 5:
        context.read<CompanyProfileBloc>().add(const CompanyProfileLoadRequested());
    }
  }

  void _showNewProjectShortcut(BuildContext context) {
    // Delegate to the projects page's form via BLoC event
    // The FAB on the projects page handles this directly
    context
        .read<CompanyProjectsBloc>()
        .add(const CompanyProjectsLoadRequested());
  }

  void _showAddAgentShortcut(BuildContext context) {
    context
        .read<CompanyAgentsBloc>()
        .add(const CompanyAgentsLoadRequested());
  }
}

class _TabMeta {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _TabMeta({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
