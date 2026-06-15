import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../bloc/admin_bloc.dart';

class AdminOverviewPage extends StatefulWidget {
  const AdminOverviewPage({super.key});

  @override
  State<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends State<AdminOverviewPage> {
  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>()
      ..add(const LoadDashboardStats())
      ..add(const LoadPlatformStats());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primaryDarkText,
        elevation: 0,
      ),
      body: BlocBuilder<AdminBloc, AdminState>(
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () async {
              context.read<AdminBloc>()
                ..add(const LoadDashboardStats())
                ..add(const LoadPlatformStats());
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle('Overview'),
                  const SizedBox(height: 12),
                  if (state.dashboardStatus == AdminStatus.loading)
                    const Center(child: CircularProgressIndicator())
                  else if (state.dashboardStats != null) ...[
                    _StatsGrid(stats: [
                      _StatCard('Total Users', state.dashboardStats!.totalUsers, Icons.people, AppColors.mainPurple),
                      _StatCard('Active Users', state.dashboardStats!.activeUsers, Icons.person_outline, AppColors.mintGreen),
                      _StatCard('Total Listings', state.dashboardStats!.totalListings, Icons.home_work, AppColors.cyanBlue),
                      _StatCard('Pending Listings', state.dashboardStats!.pendingListings, Icons.pending_actions, Colors.orange),
                      _StatCard('Active Listings', state.dashboardStats!.activeListings, Icons.check_circle_outline, Colors.green),
                      _StatCard('Pending Moderation', state.dashboardStats!.pendingModeration, Icons.gavel, Colors.red),
                    ]),
                  ] else if (state.dashboardStatus == AdminStatus.failure)
                    _ErrorCard(state.errorMessage ?? 'Failed to load stats'),

                  const SizedBox(height: 24),
                  const _SectionTitle('Platform Breakdown'),
                  const SizedBox(height: 12),
                  if (state.platformStatsStatus == AdminStatus.loading)
                    const Center(child: CircularProgressIndicator())
                  else if (state.platformStats != null) ...[
                    _BreakdownCard(
                      title: 'Users by Role',
                      items: state.platformStats!.usersByRole,
                      color: AppColors.mainPurple,
                    ),
                    const SizedBox(height: 12),
                    _BreakdownCard(
                      title: 'Listings by Status',
                      items: state.platformStats!.listingsByStatus,
                      color: AppColors.cyanBlue,
                    ),
                    const SizedBox(height: 12),
                    _BreakdownCard(
                      title: 'Listings by Purpose',
                      items: state.platformStats!.listingsByPurpose,
                      color: AppColors.mintGreen,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryDarkText),
      );
}

class _StatCard {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  const _StatCard(this.label, this.value, this.icon, this.color);
}

class _StatsGrid extends StatelessWidget {
  final List<_StatCard> stats;
  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        childAspectRatio: 1.4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: stats.length,
      itemBuilder: (_, i) {
        final s = stats[i];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(s.icon, color: s.color, size: 28),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${s.value}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: s.color)),
                  Text(s.label, style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final String title;
  final List items;
  final Color color;
  const _BreakdownCard({required this.title, required this.items, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkText)),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(item.label.toString(), style: const TextStyle(color: AppColors.secondaryGrayText))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                      child: Text('${item.count}', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard(this.message);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
        child: Text(message, style: const TextStyle(color: Colors.red)),
      );
}
