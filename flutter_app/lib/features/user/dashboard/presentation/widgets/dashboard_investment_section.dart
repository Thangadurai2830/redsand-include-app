import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../user/home/domain/entities/investment_opportunity_entity.dart';


class DashboardInvestmentSection extends StatelessWidget {
  final List<InvestmentOpportunityEntity> opportunities;
  final bool isLoading;
  final VoidCallback onViewAll;

  const DashboardInvestmentSection({
    super.key,
    this.opportunities = const [],
    required this.onViewAll,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Are you looking to invest?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDarkText,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Curated Opportunities for Smart Investors.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.secondaryGrayText),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onViewAll,
                child: const Text(
                  'See all',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.mainPurple,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 148,
          child: isLoading
              ? _LoadingRow()
              : opportunities.isEmpty
                  ? const SizedBox.shrink()
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: opportunities.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) =>
                          _InvestCard(opp: opportunities[i], index: i),
                    ),
        ),
      ],
    );
  }
}

class _InvestCard extends StatelessWidget {
  final InvestmentOpportunityEntity opp;
  final int index;

  const _InvestCard({required this.opp, required this.index});

  static const _palette = [
    (color: AppColors.mintGreen, icon: Icons.store_outlined),
    (color: AppColors.cyanBlue, icon: Icons.computer_outlined),
    (color: AppColors.deepRoyalPurple, icon: Icons.eco_outlined),
    (color: AppColors.mainPurple, icon: Icons.fitness_center_outlined),
  ];

  static const _tagColors = {
    'TRENDING': Color(0xFFEA580C),
    'NEW': AppColors.deepRoyalPurple,
    'VERIFIED': AppColors.mintGreen,
  };

  @override
  Widget build(BuildContext context) {
    final style = _palette[index % _palette.length];
    final tagColor = _tagColors[opp.tag.toUpperCase()] ?? AppColors.mainPurple;

    return Container(
      width: 190,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: style.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(style.icon, color: style.color, size: 18),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: tagColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  opp.tag.toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            opp.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkText,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            opp.location,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 10, color: AppColors.secondaryGrayText),
          ),
          const Spacer(),
          Row(
            children: [
              const Icon(Icons.trending_up_rounded,
                  size: 14, color: AppColors.mintGreen),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  opp.growthLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.mintGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, __) => Container(
        width: 190,
        decoration: BoxDecoration(
          color: AppColors.borderGray,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}
