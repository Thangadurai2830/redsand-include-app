import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../bloc/role_selection_bloc.dart';
import '../bloc/role_selection_event.dart';
import '../bloc/role_selection_state.dart';

class RoleSelectionPage extends StatelessWidget {
  const RoleSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<RoleSelectionBloc>(),
      child: const _RoleSelectionView(),
    );
  }
}

class _RoleSelectionView extends StatelessWidget {
  const _RoleSelectionView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<RoleSelectionBloc, RoleSelectionState>(
      listener: (context, state) {
        if (state is RoleSelectionSaved) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LoginPage(selectedRole: state.role),
            ),
          );
        }
        if (state is RoleSelectionFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: Scaffold(
        body: BlocBuilder<RoleSelectionBloc, RoleSelectionState>(
          builder: (context, state) {
            final selected = state is RoleSelectionPicked
                ? state.role
                : state is RoleSelectionSaving
                    ? state.role
                    : null;
            final isSaving = state is RoleSelectionSaving;
            final hasSelection = state is RoleSelectionPicked;

            return Stack(
              children: [
                // Full-page gradient background
                Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.roleSelectionGradient,
                  ),
                ),

                // Decorative circles on the gradient
                const Positioned(
                  top: -50,
                  right: -50,
                  child: _DecorativeCircle(size: 220, opacity: 0.07),
                ),
                const Positioned(
                  top: 120,
                  right: 40,
                  child: _DecorativeCircle(size: 90, opacity: 0.05),
                ),
                const Positioned(
                  top: 200,
                  left: -70,
                  child: _DecorativeCircle(size: 200, opacity: 0.06),
                ),

                // Scrollable content
                SafeArea(
                  bottom: false,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Empty top breathing room
                      const SliverToBoxAdapter(child: SizedBox(height: 40)),

                      // Icon badge
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Row(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.25),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.people_alt_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 24)),

                      // Headline
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Select\nYour Role',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                  letterSpacing: -0.8,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                "Choose how you'd like to use the app",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.72),
                                  fontSize: 15,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              // Premium tag line
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.13),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.22),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  'You can change this later in settings',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 36)),

                      // White card sheet
                      SliverToBoxAdapter(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(36),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Section label
                              Row(
                                children: [
                                  Container(
                                    width: 3,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: AppColors.brandPurple,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'AVAILABLE ROLES',
                                    style: TextStyle(
                                      color: AppColors.labelPurple,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Role cards
                              ..._roleOptions.map((opt) => Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _RoleCard(
                                      option: opt,
                                      isSelected: selected == opt.role,
                                      onTap: () => context
                                          .read<RoleSelectionBloc>()
                                          .add(RoleSelected(opt.role)),
                                    ),
                                  )),

                              const SizedBox(height: 12),
                              _ContinueButton(
                                isEnabled: hasSelection,
                                isLoading: isSaving,
                                onPressed: hasSelection
                                    ? () => context
                                        .read<RoleSelectionBloc>()
                                        .add(const RoleConfirmed())
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              _GuestButton(
                                onPressed: () =>
                                    Navigator.of(context).pushNamedAndRemoveUntil(
                                  AppRoutes.userDashboard,
                                  (_) => false,
                                  arguments: true,
                                ),
                              ),
                              // Bottom safe-area padding
                              SizedBox(
                                height:
                                    MediaQuery.of(context).padding.bottom + 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  final double size;
  final double opacity;
  const _DecorativeCircle({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(opacity),
      ),
    );
  }
}

// ── Data ──────────────────────────────────────────────────────────────────────

class _RoleOptionData {
  final UserRole role;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color selectedIconBg;

  const _RoleOptionData({
    required this.role,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.selectedIconBg,
  });
}

const _roleOptions = [
  _RoleOptionData(
    role: UserRole.user,
    label: 'User',
    subtitle: 'Browse and explore listings',
    icon: Icons.person_rounded,
    iconBg: AppColors.userRoleIconBg,
    iconColor: AppColors.brandPurple,
    selectedIconBg: AppColors.brandPurple,
  ),
  _RoleOptionData(
    role: UserRole.owner,
    label: 'Owner',
    subtitle: 'Manage your properties',
    icon: Icons.home_rounded,
    iconBg: AppColors.ownerRoleIconBg,
    iconColor: AppColors.ownerBlue,
    selectedIconBg: AppColors.ownerBlue,
  ),
  _RoleOptionData(
    role: UserRole.seller,
    label: 'Seller',
    subtitle: 'List properties for sale',
    icon: Icons.sell_rounded,
    iconBg: AppColors.sellerRoleIconBg,
    iconColor: AppColors.sellerGreen,
    selectedIconBg: AppColors.sellerGreen,
  ),
  _RoleOptionData(
    role: UserRole.company,
    label: 'Company',
    subtitle: 'Manage multiple assets as a business',
    icon: Icons.business_rounded,
    iconBg: AppColors.companyRoleIconBg,
    iconColor: AppColors.companyAmber,
    selectedIconBg: AppColors.companyAmber,
  ),
];

// ── Role card ─────────────────────────────────────────────────────────────────

class _RoleCard extends StatelessWidget {
  final _RoleOptionData option;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: isSelected
              ? option.iconColor.withOpacity(0.04)
              : AppColors.cardBgUnselected,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? option.iconColor : AppColors.cardBorderUnselected,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: option.iconColor.withOpacity(0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [
                  const BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          children: [
            // Icon container
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: isSelected ? option.selectedIconBg : option.iconBg,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                option.icon,
                color: isSelected ? Colors.white : option.iconColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: TextStyle(
                      color: isSelected
                          ? AppColors.darkText
                          : AppColors.darkText,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    option.subtitle,
                    style: const TextStyle(
                      color: AppColors.secondaryGrayText,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Radio indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? option.iconColor : Colors.transparent,
                border: Border.all(
                  color:
                      isSelected ? option.iconColor : AppColors.lightLavender,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 13)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Guest button ──────────────────────────────────────────────────────────────

class _GuestButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _GuestButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.lightLavender, width: 1.5),
          backgroundColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_outline_rounded,
                size: 18, color: AppColors.brandPurple),
            SizedBox(width: 8),
            Text(
              'Continue as Guest',
              style: TextStyle(
                color: AppColors.brandPurple,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Continue button ───────────────────────────────────────────────────────────

class _ContinueButton extends StatelessWidget {
  final bool isEnabled;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _ContinueButton({
    required this.isEnabled,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isEnabled
              ? const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [AppColors.brandPurpleDark, AppColors.brandPurpleMid],
                )
              : null,
          color: !isEnabled ? AppColors.lightLavender : null,
          borderRadius: BorderRadius.circular(14),
          boxShadow: isEnabled
              ? [
                  BoxShadow(
                    color: AppColors.brandPurple.withOpacity(0.45),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5),
                )
              : const Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
        ),
      ),
    );
  }
}
