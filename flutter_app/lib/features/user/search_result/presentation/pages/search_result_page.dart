import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/di/injection_container.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../shared/presentation/widgets/user_bottom_nav_bar.dart';
import '../../../../shared/filter/domain/entities/filter_entity.dart';
import '../../../../shared/filter/presentation/pages/filter_page.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../../../property_details/presentation/pages/property_details_page.dart';
import '../../../saved_searches/presentation/bloc/saved_searches_bloc.dart';
import '../../../saved_searches/presentation/bloc/saved_searches_event.dart';
import '../../../saved_searches/presentation/bloc/saved_searches_state.dart';
import '../../../saved_searches/presentation/widgets/saved_search_save_sheet.dart';
import '../../../search/domain/entities/search_query.dart';
import '../../../search/domain/usecases/get_map_listings.dart';
import '../../presentation/bloc/search_result_bloc.dart';
import '../../presentation/bloc/search_result_event.dart';
import '../../presentation/bloc/search_result_state.dart';
import '../../../map/presentation/pages/map_page.dart';

class SearchResultPage extends StatelessWidget {
  final String query;
  final FilterEntity initialFilter;

  const SearchResultPage({
    super.key,
    required this.query,
    required this.initialFilter,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<SearchResultBloc>()
            ..add(SearchResultLoad(query: query, filter: initialFilter)),
        ),
        BlocProvider(create: (_) => sl<SavedSearchesBloc>()),
      ],
      child: _SearchResultView(query: query, initialFilter: initialFilter),
    );
  }
}

class _SearchResultView extends StatefulWidget {
  final String query;
  final FilterEntity initialFilter;

  const _SearchResultView({
    required this.query,
    required this.initialFilter,
  });

  @override
  State<_SearchResultView> createState() => _SearchResultViewState();
}

