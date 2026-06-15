import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/bloc/socket_bloc.dart';
import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/socket_connector.dart';
import '../../../../shared/auth/presentation/bloc/login_bloc.dart';
import '../../../../shared/filter/domain/entities/filter_entity.dart';
import '../../../../shared/profile/domain/entities/user_profile.dart';
import '../../../../shared/profile/presentation/bloc/profile_bloc.dart';
import '../../../../shared/profile/presentation/bloc/profile_event.dart';
import '../../../../shared/profile/presentation/bloc/profile_state.dart';
import '../../../../user/home/domain/entities/listing_entity.dart';
import '../../../../user/home/presentation/bloc/home_bloc.dart';
import '../../../../user/home/presentation/bloc/home_event.dart';
import '../../../../user/home/presentation/bloc/home_state.dart';
import '../../../../user/notifications/presentation/bloc/notification_bloc.dart';
import '../../../../user/notifications/presentation/bloc/notification_event.dart';
import '../../../../user/notifications/presentation/bloc/notification_state.dart';

import '../../../../user/shared/presentation/widgets/user_bottom_nav_bar.dart';
import '../widgets/dashboard_error_state.dart';
import '../widgets/dashboard_featured_properties.dart';
import '../widgets/dashboard_hero_banner.dart';
import '../widgets/dashboard_investment_section.dart';
import '../widgets/dashboard_next_step_card.dart';
import '../widgets/dashboard_post_listing_banner.dart';
import '../widgets/dashboard_property_categories.dart';
import '../widgets/dashboard_recommended_projects.dart';
import '../widgets/dashboard_stats_strip.dart';

class UserDashboardPage extends StatelessWidget {
  final bool isGuest;

  const UserDashboardPage({super.key, this.isGuest = false});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => di.sl<LoginBloc>()),
        if (!isGuest)
          BlocProvider(
            create: (_) => di.sl<NotificationBloc>()
              ..add(const NotificationsLoadRequested()),
          ),
        BlocProvider(
          create: (_) {
            final bloc = di.sl<ProfileBloc>();
            if (!isGuest) bloc.add(const ProfileLoadRequested());
            return bloc;
          },
        ),
        BlocProvider(
            create: (_) => di.sl<HomeBloc>()..add(const LoadHomeData())),
      ],
      child: SocketConnector(child: _UserDashboardView(isGuest: isGuest)),
    );
  }
}

class _UserDashboardView extends StatefulWidget {
  final bool isGuest;
  const _UserDashboardView({this.isGuest = false});

  @override
  State<_UserDashboardView> createState() => _UserDashboardViewState();
}

class _UserDashboardViewState extends State<_UserDashboardView> {
  String _listingFor = 'rent';

