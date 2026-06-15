import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/owner_listing_entity.dart';
import '../../domain/entities/owner_listing_status.dart';
import '../../shared/widgets/owner_nav_bar.dart';
import '../bloc/owner_dashboard_bloc.dart';
import '../../../../../core/widgets/api_image.dart';

class OwnerDashboardPage extends StatefulWidget {
  const OwnerDashboardPage({super.key});

  @override
  State<OwnerDashboardPage> createState() => _OwnerDashboardPageState();
}

class _OwnerDashboardPageState extends State<OwnerDashboardPage> {
  late final OwnerDashboardBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = di.sl<OwnerDashboardBloc>()..add(const OwnerDashboardStarted());
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: const _OwnerDashboardView(),
    );
  }
}

class _OwnerDashboardView extends StatefulWidget {
  const _OwnerDashboardView();

  @override
  State<_OwnerDashboardView> createState() => _OwnerDashboardViewState();
}

class _OwnerDashboardViewState extends State<_OwnerDashboardView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<OwnerDashboardBloc>().add(const OwnerDashboardRefreshed());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OwnerDashboardBloc, OwnerDashboardState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        if (state.message == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message!),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
        context
            .read<OwnerDashboardBloc>()
            .add(const OwnerDashboardMessageCleared());
      },
      builder: (context, state) {
        final isLoading =
            state.status == OwnerDashboardStatus.loading && !state.hasData;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: AppColors.lightGrayBg,
            appBar: _OwnerAppBar(onNotifications: () {}),
            bottomNavigationBar: const OwnerNavBar(activeTab: OwnerTab.home),
            body: isLoading
                ? const _LoadingView()
                : RefreshIndicator(
                    color: AppColors.mainPurple,
                    displacement: 100,
                    onRefresh: () async {
                      context
                          .read<OwnerDashboardBloc>()
                          .add(const OwnerDashboardRefreshed());
                      await Future<void>.delayed(
                          const Duration(milliseconds: 350));
                    },
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        // Hero header sliver
                        _HeroHeader(
                          listings: state.listings,
                          onNotifications: () {},
                        ),

                        // Stats row
                        SliverToBoxAdapter(
                          child: _StatsRow(listings: state.listings),
                        ),

                        // My Properties header
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const _SectionTitle(
                                  title: 'My Properties',
                                  subtitle: 'Listed homes & villas',
                                ),
                                if (state.listings.isNotEmpty)
                                  _AddNewButton(
                                      onTap: () => _openAddListing(context)),
                              ],
                            ),
                          ),
                        ),

                        // Properties list or empty state
                        if (state.listings.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                              child: _EmptyListings(
                                  onAdd: () => _openAddListing(context)),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _PropertyCard(
                                    listing: state.listings[index],
                                    onTap: () async {
                                      await Navigator.of(context).pushNamed(
                                        AppRoutes.manageListing,
                                        arguments: state.listings[index],
                                      );
                                      if (context.mounted) {
                                        context.read<OwnerDashboardBloc>().add(
                                            const OwnerDashboardRefreshed());
                                      }
                                    },
                                  ),
                                ),
                                childCount: state.listings.length,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }
}

// ─── App Bar ─────────────────────────────────────────────────────────────────

