import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/widgets/api_image.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/seller_analytics_entity.dart';
import '../../domain/entities/seller_listing_entity.dart';
import '../../domain/entities/seller_listing_status.dart';
import '../bloc/seller_dashboard_bloc.dart';

class SellerDashboardPage extends StatefulWidget {
  final SellerDashboardBloc? bloc;
  final VoidCallback? onGoToListings;
  final VoidCallback? onGoToLeads;

  const SellerDashboardPage({
    super.key,
    this.bloc,
    this.onGoToListings,
    this.onGoToLeads,
  });

  @override
  State<SellerDashboardPage> createState() => _SellerDashboardPageState();
}

class _SellerDashboardPageState extends State<SellerDashboardPage> {
  SellerDashboardBloc get _bloc => widget.bloc ?? di.sl<SellerDashboardBloc>();

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _bloc..add(const SellerDashboardStarted()),
      child: _SellerDashboardView(
        onGoToListings: widget.onGoToListings,
        onGoToLeads: widget.onGoToLeads,
      ),
    );
  }
}

class _SellerDashboardView extends StatefulWidget {
  final VoidCallback? onGoToListings;
  final VoidCallback? onGoToLeads;

  const _SellerDashboardView({
    this.onGoToListings,
    this.onGoToLeads,
  });

  @override
  State<_SellerDashboardView> createState() => _SellerDashboardViewState();
}