  @override
  Widget build(BuildContext context) {
    final bottomNav = UserBottomNavBar(
      currentTab: UserNavTab.home,
      isGuest: widget.isGuest,
    );

    if (widget.isGuest) {
      return Scaffold(
        backgroundColor: AppColors.lightGrayBg,
        appBar: const _DashboardAppBar(isGuest: true),
        bottomNavigationBar: bottomNav,
        body: _DashboardBody(
          profile: null,
          isGuest: true,
          listingFor: _listingFor,
          onListingForChanged: _onListingForChanged,
          onSearch: _handleSearch,
          onPropertyTap: _openPropertyDetails,
          onCategoryTap: _openCategory,
          onCreateAccount: () => UserBottomNavBar.navigateTo(
            context,
            UserNavTab.profile,
            isGuest: true,
          ),
        ),
      );
    }

    return BlocListener<LoginBloc, LoginState>(
      listener: (context, loginState) {
        if (loginState is LogoutSuccess) {
          context.read<SocketBloc>().add(const SocketDisconnect());
          Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
        } else if (loginState is LogoutFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(loginState.message), backgroundColor: Colors.red),
          );
        }
      },
      child: BlocConsumer<ProfileBloc, ProfileState>(
        listenWhen: (prev, curr) =>
            prev.message != curr.message && curr.message != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message!)));
          context.read<ProfileBloc>().add(const ProfileMessageCleared());
        },
        builder: (context, profileState) {
          final profile = profileState.profile;
          final isInitialLoading =
              profileState.status == ProfileStatus.loading && profile == null;

          return Scaffold(
            backgroundColor: AppColors.lightGrayBg,
            appBar: const _DashboardAppBar(),
            bottomNavigationBar: bottomNav,
            body: isInitialLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.mainPurple))
                : profileState.status == ProfileStatus.failure &&
                        profile == null
                    ? DashboardErrorState(
                        message: profileState.message ??
                            'Unable to load your dashboard.',
                        onRetry: () => context
                            .read<ProfileBloc>()
                            .add(const ProfileLoadRequested()),
                      )
                    : _DashboardBody(
                        profile: profile,
                        isGuest: false,
                        listingFor: _listingFor,
                        onListingForChanged: _onListingForChanged,
                        onSearch: _handleSearch,
                        onPropertyTap: _openPropertyDetails,
                        onCategoryTap: _openCategory,
                        onNavigateToProfile: () => UserBottomNavBar.navigateTo(
                            context, UserNavTab.profile),
                        visitCount: profileState.visits.length,
                        completeness: 0,
                      ),
          );
        },
      ),
    );
  }

  void _handleSearch(String query, String listingFor) {
    Navigator.of(context).pushNamed(
      AppRoutes.searchResult,
      arguments: SearchResultArgs(
        query: query,
        initialFilter: FilterEntity(listingFor: listingFor),
      ),
    );
  }

  void _onListingForChanged(String value) {
    setState(() => _listingFor = value);
    context.read<HomeBloc>().add(ToggleListingFor(value));
  }

  void _openPropertyDetails(ListingEntity listing) {
    Navigator.of(context).pushNamed(
      AppRoutes.propertyDetails,
      arguments: PropertyDetailsArgs(listing: listing),
    );
  }

  void _openCategory(String propertyType) {
    Navigator.of(context).pushNamed(
      AppRoutes.searchResult,
      arguments: SearchResultArgs(
        query: '',
        initialFilter: FilterEntity(
            listingFor: _listingFor, propertyType: propertyType),
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  final UserProfile? profile;
  final bool isGuest;
  final String listingFor;
  final void Function(String) onListingForChanged;
  final void Function(String query, String listingFor) onSearch;
  final void Function(ListingEntity) onPropertyTap;
  final void Function(String propertyType) onCategoryTap;
  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onCreateAccount;
  final int visitCount;
  final int completeness;

  const _DashboardBody({
    required this.profile,
    required this.isGuest,
    required this.listingFor,
    required this.onListingForChanged,
    required this.onSearch,
    required this.onPropertyTap,
    required this.onCategoryTap,
    this.onNavigateToProfile,
    this.onCreateAccount,
    this.visitCount = 0,
    this.completeness = 0,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.mainPurple,
      displacement: 60,
      onRefresh: () async {
        if (!isGuest) {
          context.read<ProfileBloc>().add(const ProfileRefreshRequested());
        }
        context.read<HomeBloc>().add(const LoadHomeData());
        await Future<void>.delayed(const Duration(milliseconds: 500));
      },
      child: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, homeState) {
          final featured = homeState is HomeLoaded
              ? homeState.featuredListings
              : <ListingEntity>[];
          final recommended = homeState is HomeLoaded
              ? homeState.recommendedListings
              : <ListingEntity>[];
          final isHomeLoading = homeState is HomeLoading;

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ── Hero banner (search + tabs) ───────────────────────────
              SliverToBoxAdapter(
                child: DashboardHeroBanner(
                  profile: profile,
                  isGuest: isGuest,
                  listingFor: listingFor,
                  onSearch: onSearch,
                  onListingForChanged: onListingForChanged,
                ),
              ),

              // ── Action card ───────────────────────────────────────────
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              SliverToBoxAdapter(
                child: isGuest
                    ? _GuestBanner(onTap: onCreateAccount ?? () {})
                    : DashboardNextStepCard(
                        onTap: onNavigateToProfile ?? () {}),
              ),

              // ── Stats strip ───────────────────────────────────────────
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              SliverToBoxAdapter(
                child: DashboardStatsStrip(
                  visitCount: isGuest ? 0 : visitCount,
                  completeness: isGuest ? 0 : completeness,
                  isGuest: isGuest,
                  onProfileTap: isGuest ? null : onNavigateToProfile,
                ),
              ),

              // ── Featured Properties ───────────────────────────────────
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              SliverToBoxAdapter(
                child: DashboardFeaturedProperties(
                  listings: featured,
                  isLoading: isHomeLoading,
                  onTap: onPropertyTap,
                  onSeeAll: () => onSearch('', listingFor),
                ),
              ),

              // ── Recommended Projects ──────────────────────────────────
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              SliverToBoxAdapter(
                child: DashboardRecommendedProjects(
                  listings: recommended,
                  isLoading: isHomeLoading,
                  onTap: onPropertyTap,
                  onSeeAll: () => onSearch('', listingFor),
                ),
              ),

              // ── Browse by Category ────────────────────────────────────
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              SliverToBoxAdapter(
                child: DashboardPropertyCategories(
                    onCategoryTap: onCategoryTap),
              ),

              // ── Post Listing Banner ───────────────────────────────────
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(
                child: DashboardPostListingBanner(onPostProperty: () {}),
              ),

              // ── Investment Section ────────────────────────────────────
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              SliverToBoxAdapter(
                child: DashboardInvestmentSection(
                  opportunities: homeState is HomeLoaded
                      ? homeState.investments
                      : const [],
                  isLoading: isHomeLoading,
                  onViewAll: () {},
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 36)),
            ],
          );
        },
      ),
    );
  }
}

// ── Guest banner ──────────────────────────────────────────────────────────────

class _GuestBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _GuestBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4C3FC1), Color(0xFF7B72F5)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5B50E8).withOpacity(0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.person_add_rounded,
                  color: Colors.white, size: 24),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Create a free account',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Save listings, track visits & get personalised alerts.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 16, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}

// ── App Bar ───────────────────────────────────────────────────────────────────

class _DashboardAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isGuest;
  const _DashboardAppBar({this.isGuest = false});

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
        if (!isGuest)
          BlocBuilder<NotificationBloc, NotificationState>(
            buildWhen: (p, c) => p.unreadCount != c.unreadCount,
            builder: (context, state) {
              return IconButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.notifications),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_none_rounded, size: 26),
                    if (state.unreadCount > 0)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFFD94F6C),
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                              minWidth: 16, minHeight: 16),
                          child: Text(
                            state.unreadCount > 99
                                ? '99+'
                                : '${state.unreadCount}',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        const SizedBox(width: 4),
      ],
    );
  }
}
