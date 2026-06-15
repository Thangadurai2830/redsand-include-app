import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../shared/presentation/widgets/user_bottom_nav_bar.dart';
import '../../../../shared/filter/domain/entities/filter_entity.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/search_suggestion_entity.dart';
import '../../../../user/dashboard/presentation/widgets/dashboard_investment_section.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../widgets/home_trust_strip.dart';
import '../widgets/home_sell_business_banner.dart';
import '../widgets/home_upcoming_projects.dart';
import '../widgets/home_reputed_sellers.dart';
import '../widgets/home_newly_added.dart';
import '../widgets/home_news_blogs.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  // Source of truth for the toggle — kept in sync with the bloc state.
  // Bloc state is authoritative; local field is the *last known* selection so
  // that _goToSearchResult always uses the correct value even during a reload.
  String _listingFor = 'rent';

  @override
  void initState() {
    super.initState();
    context.read<HomeBloc>().add(const LoadHomeData());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _goToSearchResult(String query, {String? propertyType}) {
    _searchController.clear();
    context.read<HomeBloc>().add(const ClearSearch());
    final filter = FilterEntity(
      listingFor: _listingFor,
      propertyType: propertyType,
    );
    Navigator.of(context).pushNamed(
      AppRoutes.searchResult,
      arguments: SearchResultArgs(query: query, initialFilter: filter),
    );
  }

  void _openProperty(ListingEntity listing) {
    Navigator.of(context).pushNamed(
      AppRoutes.propertyDetails,
      arguments: PropertyDetailsArgs(listing: listing),
    );
  }

  void _openAddListing() {
    Navigator.of(context).pushNamed(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      bottomNavigationBar: UserBottomNavBar(
        currentTab: UserNavTab.home,
        onSearchTap: () => UserBottomNavBar.navigateTo(
          context,
          UserNavTab.search,
          listingFor: _listingFor,
        ),
      ),
      body: BlocConsumer<HomeBloc, HomeState>(
        listenWhen: (_, c) => c is HomeLoaded,
        listener: (_, state) {
          if (state is HomeLoaded) {
            setState(() => _listingFor = state.listingFor);
          }
        },
        builder: (context, state) {
          final activeListingFor =
              (state is HomeLoaded) ? state.listingFor : _listingFor;
          return RefreshIndicator(
            color: AppColors.mainPurple,
            onRefresh: () async {
              context.read<HomeBloc>().add(const HomeRefreshRequested());
              await context.read<HomeBloc>().stream.firstWhere(
                    (s) => s is HomeLoaded || s is HomeError,
                  );
            },
            child: CustomScrollView(
              slivers: [
                _buildAppBar(context, state),
                if (state is HomeSearchSuggestionsLoaded)
                  _buildSuggestionsList(context, state.suggestions)
                else ...[
                  _buildRentBuyToggle(context, activeListingFor),
                  _buildQuickCategories(context),
                  if (state is HomeLoading)
                    const SliverFillRemaining(
                      child: Center(
                        child: CircularProgressIndicator(
                            color: AppColors.mainPurple),
                      ),
                    )
                  else if (state is HomeLocationDisabled)
                    SliverFillRemaining(
                      child: _buildLocationGate(
                        context,
                        icon: Icons.location_off_rounded,
                        title: 'Enable Location',
                        subtitle:
                            'Turn on GPS to discover properties near you.',
                        buttonLabel: 'Enable GPS',
                        onTap: () async {
                          await Geolocator.openLocationSettings();
                          if (context.mounted) {
                            context
                                .read<HomeBloc>()
                                .add(const HomeRefreshRequested());
                          }
                        },
                      ),
                    )
                  else if (state is HomeLocationPermissionDenied)
                    SliverFillRemaining(
                      child: _buildLocationGate(
                        context,
                        icon: Icons.location_disabled_rounded,
                        title: 'Location Permission Required',
                        subtitle:
                            'Please allow location access in app settings to continue.',
                        buttonLabel: 'Open Settings',
                        onTap: () async {
                          await Geolocator.openAppSettings();
                          if (context.mounted) {
                            context
                                .read<HomeBloc>()
                                .add(const HomeRefreshRequested());
                          }
                        },
                      ),
                    )
                  else if (state is HomeError)
                    SliverFillRemaining(
                      child: Center(
                        child: Text(
                          state.message,
                          style: const TextStyle(
                              color: AppColors.secondaryGrayText),
                        ),
                      ),
                    )
                  else if (state is HomeLoaded) ...[
                    // Trust indicators
                    const SliverToBoxAdapter(child: SizedBox(height: 20)),
                    const SliverToBoxAdapter(child: HomeTrustStrip()),

                    // Featured Properties
                    _buildSectionHeader(
                      'Featured Properties',
                      subtitle:
                          'Discover Featured Properties, Where Quality Meets Convenience.',
                    ),
                    _buildFeaturedListings(state.featuredListings),

                    // Recommended Projects
                    _buildSectionHeader(
                      'Recommended Projects',
                      subtitle:
                          'Discover your Dream, where quality meets convenience.',
                    ),
                    _buildRecommendedListings(state.recommendedListings),

                    // Post Listing Banner
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    SliverToBoxAdapter(
                        child: _PostListingBanner(onTap: _openAddListing)),

                    // Property Categories
                    _buildSectionHeader(
                      'What are you looking for?',
                      subtitle: 'Handpicked for you.',
                    ),
                    _buildPropertyCategories(),

                    // Investment Section
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    SliverToBoxAdapter(
                      child: DashboardInvestmentSection(
                        opportunities: state.investments,
                        isLoading: state is HomeLoading,
                        onViewAll: () {},
                      ),
                    ),

                    // Sell Business Banner
                    const SliverToBoxAdapter(child: SizedBox(height: 8)),
                    SliverToBoxAdapter(
                      child: HomeSellBusinessBanner(
                          onRegisterFree: _openAddListing),
                    ),

                    // Upcoming Projects
                    _buildSectionHeader(
                      'Upcoming Projects By Top Builders',
                      subtitle:
                          'Top projects and get early registration benefits.',
                    ),
                    SliverToBoxAdapter(
                      child: HomeUpcomingProjects(
                        listings: state.featuredListings,
                        isLoading: false,
                        onTap: _openProperty,
                      ),
                    ),

                    // Reputed Sellers
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    SliverToBoxAdapter(
                      child: HomeReputedSellers(
                        sellers: state.sellers,
                        isLoading: state is HomeLoading,
                      ),
                    ),

                    // Newly Added
                    _buildSectionHeader(
                      'Newly-added properties',
                      subtitle:
                          'Find your dream property, where quality meets convenience.',
                    ),
                    SliverToBoxAdapter(
                      child: HomeNewlyAdded(
                        listings: state.recommendedListings,
                        isLoading: false,
                        onTap: _openProperty,
                      ),
                    ),

                    // News & Blogs
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    SliverToBoxAdapter(
                      child: HomeNewsBlogs(
                        articles: state.blogArticles,
                        isLoading: state is HomeLoading,
                        onSeeAll: () => _goToSearchResult(''),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, HomeState state) {
    return SliverAppBar(
      expandedHeight: 160,
      pinned: true,
      backgroundColor: AppColors.deepRoyalPurple,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(
                      text: 'RED ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    TextSpan(
                      text: 'SAND',
                      style: TextStyle(
                        color: Color(0xFFFF8FAB),
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Find Your Dream Property',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              _buildSearchBar(context, state),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, HomeState state) {
    final showClear = state is HomeSearchSuggestionsLoaded;
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Icon(Icons.search_rounded,
              color: AppColors.mainPurple, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              keyboardType: TextInputType.streetAddress,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(
                color: AppColors.primaryDarkText,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Search city, locality, project...',
                hintStyle: const TextStyle(
                    color: AppColors.secondaryGrayText, fontSize: 14),
                suffixIcon: showClear
                    ? GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          context.read<HomeBloc>().add(const ClearSearch());
                        },
                        child: const Icon(Icons.close_rounded,
                            size: 18, color: AppColors.secondaryGrayText),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
              ),
              onChanged: (q) =>
                  context.read<HomeBloc>().add(SearchQueryChanged(q)),
              onSubmitted: (q) {
                if (q.trim().isNotEmpty) _goToSearchResult(q.trim());
              },
            ),
          ),
          GestureDetector(
            onTap: () {
              final q = _searchController.text.trim();
              if (q.isNotEmpty) _goToSearchResult(q);
            },
            child: Container(
              margin: const EdgeInsets.all(5),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                gradient: AppColors.ctaGradient,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Text(
                'Search',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRentBuyToggle(BuildContext context, String currentListingFor) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderGray),
          ),
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              _toggleOption(context, 'Buy', 'buy', currentListingFor),
              _toggleOption(context, 'Rent', 'rent', currentListingFor),
              _toggleOption(context, 'PG/Co-living', 'pg', currentListingFor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggleOption(BuildContext context, String label, String value,
      String currentListingFor) {
    final isSelected = currentListingFor == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_listingFor == value) return;
          setState(() => _listingFor = value);
          context.read<HomeBloc>().add(ToggleListingFor(value));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.mainPurple : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? AppColors.white : AppColors.secondaryGrayText,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickCategories(BuildContext context) {
    const categories = [
      (
        'Apartment',
        Icons.apartment_rounded,
        'apartment',
        AppColors.mainPurple,
        AppColors.veryLightPurpleBg
      ),
      (
        'Villa',
        Icons.villa_rounded,
        'villa',
        AppColors.cyanBlue,
        AppColors.softSkyBlue
      ),
      ('PG', Icons.bed_rounded, 'pg', AppColors.mintGreen, AppColors.lightMint),
      (
        'Commercial',
        Icons.store_rounded,
        'commercial',
        Color(0xFF8B5CF6),
        Color(0xFFF3F0FF)
      ),
      (
        'Plot',
        Icons.landscape_rounded,
        'plot',
        Color(0xFFEA580C),
        Color(0xFFFFF1E6)
      ),
      (
        'Other',
        Icons.more_horiz_rounded,
        'other',
        AppColors.softLavender,
        AppColors.veryLightPurpleBg
      ),
    ];
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 96,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          scrollDirection: Axis.horizontal,
          itemCount: categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, i) {
            final (label, icon, type, color, bg) = categories[i];
            return GestureDetector(
              onTap: () => _goToSearchResult('', propertyType: type),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.15),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: color, size: 26),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDarkText,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  SliverToBoxAdapter _buildSectionHeader(String title, {String? subtitle}) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDarkText,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryGrayText,
                    height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedListings(List<ListingEntity> listings) {
    if (listings.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text('No featured listings',
              style: TextStyle(color: AppColors.secondaryGrayText)),
        ),
      );
    }
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 260,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: listings.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, i) => _FeaturedCard(
              listing: listings[i], onTap: () => _openProperty(listings[i])),
        ),
      ),
    );
  }

  Widget _buildRecommendedListings(List<ListingEntity> listings) {
    if (listings.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: Text('No recommendations yet',
              style: TextStyle(color: AppColors.secondaryGrayText)),
        ),
      );
    }
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 240,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: listings.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, i) => _RecommendedCard(
              listing: listings[i], onTap: () => _openProperty(listings[i])),
        ),
      ),
    );
  }

  Widget _buildPropertyCategories() {
    const cats = [
      (
        'Independent\nHouse',
        Icons.home_outlined,
        AppColors.deepRoyalPurple,
        AppColors.veryLightPurpleBg,
        'house'
      ),
      (
        'Independent\nVilla',
        Icons.villa_outlined,
        AppColors.cyanBlue,
        AppColors.softSkyBlue,
        'villa'
      ),
      (
        'Apartments /\nBHK\'s',
        Icons.apartment_outlined,
        AppColors.mainPurple,
        AppColors.veryLightPurpleBg,
        'apartment'
      ),
      (
        'Independent\nFarm House',
        Icons.terrain_outlined,
        AppColors.mintGreen,
        AppColors.lightMint,
        'farmhouse'
      ),
    ];
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 120,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: cats.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, i) {
            final (label, icon, color, bg, type) = cats[i];
            return GestureDetector(
              onTap: () => _goToSearchResult('', propertyType: type),
              child: Container(
                width: 90,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderGray),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                          color: bg, borderRadius: BorderRadius.circular(12)),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDarkText,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSuggestionsList(
      BuildContext context, List<SearchSuggestionEntity> suggestions) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, i) {
          final s = suggestions[i];
          return ListTile(
            leading: Icon(
              s.type == 'city'
                  ? Icons.location_city
                  : s.type == 'locality'
                      ? Icons.map
                      : Icons.apartment,
              color: AppColors.mainPurple,
            ),
            title: Text(s.text),
            subtitle: Text(s.type,
                style: const TextStyle(
                    color: AppColors.secondaryGrayText, fontSize: 12)),
            onTap: () => _goToSearchResult(s.text),
          );
        },
        childCount: suggestions.length,
      ),
    );
  }
  Widget _buildLocationGate(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onTap,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.mainPurple.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 38, color: AppColors.mainPurple),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDarkText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.secondaryGrayText,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.ctaGradient,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.mainPurple.withOpacity(0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    buttonLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}