class _SellerDashboardViewState extends State<_SellerDashboardView>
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
      context
          .read<SellerDashboardBloc>()
          .add(const SellerDashboardRefreshed());
    }
  }

  Future<void> _onManageListing(SellerListingEntity listing) async {
    await Navigator.of(context).pushNamed(
      AppRoutes.sellerManageListing,
      arguments: listing,
    );
    if (mounted) {
      context
          .read<SellerDashboardBloc>()
          .add(const SellerDashboardRefreshed());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SellerDashboardBloc, SellerDashboardState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        if (state.message == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message!),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
        context
            .read<SellerDashboardBloc>()
            .add(const SellerDashboardMessageCleared());
      },
      builder: (context, state) {
        final isInitialLoading =
            state.status == SellerDashboardStatus.loading && !state.hasData;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: AppColors.lightGrayBg,
            appBar: _SellerAppBar(),
            body: isInitialLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.mainPurple))
                : RefreshIndicator(
                    color: AppColors.mainPurple,
                    displacement: 100,
                    onRefresh: () async {
                      context
                          .read<SellerDashboardBloc>()
                          .add(const SellerDashboardRefreshed());
                      await Future<void>.delayed(
                          const Duration(milliseconds: 350));
                    },
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        // Hero
                        _HeroHeader(
                          analytics: state.analytics,
                          listings: state.listings,
                        ),
                        // Stat cards
                        SliverToBoxAdapter(
                          child: _StatsRow(
                            analytics: state.analytics,
                            listings: state.listings,
                          ),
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
                                    onTap: widget.onGoToListings,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        // Properties list or empty state
                        if (state.listings.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                              child: _EmptyListings(
                                onAdd: widget.onGoToListings,
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _PropertyCard(
                                    listing: state.listings[index],
                                    onTap: () => _onManageListing(
                                        state.listings[index]),
                                  ),
                                ),
                                childCount: state.listings.length,
                              ),
                            ),
                          ),
                        // Analytics Overview
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                EdgeInsets.fromLTRB(20, 28, 20, 14),
                            child: _SectionTitle(
                              title: 'Analytics Overview',
                              subtitle:
                                  'Listing performance & lead health.',
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                          sliver: SliverToBoxAdapter(
                            child: _AnalyticsCard(
                                analytics: state.analytics),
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

// ── App Bar ───────────────────────────────────────────────────────────────────

class _SellerAppBar extends StatelessWidget implements PreferredSizeWidget {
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
          onPressed: () {},
          icon: const Icon(Icons.notifications_none_rounded, size: 26),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

// ── Hero Header ───────────────────────────────────────────────────────────────

class _HeroHeader extends StatelessWidget {
  final SellerAnalyticsEntity? analytics;
  final List<SellerListingEntity> listings;

  const _HeroHeader({required this.analytics, required this.listings});

  @override
  Widget build(BuildContext context) {
    final totalListings =
        analytics?.totalListings ?? listings.length;
    final totalLeads = analytics?.totalLeads ?? 0;
    final featured = analytics?.featuredListings ??
        listings.where((l) => l.isFeatured).length;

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
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good day, Seller 👋',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Your sales portfolio at a glance',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 1.5),
                        ),
                        child: const Icon(
                            Icons.storefront_outlined,
                            color: Colors.white,
                            size: 24),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      _HeaderChip(
                        icon: Icons.inventory_2_outlined,
                        label:
                            '$totalListings Listing${totalListings == 1 ? '' : 's'}',
                      ),
                      const SizedBox(width: 10),
                      _HeaderChip(
                        icon: Icons.bolt_rounded,
                        label: '$featured Featured',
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
        border: Border.all(
            color: Colors.white.withOpacity(0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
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

// ── Stats Row ─────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final SellerAnalyticsEntity? analytics;
  final List<SellerListingEntity> listings;

  const _StatsRow({required this.analytics, required this.listings});

  @override
  Widget build(BuildContext context) {
    final totalViews = analytics?.totalViews ?? 0;
    final totalLeads = analytics?.totalLeads ?? 0;
    final conversion = analytics?.displayLeadConversionRate ?? 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          _StatCard(
            icon: Icons.visibility_outlined,
            iconColor: AppColors.cyanBlue,
            iconBg: AppColors.softSkyBlue,
            value: _formatCount(totalViews),
            label: 'Views',
          ),
          const SizedBox(width: 12),
          _StatCard(
            icon: Icons.people_rounded,
            iconColor: AppColors.mintGreen,
            iconBg: AppColors.lightMint,
            value: '$totalLeads',
            label: 'Leads',
          ),
          const SizedBox(width: 12),
          _StatCard(
            icon: Icons.percent_rounded,
            iconColor: AppColors.deepRoyalPurple,
            iconBg: AppColors.veryLightPurpleBg,
            value: '${conversion.toStringAsFixed(1)}%',
            label: 'Conv.',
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

// ── Analytics Card ────────────────────────────────────────────────────────────

class _AnalyticsCard extends StatelessWidget {
  final SellerAnalyticsEntity? analytics;

  const _AnalyticsCard({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final data = analytics;
    if (data == null) {
      return const _EmptyState(
        icon: Icons.query_stats_rounded,
        title: 'Analytics not available',
        subtitle: 'Pull down to refresh.',
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderGray),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.4,
            children: [
              _StatTile(
                icon: Icons.visibility_outlined,
                label: 'Total Views',
                value: '${data.totalViews}',
                color: AppColors.cyanBlue,
              ),
              _StatTile(
                icon: Icons.groups_outlined,
                label: 'Total Leads',
                value: '${data.totalLeads}',
                color: AppColors.mintGreen,
              ),
              _StatTile(
                icon: Icons.percent_rounded,
                label: 'Conversion',
                value:
                    '${data.displayLeadConversionRate.toStringAsFixed(1)}%',
                color: AppColors.mainPurple,
              ),
              _StatTile(
                icon: Icons.timer_outlined,
                label: 'Avg Response',
                value: '${data.averageResponseMinutes}m',
                color: AppColors.deepRoyalPurple,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Status breakdown',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDarkText,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatusChip(
                  status: SellerListingStatus.draft,
                  count: data.draftCount),
              _StatusChip(
                  status: SellerListingStatus.pending,
                  count: data.pendingCount),
              _StatusChip(
                  status: SellerListingStatus.approved,
                  count: data.approvedCount),
              _StatusChip(
                  status: SellerListingStatus.flagged,
                  count: data.flaggedCount),
              _StatusChip(
                  status: SellerListingStatus.sold,
                  count: data.soldCount),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Small Widgets ─────────────────────────────────────────────────────────────

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.lightGrayBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.secondaryGrayText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final SellerListingStatus status;
  final int count;

  const _StatusChip({required this.status, required this.count});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '${status.label}: $count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.veryLightPurpleBg,
                  Color(0xFFE8E4FF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(icon, size: 34, color: AppColors.mainPurple),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDarkText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.secondaryGrayText,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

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

// ── Add New Button ────────────────────────────────────────────────────────────

class _AddNewButton extends StatelessWidget {
  final VoidCallback? onTap;

  const _AddNewButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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

// ── Empty Listings ────────────────────────────────────────────────────────────

class _EmptyListings extends StatelessWidget {
  final VoidCallback? onAdd;

  const _EmptyListings({this.onAdd});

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
            child: const Icon(Icons.storefront_outlined,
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
            'Add your first listing\nto start getting leads.',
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

// ── Property Card ─────────────────────────────────────────────────────────────

class _PropertyCard extends StatelessWidget {
  final SellerListingEntity listing;
  final VoidCallback? onTap;

  const _PropertyCard({required this.listing, this.onTap});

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
                      ],
                    ),
                  ),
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
                  Row(
                    children: [
                      _PropertyStatChip(
                        icon: Icons.bed_rounded,
                        label: '${listing.bedrooms} Beds',
                        color: AppColors.mainPurple,
                      ),
                      const SizedBox(width: 8),
                      _PropertyStatChip(
                        icon: Icons.storefront_outlined,
                        label: listing.isFeatured ? 'Featured' : 'Standard',
                        color: listing.isFeatured
                            ? AppColors.mintGreen
                            : AppColors.secondaryGrayText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: onTap,
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: AppColors.borderGray, width: 1.5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit_rounded,
                              size: 16,
                              color: AppColors.deepRoyalPurple),
                          SizedBox(width: 7),
                          Text(
                            'Manage',
                            style: TextStyle(
                              color: AppColors.deepRoyalPurple,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _PropertyStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _PropertyStatChip(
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
      child: const Icon(Icons.storefront_outlined,
          size: 52, color: AppColors.lightLavender),
    );
  }
}

String _formatPrice(double price) {
  if (price >= 10000000) return '${(price / 10000000).toStringAsFixed(1)}Cr';
  if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
  if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
  return price.toStringAsFixed(0);
}

// ─────────────────────────────────────────────────────────────────────────────

Color _statusColor(SellerListingStatus status) {
  return switch (status) {
    SellerListingStatus.draft => AppColors.secondaryGrayText,
    SellerListingStatus.pending => AppColors.cyanBlue,
    SellerListingStatus.approved => AppColors.mintGreen,
    SellerListingStatus.flagged => Colors.deepOrange,
    SellerListingStatus.sold => AppColors.mainPurple,
  };
}

String _formatCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}
