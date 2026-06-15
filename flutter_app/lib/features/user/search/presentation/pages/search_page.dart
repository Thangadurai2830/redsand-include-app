import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../../../home/domain/entities/search_suggestion_entity.dart';
import '../../../home/presentation/bloc/home_bloc.dart';
import '../../../home/presentation/bloc/home_event.dart';
import '../../../home/presentation/bloc/home_state.dart';
import '../../../property_details/presentation/pages/property_details_page.dart';
import '../../../search_result/presentation/pages/search_result_page.dart';
import '../../../../shared/filter/domain/entities/filter_entity.dart';
import '../../../shared/presentation/widgets/user_bottom_nav_bar.dart';

class SearchPage extends StatelessWidget {
  final bool isGuest;
  // Optional: pre-select the chip matching this listingFor ('buy','rent','pg').
  final String? initialListingFor;

  const SearchPage({super.key, this.isGuest = false, this.initialListingFor});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<HomeBloc>(),
      child: _SearchView(isGuest: isGuest, initialListingFor: initialListingFor),
    );
  }
}

class _SearchView extends StatefulWidget {
  final bool isGuest;
  final String? initialListingFor;

  const _SearchView({this.isGuest = false, this.initialListingFor});

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  late String _activeFilter;

  String _chipFromListingFor(String? listingFor) {
    switch (listingFor) {
      case 'buy':
        return 'Buy';
      case 'pg':
        return 'PG / Co-living';
      case 'rent':
        return 'Rent';
      default:
        return 'All';
    }
  }

  static const _filterChips = [
    'All',
    'Buy',
    'Rent',
    'New Launch',
    'PG / Co-living',
    'Commercial',
    'Plot / Land',
    'Investments',
  ];

  static const _recentSearches = <String>[];

  @override
  void initState() {
    super.initState();
    _activeFilter = _chipFromListingFor(widget.initialListingFor);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _search(String query) {
    if (query.trim().isEmpty) return;
    _focusNode.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SearchResultPage(
          query: query.trim(),
          initialFilter: FilterEntity(
            listingFor: _listingForFromChip(_activeFilter),
            propertyType: _propertyTypeFor(_activeFilter),
          ),
        ),
      ),
    );
  }

  void _browseByType({
    required String label,
    required String? propertyType,
    required String? listingFor,
  }) {
    _focusNode.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SearchResultPage(
          query: '',
          initialFilter: FilterEntity(
            listingFor: listingFor ?? 'rent',
            propertyType: propertyType,
          ),
        ),
      ),
    );
  }

  String _listingForFromChip(String chip) {
    switch (chip) {
      case 'Rent':
        return 'rent';
      case 'Buy':
        return 'buy';
      case 'PG / Co-living':
        return 'pg';
      default:
        return 'rent';
    }
  }

  String? _propertyTypeFor(String chip) {
    switch (chip) {
      case 'Commercial':
        return 'commercial';
      case 'Plot / Land':
        return 'plot';
      default:
        return null;
    }
  }

  void _openProperty(ListingEntity listing) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PropertyDetailsPage(listing: listing)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      bottomNavigationBar: UserBottomNavBar(
          currentTab: UserNavTab.search, isGuest: widget.isGuest),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SearchHeader(
              controller: _searchController,
              focusNode: _focusNode,
              onSearch: _search,
              onChanged: (q) =>
                  context.read<HomeBloc>().add(SearchQueryChanged(q)),
              onClear: () {
                _searchController.clear();
                context.read<HomeBloc>().add(const ClearSearch());
              },
            ),
            _FilterChipsRow(
              chips: _filterChips,
              selected: _activeFilter,
              onSelect: (chip) => setState(() => _activeFilter = chip),
            ),
            Expanded(
              child: BlocBuilder<HomeBloc, HomeState>(
                builder: (context, state) {
                  if (state is HomeSearchSuggestionsLoaded) {
                    return _SuggestionsList(
                      suggestions: state.suggestions,
                      onTap: (s) {
                        _searchController.text = s.text;
                        _search(s.text);
                      },
                    );
                  }
                  return _IdleBody(
                    recentSearches: _recentSearches,
                    onRecentTap: (q) {
                      _searchController.text = q;
                      _search(q);
                    },
                    onPropertyTap: _openProperty,
                    onBrowseByType: _browseByType,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Search header bar ──────────────────────────────────────────────────────

class _SearchHeader extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchHeader({
    required this.controller,
    required this.focusNode,
    required this.onSearch,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.lightGrayBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: AppColors.primaryDarkText, size: 18),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.lightGrayBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderGray),
              ),
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                textInputAction: TextInputAction.search,
                onSubmitted: onSearch,
                onChanged: onChanged,
                style: const TextStyle(
                  color: AppColors.primaryDarkText,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'Search city, locality, project...',
                  hintStyle: const TextStyle(
                    color: AppColors.secondaryGrayText,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.mainPurple, size: 20),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (_, value, __) => value.text.isNotEmpty
                        ? GestureDetector(
                            onTap: onClear,
                            child: const Icon(Icons.close_rounded,
                                color: AppColors.secondaryGrayText, size: 18),
                          )
                        : const SizedBox.shrink(),
                  ),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Filter chips row ───────────────────────────────────────────────────────

class _FilterChipsRow extends StatelessWidget {
  final List<String> chips;
  final String selected;
  final ValueChanged<String> onSelect;

  const _FilterChipsRow({
    required this.chips,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: chips.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final chip = chips[i];
            final isSelected = chip == selected;
            return GestureDetector(
              onTap: () => onSelect(chip),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color:
                      isSelected ? AppColors.mainPurple : AppColors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.mainPurple
                        : AppColors.borderGray,
                  ),
                ),
                child: Text(
                  chip,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? AppColors.white
                        : AppColors.primaryDarkText,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ── Suggestions list ───────────────────────────────────────────────────────

class _SuggestionsList extends StatelessWidget {
  final List<SearchSuggestionEntity> suggestions;
  final ValueChanged<SearchSuggestionEntity> onTap;

  const _SuggestionsList({required this.suggestions, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: suggestions.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, indent: 56, color: AppColors.borderGray),
      itemBuilder: (_, i) {
        final s = suggestions[i];
        final icon = s.type == 'city'
            ? Icons.pin_drop_rounded
            : s.type == 'locality'
                ? Icons.pin_drop_rounded
                : Icons.apartment_rounded;
        return ListTile(
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.veryLightPurpleBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.mainPurple, size: 18),
          ),
          title: Text(
            s.text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.primaryDarkText,
            ),
          ),
          subtitle: Text(
            s.type[0].toUpperCase() + s.type.substring(1),
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.secondaryGrayText,
            ),
          ),
          trailing: const Icon(Icons.north_west_rounded,
              size: 16, color: AppColors.secondaryGrayText),
          onTap: () => onTap(s),
        );
      },
    );
  }
}

// ── Idle body (recent searches + browse by type) ───────────────────────────

class _IdleBody extends StatelessWidget {
  final List<String> recentSearches;
  final ValueChanged<String> onRecentTap;
  final ValueChanged<ListingEntity> onPropertyTap;
  final void Function({
    required String label,
    required String? propertyType,
    required String? listingFor,
  }) onBrowseByType;

  const _IdleBody({
    required this.recentSearches,
    required this.onRecentTap,
    required this.onPropertyTap,
    required this.onBrowseByType,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: [
        // ── Recent searches ──
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Searches',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDarkText,
              ),
            ),
            GestureDetector(
              onTap: () {},
              child: const Text(
                'Clear all',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.mainPurple,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: recentSearches
              .map((q) => GestureDetector(
                    onTap: () => onRecentTap(q),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.borderGray),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.history_rounded,
                              size: 14,
                              color: AppColors.secondaryGrayText),
                          const SizedBox(width: 6),
                          Text(
                            q,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryDarkText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ))
              .toList(),
        ),

        const SizedBox(height: 28),

        // ── Browse by type ──
        const Text(
          'Browse by Type',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDarkText,
          ),
        ),
        const SizedBox(height: 12),
        _PropertyTypeGrid(onBrowseByType: onBrowseByType),
      ],
    );
  }
}

