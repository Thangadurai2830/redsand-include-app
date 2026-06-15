import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/theme/app_colors.dart';
import '../../../shared/widgets/owner_nav_bar.dart';
import '../bloc/add_listing_bloc.dart';
import 'steps/step1_basic_page.dart';
import 'steps/step2_price_page.dart';
import 'steps/step3_amenities_page.dart';
import 'steps/step4_media_page.dart';
import 'steps/step5_map_page.dart';
import 'steps/step6_publish_page.dart';
import 'add_listing_success_page.dart';

class AddListingPage extends StatelessWidget {
  const AddListingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<AddListingBloc>(),
      child: const _AddListingView(),
    );
  }
}

class _AddListingView extends StatelessWidget {
  const _AddListingView();

  static const _steps = [
    _StepMeta(label: 'Basic', icon: Icons.home_rounded),
    _StepMeta(label: 'Price', icon: Icons.currency_rupee_rounded),
    _StepMeta(label: 'Amenities', icon: Icons.check_circle_rounded),
    _StepMeta(label: 'Photos', icon: Icons.photo_library_rounded),
    _StepMeta(label: 'Location', icon: Icons.location_on_rounded),
    _StepMeta(label: 'Publish', icon: Icons.rocket_launch_rounded),
  ];

  static const _stepTitles = [
    'Basic Info',
    'Pricing',
    'Amenities',
    'Photos & Videos',
    'Location',
    'Review & Publish',
  ];

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AddListingBloc, AddListingState>(
      listenWhen: (prev, curr) =>
          (prev.message != curr.message && curr.message != null) ||
          (prev.status != curr.status &&
              curr.status == AddListingStatus.success),
      listener: (context, state) {
        if (state.status == AddListingStatus.success) {
          final listing = state.createdListing!;
          context.read<AddListingBloc>().add(const AddListingReset());
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => AddListingSuccessPage(listing: listing)),
          );
          return;
        }
        if (state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message!),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          );
          context.read<AddListingBloc>().add(const AddListingMessageCleared());
        }
      },
      builder: (context, state) {
        final step = state.currentStep;
        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          bottomNavigationBar: const OwnerNavBar(activeTab: OwnerTab.add),
          body: Column(
            children: [
              // ── Custom header ──────────────────────────────────────────
              _WizardHeader(
                currentStep: step,
                steps: _steps,
                title: _stepTitles[step],
                onBack: step == 0
                    ? () => Navigator.of(context).pop()
                    : () => context
                        .read<AddListingBloc>()
                        .add(const AddListingStepBacked()),
              ),
              // ── Step content ───────────────────────────────────────────
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                          parent: animation, curve: Curves.easeOut)),
                      child: child,
                    ),
                  ),
                  child: _buildStep(step),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStep(int step) {
    switch (step) {
      case 0:
        return const Step1BasicPage(key: ValueKey(0));
      case 1:
        return const Step2PricePage(key: ValueKey(1));
      case 2:
        return const Step3AmenitiesPage(key: ValueKey(2));
      case 3:
        return const Step4MediaPage(key: ValueKey(3));
      case 4:
        return const Step5MapPage(key: ValueKey(4));
      case 5:
        return const Step6PublishPage(key: ValueKey(5));
      default:
        return const Step1BasicPage(key: ValueKey(0));
    }
  }
}

// ── Step metadata ─────────────────────────────────────────────────────────────

class _StepMeta {
  final String label;
  final IconData icon;
  const _StepMeta({required this.label, required this.icon});
}

// ── Wizard Header ─────────────────────────────────────────────────────────────

class _WizardHeader extends StatelessWidget {
  final int currentStep;
  final List<_StepMeta> steps;
  final String title;
  final VoidCallback onBack;

  const _WizardHeader({
    required this.currentStep,
    required this.steps,
    required this.title,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final total = steps.length;
    final progress = (currentStep + 1) / total;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.deepRoyalPurple, AppColors.mainPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Status bar padding + nav row
          SizedBox(height: topPad + 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    currentStep == 0 ? Icons.close_rounded : Icons.arrow_back_rounded,
                    color: Colors.white,
                  ),
                  onPressed: onBack,
                ),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                // Step counter badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${currentStep + 1} / $total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Step icon row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: List.generate(total * 2 - 1, (i) {
                if (i.isOdd) {
                  final idx = i ~/ 2;
                  return Expanded(
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: idx < currentStep
                            ? Colors.white.withOpacity(0.8)
                            : Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  );
                }
                final idx = i ~/ 2;
                final isDone = idx < currentStep;
                final isCurrent = idx == currentStep;
                return _StepIcon(
                  meta: steps[idx],
                  isDone: isDone,
                  isCurrent: isCurrent,
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          // Linear progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.white.withOpacity(0.18),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Colors.white),
                minHeight: 3,
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

class _StepIcon extends StatelessWidget {
  final _StepMeta meta;
  final bool isDone;
  final bool isCurrent;

  const _StepIcon(
      {required this.meta, required this.isDone, required this.isCurrent});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    if (isDone) {
      bg = Colors.white.withOpacity(0.9);
      fg = AppColors.deepRoyalPurple;
    } else if (isCurrent) {
      bg = Colors.white;
      fg = AppColors.deepRoyalPurple;
    } else {
      bg = Colors.white.withOpacity(0.15);
      fg = Colors.white.withOpacity(0.55);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: isCurrent
            ? Border.all(color: Colors.white, width: 2)
            : null,
      ),
      child: Center(
        child: isDone
            ? Icon(Icons.check_rounded, size: 16, color: fg)
            : Icon(meta.icon, size: 16, color: fg),
      ),
    );
  }
}

