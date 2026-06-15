import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../owner/add_listing/data/datasources/add_listing_remote_data_source.dart';
import '../../../owner/add_listing/data/repositories/add_listing_repository_impl.dart';
import '../../../owner/add_listing/domain/usecases/create_listing.dart';
import '../../../owner/add_listing/domain/usecases/generate_ai_content.dart';
import '../../../owner/add_listing/domain/usecases/upload_listing_media.dart';
import '../../../owner/add_listing/presentation/bloc/add_listing_bloc.dart';
import '../../../owner/add_listing/presentation/pages/steps/step1_basic_page.dart';
import '../../../owner/add_listing/presentation/pages/steps/step2_price_page.dart';
import '../../../owner/add_listing/presentation/pages/steps/step3_amenities_page.dart';
import '../../../owner/add_listing/presentation/pages/steps/step4_media_page.dart';
import '../../../owner/add_listing/presentation/pages/steps/step5_map_page.dart';
import '../data/seller_add_listing_data_source.dart';
import 'seller_add_listing_step6_publish_page.dart';
import 'seller_add_listing_success_page.dart';
import '../../../../core/di/injection_container.dart' as di;

class SellerAddListingPage extends StatelessWidget {
  const SellerAddListingPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Wires a fresh AddListingBloc to the seller-specific data source,
    // so all wizard steps submit to /api/seller/listings instead of /api/owner/listings.
    final dataSource = SellerAddListingDataSource(dio: di.sl());
    final repository = AddListingRepositoryImpl(remoteDataSource: dataSource);

    return BlocProvider(
      create: (_) => AddListingBloc(
        createListing: CreateListing(repository),
        uploadListingMedia: UploadListingMedia(repository),
        generateAiContent: GenerateAiContent(repository),
      ),
      child: const _SellerWizardView(),
    );
  }
}

class _SellerWizardView extends StatelessWidget {
  const _SellerWizardView();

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
            MaterialPageRoute(
              builder: (_) =>
                  SellerAddListingSuccessPage(listing: listing),
            ),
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
          context
              .read<AddListingBloc>()
              .add(const AddListingMessageCleared());
        }
      },
      builder: (context, state) {
        final step = state.currentStep;
        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          bottomNavigationBar: _SellerWizardNavBar(
            onNavTap: (i) {
              if (i != 2) Navigator.of(context).pop();
            },
          ),
          body: Column(
            children: [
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
        return const SellerAddListingStep6PublishPage(key: ValueKey(5));
      default:
        return const Step1BasicPage(key: ValueKey(0));
    }
  }
}

// ── Seller nav bar (shown inside wizard so user keeps context) ─────────────────

class _SellerWizardNavBar extends StatelessWidget {
  final ValueChanged<int> onNavTap;
  const _SellerWizardNavBar({required this.onNavTap});

  static const _labels = ['Dashboard', 'Leads', 'Add', 'Profile'];
  static const _icons = [
    Icons.home_outlined,
    Icons.groups_outlined,
    Icons.add_circle_outline_rounded,
    Icons.person_outline_rounded,
  ];
  static const _activeIcons = [
    Icons.home_rounded,
    Icons.groups_rounded,
    Icons.add_circle_rounded,
    Icons.person_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(_labels.length, (i) {
              final isActive = i == 2; // "Add" tab is always active here
              final color = isActive
                  ? AppColors.mainPurple
                  : AppColors.secondaryGrayText;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onNavTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 5),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.mainPurple.withOpacity(0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          isActive ? _activeIcons[i] : _icons[i],
                          color: color,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _labels[i],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isActive
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ── Step metadata ──────────────────────────────────────────────────────────────

class _StepMeta {
  final String label;
  final IconData icon;
  const _StepMeta({required this.label, required this.icon});
}

// ── Wizard Header ──────────────────────────────────────────────────────────────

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
          SizedBox(height: topPad + 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    currentStep == 0
                        ? Icons.close_rounded
                        : Icons.arrow_back_rounded,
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
        border: isCurrent ? Border.all(color: Colors.white, width: 2) : null,
      ),
      child: Center(
        child: isDone
            ? Icon(Icons.check_rounded, size: 16, color: fg)
            : Icon(meta.icon, size: 16, color: fg),
      ),
    );
  }
}