// ── Property type browse grid ──────────────────────────────────────────────

typedef _BrowseByTypeFn = void Function({
  required String label,
  required String? propertyType,
  required String? listingFor,
});

class _PropertyTypeGrid extends StatelessWidget {
  final _BrowseByTypeFn onBrowseByType;

  const _PropertyTypeGrid({required this.onBrowseByType});

  static const _types = [
    (
      label: 'Apartments / BHK',
      icon: Icons.apartment_rounded,
      color: AppColors.mainPurple,
      bg: AppColors.veryLightPurpleBg,
      propertyType: 'apartment',
      listingFor: 'rent',
    ),
    (
      label: 'Independent Villa',
      icon: Icons.villa_rounded,
      color: AppColors.cyanBlue,
      bg: AppColors.softSkyBlue,
      propertyType: 'villa',
      listingFor: 'buy',
    ),
    (
      label: 'Independent House',
      icon: Icons.home_rounded,
      color: Color(0xFF8B5CF6),
      bg: Color(0xFFF3F0FF),
      propertyType: 'house',
      listingFor: 'buy',
    ),
    (
      label: 'Plot / Land',
      icon: Icons.landscape_rounded,
      color: Color(0xFFEA580C),
      bg: Color(0xFFFFF1E6),
      propertyType: 'plot',
      listingFor: 'buy',
    ),
    (
      label: 'Commercial',
      icon: Icons.store_rounded,
      color: AppColors.mintGreen,
      bg: AppColors.lightMint,
      propertyType: 'commercial',
      listingFor: 'rent',
    ),
    (
      label: 'PG / Co-living',
      icon: Icons.bed_rounded,
      color: Color(0xFFD94F6C),
      bg: Color(0xFFFFECF0),
      propertyType: 'pg',
      listingFor: 'pg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.05,
      children: _types.map((t) {
        return _TypeCard(
          label: t.label,
          icon: t.icon,
          color: t.color,
          bg: t.bg,
          onTap: () => onBrowseByType(
            label: t.label,
            propertyType: t.propertyType,
            listingFor: t.listingFor,
          ),
        );
      }).toList(),
    );
  }
}

class _TypeCard extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _TypeCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  State<_TypeCard> createState() => _TypeCardState();
}

class _TypeCardState extends State<_TypeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.0,
      upperBound: 0.04,
    );
    _scale = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderGray),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: widget.bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(widget.icon, color: widget.color, size: 24),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDarkText,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