// ──────────────────────────────────────────────
// Post Listing Banner (dark)
// ──────────────────────────────────────────────

class _PostListingBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _PostListingBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Flexible(
                      child: Text(
                        'LIST ALL TYPE OF YOUR PROPERTIES',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                          color: AppColors.mintGreen,
                          borderRadius: BorderRadius.circular(6)),
                      child: const Text('FREE',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Post your property & reach 45k+ verified buyers & investors.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                        gradient: AppColors.ctaGradient,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Text(
                      'Post Listing for Free',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
                color: AppColors.mainPurple.withOpacity(0.2),
                shape: BoxShape.circle),
            child: const Icon(Icons.add_home_outlined,
                color: AppColors.softLavender, size: 32),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Featured Property Card
// ──────────────────────────────────────────────

Widget _imagePlaceholder(double height) => Container(
      height: height,
      width: double.infinity,
      color: AppColors.veryLightPurpleBg,
      child: Icon(Icons.home_outlined,
          size: height * 0.35, color: AppColors.lightLavender),
    );

class _FeaturedCard extends StatelessWidget {
  final ListingEntity listing;
  final VoidCallback onTap;

  const _FeaturedCard({required this.listing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderGray),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  child: listing.imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: listing.imageUrl,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _imagePlaceholder(140),
                          errorWidget: (_, __, ___) => _imagePlaceholder(140),
                        )
                      : _imagePlaceholder(140),
                ),
                if (listing.isPremium)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: AppColors.deepRoyalPurple,
                          borderRadius: BorderRadius.circular(8)),
                      child: const Text('VERIFIED',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDarkText),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${listing.locality}, ${listing.city}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.secondaryGrayText),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatPrice(listing.price),
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepRoyalPurple),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    if (price >= 10000000) {
      return '₹${(price / 10000000).toStringAsFixed(2)} Cr';
    }
    if (price >= 100000) return '₹${(price / 100000).toStringAsFixed(1)} L';
    return '₹${price.toStringAsFixed(0)}';
  }
}

// ──────────────────────────────────────────────
// Recommended Project Card
// ──────────────────────────────────────────────

class _RecommendedCard extends StatelessWidget {
  final ListingEntity listing;
  final VoidCallback onTap;

  const _RecommendedCard({required this.listing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 170,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderGray),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(18)),
                  child: listing.imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: listing.imageUrl,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _imagePlaceholder(110),
                          errorWidget: (_, __, ___) => _imagePlaceholder(110),
                        )
                      : _imagePlaceholder(110),
                ),
                if (listing.isBoosted)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                          color: AppColors.mintGreen,
                          borderRadius: BorderRadius.circular(6)),
                      child: const Text('HOT',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${listing.locality}, ${listing.city}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.secondaryGrayText),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDarkText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatPrice(listing.price),
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepRoyalPurple),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    if (price >= 10000000) {
      return '₹${(price / 10000000).toStringAsFixed(2)} Cr';
    }
    if (price >= 100000) return '₹${(price / 100000).toStringAsFixed(1)} L';
    return '₹${price.toStringAsFixed(0)}';
  }
}
