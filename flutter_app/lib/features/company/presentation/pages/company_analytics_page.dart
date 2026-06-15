import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../bloc/analytics/company_analytics_bloc.dart';

class CompanyAnalyticsPage extends StatelessWidget {
  const CompanyAnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CompanyAnalyticsBloc, CompanyAnalyticsState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Center(
              child:
                  CircularProgressIndicator(color: AppColors.mainPurple));
        }
        if (!state.hasData) {
          return const _EmptyAnalytics();
        }
        final a = state.analytics!;
        return RefreshIndicator(
          onRefresh: () async => context
              .read<CompanyAnalyticsBloc>()
              .add(const CompanyAnalyticsLoadRequested()),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const _SectionHeader(title: 'Projects'),
              const SizedBox(height: 12),
              _MetricGrid(items: [
                _MetricItem(
                    label: 'Total',
                    value: '${a.totalProjects}',
                    color: AppColors.deepRoyalPurple),
                _MetricItem(
                    label: 'Upcoming',
                    value: '${a.upcomingProjects}',
                    color: AppColors.cyanBlue),
                _MetricItem(
                    label: 'Ongoing',
                    value: '${a.ongoingProjects}',
                    color: AppColors.mintGreen),
                _MetricItem(
                    label: 'Completed',
                    value: '${a.completedProjects}',
                    color: AppColors.secondaryGrayText),
              ]),
              const SizedBox(height: 20),
              const _SectionHeader(title: 'Agents'),
              const SizedBox(height: 12),
              _MetricGrid(items: [
                _MetricItem(
                    label: 'Total',
                    value: '${a.totalAgents}',
                    color: AppColors.mainPurple),
                _MetricItem(
                    label: 'Active',
                    value: '${a.activeAgents}',
                    color: AppColors.mintGreen),
                _MetricItem(
                    label: 'Inactive',
                    value: '${a.inactiveAgents}',
                    color: AppColors.secondaryGrayText),
              ]),
              const SizedBox(height: 20),
              const _SectionHeader(title: 'Units'),
              const SizedBox(height: 12),
              _MetricGrid(items: [
                _MetricItem(
                    label: 'Total',
                    value: '${a.totalUnits}',
                    color: AppColors.deepRoyalPurple),
                _MetricItem(
                    label: 'Available',
                    value: '${a.availableUnits}',
                    color: AppColors.cyanBlue),
                _MetricItem(
                    label: 'Sold',
                    value: '${a.soldUnits}',
                    color: Colors.deepOrange),
              ]),
              const SizedBox(height: 20),
              _SaleRateCard(rate: a.unitSoldRate),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(title,
        style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDarkText));
  }
}

class _MetricGrid extends StatelessWidget {
  final List<_MetricItem> items;
  const _MetricGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 90,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (_, i) => _MetricCard(item: items[i]),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final _MetricItem item;
  const _MetricCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(item.label,
              style: const TextStyle(
                  color: AppColors.secondaryGrayText, fontSize: 12)),
          Text(item.value,
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: item.color)),
        ],
      ),
    );
  }
}

class _SaleRateCard extends StatelessWidget {
  final double rate;
  const _SaleRateCard({required this.rate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.trending_up_rounded,
              color: Colors.white, size: 36),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Unit Sale Rate',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 4),
              Text('${rate.toStringAsFixed(1)}%',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyAnalytics extends StatelessWidget {
  const _EmptyAnalytics();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.insights_rounded,
              size: 56, color: AppColors.mainPurple),
          SizedBox(height: 16),
          Text('No analytics yet',
              style:
                  TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          SizedBox(height: 8),
          Text('Analytics will appear once you have projects and units.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryGrayText)),
        ],
      ),
    );
  }
}

class _MetricItem {
  final String label;
  final String value;
  final Color color;
  const _MetricItem(
      {required this.label, required this.value, required this.color});
}