class _OwnerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onNotifications;

  const _OwnerAppBar({required this.onNotifications});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.primaryDarkText,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      automaticallyImplyLeading: false,
      title: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: RichText(
          text: const TextSpan(
            children: [
              TextSpan(
                text: 'RED ',
                style: TextStyle(
                  color: AppColors.primaryDarkText,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
              TextSpan(
                text: 'SAND',
                style: TextStyle(
                  color: Color(0xFFD94F6C),
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 0.8, color: AppColors.borderGray),
      ),
      actions: [
        IconButton(
          onPressed: onNotifications,
          icon: const Icon(Icons.notifications_none_rounded, size: 26),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

// ─── Loading ─────────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      body: Center(
        child: CircularProgressIndicator(color: AppColors.mainPurple),
      ),
    );
  }
}

// ─── Hero Header ─────────────────────────────────────────────────────────────

class _HeroHeader extends StatelessWidget {
  final List<OwnerListingEntity> listings;
  final VoidCallback onNotifications;

  const _HeroHeader({
    required this.listings,
    required this.onNotifications,
  });

  @override
  Widget build(BuildContext context) {
    final activeCount = listings.where((l) => l.status.isActive).length;
    final totalLeads =
        listings.fold<int>(0, (sum, l) => sum + l.interestedBuyersCount);

    return SliverToBoxAdapter(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.5, 1.0],
            colors: [
              Color(0xFF3A2FB0),
              Color(0xFF5B3FD6),
              Color(0xFF7B6CF6),
            ],
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(32),
            bottomRight: Radius.circular(32),
          ),
        ),
        child: Stack(
          children: [
            // Decorative circles
            Positioned(
              top: -30,
              right: -30,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: 40,
              right: 20,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Greeting row
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good day, Owner 👋',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Manage your properties',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Avatar
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.3), width: 1.5),
                        ),
                        child: const Icon(Icons.person_outline_rounded,
                            color: Colors.white, size: 26),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Inline highlights
                  Row(
                    children: [
                      _HeaderChip(
                        icon: Icons.home_work_outlined,
                        label:
                            '${listings.length} Propert${listings.length == 1 ? 'y' : 'ies'}',
                      ),
                      const SizedBox(width: 10),
                      _HeaderChip(
                        icon: Icons.bolt_rounded,
                        label: '$activeCount Active',
                      ),
                      const SizedBox(width: 10),
                      _HeaderChip(
                        icon: Icons.people_alt_outlined,
                        label: '$totalLeads Leads',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: Colors.white.withOpacity(0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stats Row ────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final List<OwnerListingEntity> listings;

  const _StatsRow({required this.listings});

  @override
  Widget build(BuildContext context) {
    final activeCount = listings.where((l) => l.status.isActive).length;
    final totalLeads =
        listings.fold<int>(0, (sum, l) => sum + l.interestedBuyersCount);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          _StatCard(
            icon: Icons.home_work_rounded,
            iconColor: AppColors.deepRoyalPurple,
            iconBg: AppColors.veryLightPurpleBg,
            value: '${listings.length}',
            label: 'Listed',
          ),
          const SizedBox(width: 12),
          _StatCard(
            icon: Icons.bolt_rounded,
            iconColor: AppColors.mintGreen,
            iconBg: AppColors.lightMint,
            value: '$activeCount',
            label: 'Active',
          ),
          const SizedBox(width: 12),
          _StatCard(
            icon: Icons.people_rounded,
            iconColor: AppColors.cyanBlue,
            iconBg: AppColors.softSkyBlue,
            value: '$totalLeads',
            label: 'Leads',
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDarkText,
                height: 1,
              ),
            ),
            const SizedBox(height: 3),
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

// ─── Property Card ────────────────────────────────────────────────────────────

class _PropertyCard extends StatelessWidget {
  final OwnerListingEntity listing;
  final VoidCallback onTap;

  const _PropertyCard({
    required this.listing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(listing.status);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  listing.imageUrl.isNotEmpty
                      ? ApiImage(
                          url: listing.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _ImagePlaceholder(),
                        )
                      : _ImagePlaceholder(),
                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.6),
                          Colors.transparent,
                        ],
                        stops: const [0, 0.6],
                      ),
                    ),
                  ),
                  // Status badge
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                              color: statusColor.withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 2))
                        ],
                      ),
                      child: Text(
                        listing.status.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                  // Price
                  Positioned(
                    bottom: 12,
                    left: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '₹${_formatPrice(listing.price)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            shadows: [
                              Shadow(blurRadius: 8, color: Colors.black54)
                            ],
                          ),
                        ),
                        Text(
                          'per month',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Leads badge bottom-right
                  Positioned(
                    bottom: 12,
                    right: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.people_alt_rounded,
                              size: 12, color: AppColors.cyanBlue),
                          const SizedBox(width: 4),
                          Text(
                            '${listing.interestedBuyersCount} leads',
                            style: const TextStyle(
                              color: AppColors.primaryDarkText,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Details
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDarkText,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded,
                          size: 14, color: AppColors.mainPurple),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${listing.locality}, ${listing.city}',
                          style: const TextStyle(
                            color: AppColors.secondaryGrayText,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Stats row
                  Row(
                    children: [
                      _StatChip(
                        icon: Icons.bed_rounded,
                        label: '${listing.bedrooms} Beds',
                        color: AppColors.mainPurple,
                      ),
                      const SizedBox(width: 8),
                      _StatChip(
                        icon: Icons.straighten_rounded,
                        label:
                            '${listing.areaSqft.toStringAsFixed(0)} sqft',
                        color: AppColors.cyanBlue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _OutlineActionButton(
                    icon: Icons.edit_rounded,
                    label: 'Manage',
                    onTap: onTap,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OutlineActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _OutlineActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.borderGray, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: AppColors.deepRoyalPurple),
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.deepRoyalPurple,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty Listings ───────────────────────────────────────────────────────────

class _EmptyListings extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyListings({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.veryLightPurpleBg, Color(0xFFE8E4FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.home_work_rounded,
                size: 38, color: AppColors.mainPurple),
          ),
          const SizedBox(height: 20),
          const Text(
            'No properties yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkText,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add your first home or villa\nto start getting leads.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryGrayText,
              height: 1.5,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 32),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.mainPurple, AppColors.deepRoyalPurple],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.mainPurple.withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Add Listing',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Misc Widgets ─────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDarkText,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.secondaryGrayText,
            fontSize: 13,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _AddNewButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddNewButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.mainPurple, AppColors.deepRoyalPurple],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.mainPurple.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: Colors.white, size: 16),
            SizedBox(width: 5),
            Text(
              'Add New',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.veryLightPurpleBg, Color(0xFFE8E4FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.home_rounded, size: 52, color: AppColors.lightLavender),
    );
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

Future<void> _openAddListing(BuildContext context) async {
  await Navigator.of(context).pushNamed(AppRoutes.addListing);
}


Color _statusColor(OwnerListingStatus status) {
  switch (status) {
    case OwnerListingStatus.draft:
      return AppColors.secondaryGrayText;
    case OwnerListingStatus.pending:
      return AppColors.cyanBlue;
    case OwnerListingStatus.approved:
      return AppColors.mintGreen;
    case OwnerListingStatus.flagged:
      return Colors.deepOrange;
    case OwnerListingStatus.rented:
      return AppColors.mainPurple;
  }
}

String _formatPrice(double price) {
  if (price >= 10000000) return '${(price / 10000000).toStringAsFixed(1)}Cr';
  if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
  if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
  return price.toStringAsFixed(0);
}