class _SearchResultViewState extends State<_SearchResultView> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 300) {
      context.read<SearchResultBloc>().add(const SearchResultLoadMore());
    }
  }

  String get query => widget.query;
  FilterEntity get initialFilter => widget.initialFilter;

  @override
  Widget build(BuildContext context) {
    return BlocListener<SavedSearchesBloc, SavedSearchesState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        if (state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message!),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
          context
              .read<SavedSearchesBloc>()
              .add(const SavedSearchesClearMessageRequested());
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.lightGrayBg,
        appBar: _buildAppBar(context),
        bottomNavigationBar:
            const UserBottomNavBar(currentTab: UserNavTab.home),
        body: SafeArea(
          top: false,
          child: BlocBuilder<SearchResultBloc, SearchResultState>(
            builder: (context, state) {
              if (state is SearchResultLoading) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.mainPurple),
                );
              }
              if (state is SearchResultError) {
                return _ErrorView(message: state.message);
              }
              if (state is SearchResultLoaded) {
                return _LoadedView(
                  state: state,
                  scrollController: _scrollController,
                  onOpenFilter: (filter) => _openFilter(context, filter),
                  onOpenMap: () => _openMap(context),
                  onSaveSearch: () => _openSaveSheet(context),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      shadowColor: AppColors.borderGray,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: AppColors.primaryDarkText, size: 20),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            query.isEmpty ? 'Search Results' : query,
            style: const TextStyle(
              color: AppColors.primaryDarkText,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          BlocBuilder<SearchResultBloc, SearchResultState>(
            builder: (context, state) {
              if (state is SearchResultLoaded) {
                return Text(
                  '${state.total} properties found',
                  style: const TextStyle(
                    color: AppColors.secondaryGrayText,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      actions: [
        BlocBuilder<SearchResultBloc, SearchResultState>(
          builder: (context, state) {
            if (state is! SearchResultLoaded) return const SizedBox.shrink();
            return Row(
              children: [
                _AppBarIconBtn(
                  icon: Icons.tune_rounded,
                  badge: state.filter.hasActiveFilters,
                  onTap: () => _openFilter(context, state.filter),
                ),
                _AppBarIconBtn(
                  icon: Icons.map_rounded,
                  onTap: () => _openMap(context),
                ),
                const SizedBox(width: 4),
              ],
            );
          },
        ),
      ],
    );
  }

  void _openFilter(BuildContext context, FilterEntity filter) async {
    final result = await Navigator.of(context).push<FilterEntity>(
      MaterialPageRoute(
        builder: (_) => FilterPage(initialFilter: filter),
        fullscreenDialog: true,
      ),
    );
    if (result != null && context.mounted) {
      context.read<SearchResultBloc>().add(SearchResultFilterChanged(result));
    }
  }

  Future<void> _openMap(BuildContext context) async {
    final state = context.read<SearchResultBloc>().state;
    if (state is! SearchResultLoaded) return;

    final getMapListings = sl<GetMapListingsUseCase>();
    final result = await getMapListings(SearchQuery(
      query: state.query,
      filter: state.filter,
    ));

    if (!context.mounted) return;

    final mapListings = result.fold(
      (_) => state.sorted,
      (mapItems) => mapItems
          .map((m) => ListingEntity(
                id: m.id,
                title: m.title,
                locality: m.locality,
                city: m.city,
                price: m.price,
                type: '',
                listingFor: m.listingFor,
                imageUrl: m.imageUrl,
                isPremium: false,
                isBoosted: false,
                bedrooms: 0,
                areaSqft: 0,
                latitude: m.latitude,
                longitude: m.longitude,
                amenities: const [],
              ))
          .toList(),
    );

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MapPage(listings: mapListings)),
    );
  }

  void _openSaveSheet(BuildContext context) {
    final currentState = context.read<SearchResultBloc>().state;
    final currentFilter = currentState is SearchResultLoaded
        ? currentState.filter
        : initialFilter;
    final savedSearchesBloc = context.read<SavedSearchesBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: savedSearchesBloc,
        child: SavedSearchSaveSheet(
          query: query,
          filter: currentFilter,
        ),
      ),
    );
  }
}

class _AppBarIconBtn extends StatelessWidget {
  final IconData icon;
  final bool badge;
  final VoidCallback onTap;

  const _AppBarIconBtn({
    required this.icon,
    required this.onTap,
    this.badge = false,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, color: AppColors.primaryDarkText, size: 22),
          if (badge)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.mainPurple,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LoadedView extends StatelessWidget {
  final SearchResultLoaded state;
  final ScrollController scrollController;
  final ValueChanged<FilterEntity> onOpenFilter;
  final VoidCallback onOpenMap;
  final VoidCallback onSaveSearch;

  const _LoadedView({
    required this.state,
    required this.scrollController,
    required this.onOpenFilter,
    required this.onOpenMap,
    required this.onSaveSearch,
  });

  @override
  Widget build(BuildContext context) {
    final listings = state.sorted;

    return CustomScrollView(
      controller: scrollController,
      slivers: [
        // Quick-action strip
        SliverToBoxAdapter(
          child: _QuickActionStrip(
            filter: state.filter,
            onOpenFilter: () => onOpenFilter(state.filter),
            onSaveSearch: onSaveSearch,
            onOpenMap: onOpenMap,
          ),
        ),

        // Active filter chips
        if (state.filter.hasActiveFilters) ...[
          const SliverToBoxAdapter(child: SizedBox(height: 4)),
          SliverToBoxAdapter(
            child: _ActiveFilterChips(filter: state.filter),
          ),
        ],

        // Sort + count bar
        SliverPersistentHeader(
          pinned: true,
          delegate: _SortBarDelegate(currentSort: state.filter.sortBy),
        ),

        if (listings.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _EmptyView(
              onOpenFilter: () => onOpenFilter(state.filter),
              onSaveSearch: onSaveSearch,
              onOpenMap: onOpenMap,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _PropertyCard(
                  listing: listings[index],
                  isSaved: state.savedIds.contains(listings[index].id),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          PropertyDetailsPage(listing: listings[index]),
                    ),
                  ),
                ),
                childCount: listings.length,
              ),
            ),
          ),

        if (state.isLoadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.mainPurple),
              ),
            ),
          )
        else if (state.hasMore)
          const SliverToBoxAdapter(child: SizedBox(height: 24))
        else if (listings.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 32,
                    height: 1,
                    color: AppColors.borderGray,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'All ${state.total} properties shown',
                    style: const TextStyle(
                      color: AppColors.secondaryGrayText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 32,
                    height: 1,
                    color: AppColors.borderGray,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _QuickActionStrip extends StatelessWidget {
  final FilterEntity filter;
  final VoidCallback onOpenFilter;
  final VoidCallback onSaveSearch;
  final VoidCallback onOpenMap;

  const _QuickActionStrip({
    required this.filter,
    required this.onOpenFilter,
    required this.onSaveSearch,
    required this.onOpenMap,
  });

  @override
  Widget build(BuildContext context) {
    final listingLabel = filter.listingFor == 'buy'
        ? 'Buy'
        : filter.listingFor == 'pg'
            ? 'PG'
            : 'Rent';

    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // listing-for badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.veryLightPurpleBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.lightLavender),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.home_work_outlined,
                    size: 12, color: AppColors.mainPurple),
                const SizedBox(width: 5),
                Text(
                  listingLabel,
                  style: const TextStyle(
                    color: AppColors.mainPurple,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // 3 equal action buttons
          Row(
            children: [
              Expanded(
                child: _ActionBtn(
                  icon: Icons.tune_rounded,
                  label: 'Filters',
                  sublabel: filter.hasActiveFilters ? 'Active' : 'Refine',
                  color: AppColors.mainPurple,
                  bg: AppColors.veryLightPurpleBg,
                  hasDot: filter.hasActiveFilters,
                  onTap: onOpenFilter,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionBtn(
                  icon: Icons.notifications_active_outlined,
                  label: 'Save Search',
                  sublabel: 'Get alerts',
                  color: AppColors.mintGreen,
                  bg: AppColors.lightMint,
                  onTap: onSaveSearch,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionBtn(
                  icon: Icons.map_rounded,
                  label: 'Map View',
                  sublabel: 'See on map',
                  color: AppColors.cyanBlue,
                  bg: AppColors.softSkyBlue,
                  onTap: onOpenMap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final Color color;
  final Color bg;
  final bool hasDot;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.color,
    required this.bg,
    required this.onTap,
    this.hasDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.30),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 22, color: Colors.white),
                if (hasDot)
                  Positioned(
                    top: -2,
                    right: -4,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              sublabel,
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortBarDelegate extends SliverPersistentHeaderDelegate {
  final String currentSort;
  const _SortBarDelegate({required this.currentSort});

  @override
  double get minExtent => 44;
  @override
  double get maxExtent => 44;

  String get _label {
    switch (currentSort) {
      case 'price_asc':
        return 'Price: Low to High';
      case 'price_desc':
        return 'Price: High to Low';
      default:
        return 'Newest First';
    }
  }

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      height: 44,
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Icon(Icons.sort_rounded,
              size: 16, color: AppColors.secondaryGrayText),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => _showSortSheet(context),
            child: Row(
              children: [
                Text(
                  _label,
                  style: const TextStyle(
                    color: AppColors.mainPurple,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    size: 16, color: AppColors.mainPurple),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSortSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        const options = [
          ('newest', 'Newest First', Icons.schedule_rounded),
          ('price_asc', 'Price: Low to High', Icons.arrow_upward_rounded),
          ('price_desc', 'Price: High to Low', Icons.arrow_downward_rounded),
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Sort By',
                    style: TextStyle(
                      color: AppColors.primaryDarkText,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.of(sheetCtx).pop(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.lightGrayBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded,
                          size: 18, color: AppColors.secondaryGrayText),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...options.map((opt) {
                final isSelected = currentSort == opt.$1;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.veryLightPurpleBg
                          : AppColors.lightGrayBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      opt.$3,
                      size: 18,
                      color: isSelected
                          ? AppColors.mainPurple
                          : AppColors.secondaryGrayText,
                    ),
                  ),
                  title: Text(
                    opt.$2,
                    style: TextStyle(
                      color: isSelected
                          ? AppColors.mainPurple
                          : AppColors.primaryDarkText,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                      fontSize: 14,
                    ),
                  ),
                  trailing: isSelected
                      ? Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            color: AppColors.mainPurple,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check_rounded,
                              size: 13, color: Colors.white),
                        )
                      : null,
                  onTap: () {
                    context
                        .read<SearchResultBloc>()
                        .add(SearchResultSortChanged(opt.$1));
                    Navigator.of(sheetCtx).pop();
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  bool shouldRebuild(_SortBarDelegate old) => old.currentSort != currentSort;
}

class _ActiveFilterChips extends StatelessWidget {
  final FilterEntity filter;

  const _ActiveFilterChips({required this.filter});

  @override
  Widget build(BuildContext context) {
    final chips = <String>[
      if (filter.propertyType != null) filter.propertyType!.toUpperCase(),
      if (filter.furnishing != null)
        filter.furnishing!.replaceAll('_', ' ').toUpperCase(),
      if (filter.city != null && filter.city!.trim().isNotEmpty)
        filter.city!.trim(),
      if (filter.locality != null && filter.locality!.trim().isNotEmpty)
        filter.locality!.trim(),
      if (filter.minBedrooms != null) '${filter.minBedrooms} BHK',
      if (filter.minPrice != null || filter.maxPrice != null)
        _priceLabel(filter.minPrice, filter.maxPrice),
      if (filter.minAreaSqft != null) '${filter.minAreaSqft!.toInt()} sqft+',
      ...filter.amenities.take(3),
    ];

    if (chips.isEmpty) return const SizedBox.shrink();

    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 34,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: chips.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (_, index) => Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.veryLightPurpleBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.lightLavender),
            ),
            child: Text(
              chips[index],
              style: const TextStyle(
                color: AppColors.mainPurple,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _priceLabel(double? min, double? max) {
    String format(double value) {
      if (value >= 10000000) {
        return '₹${(value / 10000000).toStringAsFixed(1)} Cr';
      }
      if (value >= 100000) return '₹${(value / 100000).toStringAsFixed(0)} L';
      return '₹${value.toInt()}';
    }

    if (min != null && max != null) return '${format(min)} – ${format(max)}';
    if (min != null) return '${format(min)}+';
    return 'Up to ${format(max!)}';
  }
}

class _PropertyCard extends StatelessWidget {
  final ListingEntity listing;
  final bool isSaved;
  final VoidCallback onTap;

  const _PropertyCard({
    required this.listing,
    required this.isSaved,
    required this.onTap,
  });

  String _formatPrice() {
    if (listing.listingFor == 'rent') {
      if (listing.price >= 100000) {
        return '₹${(listing.price / 1000).toStringAsFixed(0)}K/mo';
      }
      return '₹${listing.price.toInt()}/mo';
    }
    if (listing.price >= 10000000) {
      return '₹${(listing.price / 10000000).toStringAsFixed(1)} Cr';
    }
    if (listing.price >= 100000) {
      return '₹${(listing.price / 100000).toStringAsFixed(0)} L';
    }
    return '₹${listing.price.toInt()}';
  }

  String get _typeLabel {
    switch (listing.type) {
      case 'pg':
        return 'PG / Hostel';
      case 'commercial':
        return 'Commercial';
      case 'villa':
        return 'Villa';
      default:
        return 'Apartment';
    }
  }

  Color get _typeColor {
    switch (listing.type) {
      case 'pg':
        return AppColors.mintGreen;
      case 'commercial':
        return AppColors.cyanBlue;
      case 'villa':
        return const Color(0xFFE05F8A);
      default:
        return AppColors.mainPurple;
    }
  }

  Color get _typeBg {
    switch (listing.type) {
      case 'pg':
        return AppColors.lightMint;
      case 'commercial':
        return AppColors.softSkyBlue;
      case 'villa':
        return const Color(0xFFFFEBF3);
      default:
        return AppColors.veryLightPurpleBg;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImage(),
            _buildDetails(),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: listing.imageUrl.isNotEmpty
              ? Image.network(
                  listing.imageUrl,
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _placeholderImage(),
                )
              : _placeholderImage(),
        ),
        // gradient overlay for readability
        Positioned.fill(
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.28),
                  ],
                  stops: const [0.55, 1.0],
                ),
              ),
            ),
          ),
        ),
        // badges top-left
        Positioned(
          top: 12,
          left: 12,
          child: Wrap(
            spacing: 6,
            children: [
              if (listing.isPremium) const _Badge(label: '★ Premium', isPremium: true),
              if (listing.isBoosted) const _Badge(label: 'Boosted', isPremium: false),
            ],
          ),
        ),
        // price bottom-left
        Positioned(
          bottom: 10,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.mainPurple,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _formatPrice(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
        // save button top-right
        Positioned(
          top: 10,
          right: 10,
          child: _SaveButton(listingId: listing.id, isSaved: isSaved),
        ),
      ],
    );
  }

  Widget _placeholderImage() {
    return Container(
      height: 190,
      width: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: const Icon(Icons.home_rounded, size: 64, color: Colors.white24),
    );
  }

  Widget _buildDetails() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            listing.title,
            style: const TextStyle(
              color: AppColors.primaryDarkText,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.pin_drop_rounded,
                  size: 13, color: AppColors.secondaryGrayText),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  '${listing.locality}, ${listing.city}',
                  style: const TextStyle(
                    color: AppColors.secondaryGrayText,
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _InfoChip(
                label: _typeLabel,
                bgColor: _typeBg,
                textColor: _typeColor,
              ),
              if (listing.bedrooms > 0) ...[
                const SizedBox(width: 6),
                _InfoChip(
                  icon: Icons.bed_outlined,
                  label: '${listing.bedrooms} BHK',
                  bgColor: AppColors.softSkyBlue,
                  textColor: AppColors.cyanBlue,
                ),
              ],
              if (listing.areaSqft > 0) ...[
                const SizedBox(width: 6),
                _InfoChip(
                  icon: Icons.square_foot_outlined,
                  label: '${listing.areaSqft.toInt()} sqft',
                  bgColor: AppColors.lightMint,
                  textColor: AppColors.mintGreen,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  final String listingId;
  final bool isSaved;

  const _SaveButton({required this.listingId, required this.isSaved});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context
          .read<SearchResultBloc>()
          .add(SearchResultToggleSaved(listingId)),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isSaved
              ? AppColors.mainPurple
              : AppColors.white.withOpacity(0.92),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 8,
            ),
          ],
        ),
        child: Icon(
          isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          size: 18,
          color: isSaved ? Colors.white : AppColors.secondaryGrayText,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final bool isPremium;

  const _Badge({required this.label, required this.isPremium});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isPremium
            ? AppColors.mainPurple
            : AppColors.mintGreen.withOpacity(0.9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color bgColor;
  final Color textColor;

  const _InfoChip({
    this.icon,
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final VoidCallback onOpenFilter;
  final VoidCallback onSaveSearch;
  final VoidCallback onOpenMap;

  const _EmptyView({
    required this.onOpenFilter,
    required this.onSaveSearch,
    required this.onOpenMap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.veryLightPurpleBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search_off_rounded,
                  size: 48, color: AppColors.mainPurple),
            ),
            const SizedBox(height: 20),
            const Text(
              'No properties found',
              style: TextStyle(
                color: AppColors.primaryDarkText,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try adjusting your filters or search\nwith a different keyword.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondaryGrayText,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _EmptyBtn(
                  label: 'Adjust Filters',
                  icon: Icons.tune_rounded,
                  isPrimary: true,
                  onTap: onOpenFilter,
                ),
                const SizedBox(width: 10),
                _EmptyBtn(
                  label: 'Map View',
                  icon: Icons.map_outlined,
                  isPrimary: false,
                  onTap: onOpenMap,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _EmptyBtn({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isPrimary ? AppColors.mainPurple : AppColors.lightGrayBg,
          borderRadius: BorderRadius.circular(14),
          border: isPrimary
              ? null
              : Border.all(color: AppColors.borderGray),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 16,
                color: isPrimary
                    ? Colors.white
                    : AppColors.primaryDarkText),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: isPrimary ? Colors.white : AppColors.primaryDarkText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.lightGrayBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded,
                  size: 40, color: AppColors.secondaryGrayText),
            ),
            const SizedBox(height: 18),
            const Text(
              'Something went wrong',
              style: TextStyle(
                color: AppColors.primaryDarkText,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.secondaryGrayText,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.mainPurple,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Go Back',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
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
