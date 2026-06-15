import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/boost_listing_entity.dart';
import '../bloc/boost_listing_bloc.dart';

class BoostListingPage extends StatelessWidget {
  final String listingId;
  final String listingTitle;

  const BoostListingPage({
    super.key,
    required this.listingId,
    required this.listingTitle,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<BoostListingBloc>(param1: listingId),
      child: _BoostListingView(listingTitle: listingTitle),
    );
  }
}

class _BoostListingView extends StatelessWidget {
  final String listingTitle;
  const _BoostListingView({required this.listingTitle});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BoostListingBloc, BoostListingState>(
      listenWhen: (prev, curr) =>
          prev.message != curr.message && curr.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message!),
            backgroundColor: state.status == BoostListingStatus.failure
                ? Colors.red.shade700
                : AppColors.deepRoyalPurple,
          ),
        );
        context
            .read<BoostListingBloc>()
            .add(const BoostListingMessageCleared());
        if (state.isSuccess) Navigator.of(context).pop(true);
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          appBar: AppBar(
            backgroundColor: AppColors.deepRoyalPurple,
            foregroundColor: Colors.white,
            title: const Text(
              'Boost Listing',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              _ListingHeader(title: listingTitle),
              const SizedBox(height: 24),
              const _SectionLabel('Choose a Boost Plan'),
              const SizedBox(height: 12),
              ...BoostPlan.values.map(
                (plan) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _PlanCard(
                    plan: plan,
                    isSelected: state.selectedPlan == plan,
                    onTap: state.isLoading
                        ? null
                        : () => context
                            .read<BoostListingBloc>()
                            .add(BoostListingPlanSelected(plan)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _BoostButton(state: state),
            ],
          ),
        );
      },
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _ListingHeader extends StatelessWidget {
  final String title;
  const _ListingHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.ctaGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.campaign_outlined,
                color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Boost this listing',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Plan Card ────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final BoostPlan plan;
  final bool isSelected;
  final VoidCallback? onTap;

  const _PlanCard({
    required this.plan,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.mainPurple : AppColors.borderGray,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.mainPurple.withOpacity(0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.mainPurple.withOpacity(0.12)
                    : AppColors.lightGrayBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                _planIcon(plan),
                color: isSelected
                    ? AppColors.mainPurple
                    : AppColors.secondaryGrayText,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? AppColors.mainPurple
                          : AppColors.primaryDarkText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    plan.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.secondaryGrayText,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.mainPurple : Colors.transparent,
                border: Border.all(
                  color:
                      isSelected ? AppColors.mainPurple : AppColors.borderGray,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  IconData _planIcon(BoostPlan plan) {
    switch (plan) {
      case BoostPlan.featuredSlot:
        return Icons.star_outline_rounded;
      case BoostPlan.homepagePlacement:
        return Icons.home_outlined;
      case BoostPlan.boostedBadge:
        return Icons.local_offer_outlined;
    }
  }
}

// ─── Boost Button ─────────────────────────────────────────────────────────────

class _BoostButton extends StatelessWidget {
  final BoostListingState state;
  const _BoostButton({required this.state});

  @override
  Widget build(BuildContext context) {
    final canSubmit = state.selectedPlan != null && !state.isLoading;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: canSubmit
            ? () => context
                .read<BoostListingBloc>()
                .add(const BoostListingSubmitted())
            : null,
        icon: state.isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.rocket_launch_outlined, size: 20),
        label: Text(
          state.isLoading ? 'Activating…' : 'Activate Boost',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.mainPurple,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.borderGray,
          disabledForegroundColor: AppColors.secondaryGrayText,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}

// ─── Section Label ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppColors.primaryDarkText,
      ),
    );
  }
}
