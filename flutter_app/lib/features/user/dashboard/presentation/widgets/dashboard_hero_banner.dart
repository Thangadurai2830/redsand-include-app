import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../shared/profile/domain/entities/user_profile.dart';
import '../../../../user/home/presentation/bloc/home_bloc.dart';
import '../../../../user/home/presentation/bloc/home_event.dart';
import '../../../../user/home/presentation/bloc/home_state.dart';

class DashboardHeroBanner extends StatefulWidget {
  final UserProfile? profile;
  final bool isGuest;
  final String listingFor;
  final void Function(String query, String listingFor) onSearch;
  final void Function(String listingFor) onListingForChanged;

  const DashboardHeroBanner({
    super.key,
    required this.profile,
    required this.listingFor,
    required this.onSearch,
    required this.onListingForChanged,
    this.isGuest = false,
  });

  @override
  State<DashboardHeroBanner> createState() => _DashboardHeroBannerState();
}

class _DashboardHeroBannerState extends State<DashboardHeroBanner> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) setState(() => _showSuggestions = false);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _onChanged(String value) {
    setState(() => _showSuggestions = value.trim().isNotEmpty);
    context.read<HomeBloc>().add(SearchQueryChanged(value.trim()));
  }

  void _submitSearch() {
    final q = _controller.text.trim();
    if (q.isNotEmpty) {
      _focusNode.unfocus();
      setState(() => _showSuggestions = false);
      widget.onSearch(q, widget.listingFor);
      _controller.clear();
    }
  }

  void _pickSuggestion(String text) {
    _focusNode.unfocus();
    setState(() => _showSuggestions = false);
    widget.onSearch(text, widget.listingFor);
    _controller.clear();
    context.read<HomeBloc>().add(const ClearSearch());
  }

  @override
  Widget build(BuildContext context) {
    final rawName = widget.profile?.fullName.trim() ?? '';
    final firstName = widget.isGuest
        ? 'Guest'
        : rawName.isNotEmpty
            ? rawName.split(' ').first
            : 'there';

    return Container(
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
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Greeting row
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$_greeting, $firstName 👋',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Find your perfect home today',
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
                      child: rawName.isNotEmpty && !widget.isGuest
                          ? Center(
                              child: Text(
                                rawName[0].toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            )
                          : const Icon(Icons.person_outline_rounded,
                              color: Colors.white, size: 26),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Filter tabs
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  padding: const EdgeInsets.all(3),
                  child: Row(
                    children: [
                      _Tab(
                        icon: Icons.shopping_bag_outlined,
                        label: 'Buy',
                        selected: widget.listingFor == 'buy',
                        onTap: () => widget.onListingForChanged('buy'),
                      ),
                      _Tab(
                        icon: Icons.home_work_outlined,
                        label: 'Rent',
                        selected: widget.listingFor == 'rent',
                        onTap: () => widget.onListingForChanged('rent'),
                      ),
                      _Tab(
                        icon: Icons.group_outlined,
                        label: 'Co-living',
                        selected: widget.listingFor == 'pg',
                        onTap: () => widget.onListingForChanged('pg'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Search bar + suggestions
                BlocBuilder<HomeBloc, HomeState>(
                  buildWhen: (prev, curr) =>
                      curr is HomeSearchSuggestionsLoaded ||
                      prev is HomeSearchSuggestionsLoaded,
                  builder: (context, state) {
                    final suggestions = (_showSuggestions &&
                            state is HomeSearchSuggestionsLoaded)
                        ? state.suggestions
                        : const [];

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.18),
                                blurRadius: 20,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              const Icon(Icons.search_rounded,
                                  color: AppColors.mainPurple, size: 22),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _controller,
                                  focusNode: _focusNode,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Search city, project, locality…',
                                    hintStyle: TextStyle(
                                      color: AppColors.secondaryGrayText,
                                      fontSize: 13,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding:
                                        EdgeInsets.symmetric(vertical: 15),
                                  ),
                                  textInputAction: TextInputAction.search,
                                  onChanged: _onChanged,
                                  onSubmitted: (_) => _submitSearch(),
                                ),
                              ),
                              GestureDetector(
                                onTap: _submitSearch,
                                child: Container(
                                  margin: const EdgeInsets.all(5),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 12),
                                  decoration: BoxDecoration(
                                    gradient: AppColors.ctaGradient,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Text(
                                    'Search',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (suggestions.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.10),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: suggestions.length,
                              separatorBuilder: (_, __) => const Divider(
                                height: 1,
                                indent: 44,
                                endIndent: 16,
                              ),
                              itemBuilder: (_, i) {
                                final s = suggestions[i];
                                return ListTile(
                                  dense: true,
                                  leading: const Icon(
                                    Icons.location_on_outlined,
                                    size: 18,
                                    color: AppColors.secondaryGrayText,
                                  ),
                                  title: Text(
                                    s.text,
                                    style: const TextStyle(
                                      color: AppColors.primaryDarkText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  onTap: () => _pickSuggestion(s.text),
                                );
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Tab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected
                    ? AppColors.deepRoyalPurple
                    : Colors.white.withOpacity(0.8),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? AppColors.deepRoyalPurple
                      : Colors.white.withOpacity(0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
