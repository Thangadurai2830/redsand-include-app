import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/listing_status.dart';
import '../bloc/listings_bloc.dart';
import 'listing_detail_page.dart';
import 'create_edit_listing_page.dart';

class BrowseListingsPage extends StatefulWidget {
  const BrowseListingsPage({super.key});

  @override
  State<BrowseListingsPage> createState() => _BrowseListingsPageState();
}

class _BrowseListingsPageState extends State<BrowseListingsPage> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<ListingsBloc>().add(const ListingsLoaded());
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      context.read<ListingsBloc>().add(const ListingsNextPageFetched());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ListingsBloc, ListingsState>(
      listenWhen: (prev, curr) =>
          prev.message != curr.message && curr.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(state.message!)),
        );
        context.read<ListingsBloc>().add(const ListingsMessageCleared());
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          appBar: AppBar(
            backgroundColor: AppColors.deepRoyalPurple,
            foregroundColor: Colors.white,
            title: const Text('Browse Listings',
                style: TextStyle(fontWeight: FontWeight.w700)),
            actions: [
              IconButton(
                tooltip: 'New listing',
                icon: const Icon(Icons.add_rounded),
                onPressed: () => _openCreate(context),
              ),
            ],
          ),
          body: Column(
            children: [
              _SearchBar(controller: _searchCtrl),
              _FilterRow(state: state),
              Expanded(
                child: _Body(state: state, scrollCtrl: _scrollCtrl),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openCreate(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: context.read<ListingsBloc>(),
        child: const CreateEditListingPage(),
      ),
    ));
  }
}

// ─── Search Bar ───────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;

  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        controller: controller,
        onChanged: (v) => context
            .read<ListingsBloc>()
            .add(ListingsQueryChanged(v.trim())),
        decoration: InputDecoration(
          hintText: 'Search by title, city…',
          prefixIcon: const Icon(Icons.search_rounded,
              color: AppColors.secondaryGrayText),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded,
                      color: AppColors.secondaryGrayText),
                  onPressed: () {
                    controller.clear();
                    context
                        .read<ListingsBloc>()
                        .add(const ListingsQueryChanged(''));
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderGray),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderGray),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.mainPurple, width: 1.5),
          ),
        ),
      ),
    );
  }
}

// ─── Filter Row ───────────────────────────────────────────────────────────────

class _FilterRow extends StatelessWidget {
  final ListingsState state;

  const _FilterRow({required this.state});

  @override
  Widget build(BuildContext context) {
    final forOptions = [null, 'rent', 'buy'];
    final typeOptions = [null, 'apartment', 'villa', 'pg', 'commercial'];

    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        children: [
          ...forOptions.map((opt) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _FilterChip(
                  label: opt == null ? 'All' : _capitalize(opt),
                  selected: state.filterListingFor == opt,
                  onTap: () => context.read<ListingsBloc>().add(
                        ListingsFilterChanged(
                          listingFor: opt,
                          type: state.filterType,
                          city: state.filterCity,
                        ),
                      ),
                ),
              )),
          const _Divider(),
          ...typeOptions.where((o) => o != null).map((opt) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _FilterChip(
                  label: _capitalize(opt!),
                  selected: state.filterType == opt,
                  onTap: () => context.read<ListingsBloc>().add(
                        ListingsFilterChanged(
                          listingFor: state.filterListingFor,
                          type: state.filterType == opt ? null : opt,
                          city: state.filterCity,
                        ),
                      ),
                ),
              )),
        ],
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.mainPurple : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: selected ? AppColors.mainPurple : AppColors.borderGray),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.primaryDarkText,
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      color: AppColors.borderGray,
    );
  }
}

// ─── Body ─────────────────────────────────────────────────────────────────────

class _Body extends StatelessWidget {
  final ListingsState state;
  final ScrollController scrollCtrl;

  const _Body({required this.state, required this.scrollCtrl});

  @override
  Widget build(BuildContext context) {
    if (state.status == ListingsStatus.loading && state.listings.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.mainPurple));
    }

    if (state.status == ListingsStatus.failure && state.listings.isEmpty) {
      return _ErrorView(
        message: state.message ?? 'Failed to load listings.',
        onRetry: () =>
            context.read<ListingsBloc>().add(const ListingsRefreshed()),
      );
    }

    if (state.listings.isEmpty) {
      return const _EmptyView();
    }

    return RefreshIndicator(
      color: AppColors.mainPurple,
      onRefresh: () async {
        context.read<ListingsBloc>().add(const ListingsRefreshed());
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView.separated(
        controller: scrollCtrl,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        itemCount: state.listings.length + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index >= state.listings.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(color: AppColors.mainPurple),
              ),
            );
          }
          final listing = state.listings[index];
          return _ListingCard(
            listing: listing,
            isDeleting: state.deletingIds.contains(listing.id),
            onTap: () => _openDetail(context, listing),
            onEdit: () => _openEdit(context, listing),
            onDelete: () => _confirmDelete(context, listing),
          );
        },
      ),
    );
  }

  void _openDetail(BuildContext context, ListingEntity listing) {
    context
        .read<ListingsBloc>()
        .add(ListingDetailRequested(listing.id));
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: context.read<ListingsBloc>(),
        child: ListingDetailPage(listingId: listing.id, listing: listing),
      ),
    ));
  }

  void _openEdit(BuildContext context, ListingEntity listing) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: context.read<ListingsBloc>(),
        child: CreateEditListingPage(existing: listing),
      ),
    ));
  }

  void _confirmDelete(BuildContext context, ListingEntity listing) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Listing',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content:
            Text('Delete "${listing.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context
                  .read<ListingsBloc>()
                  .add(ListingDeleteRequested(listing.id));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ─── Listing Card ─────────────────────────────────────────────────────────────

class _ListingCard extends StatelessWidget {
  final ListingEntity listing;
  final bool isDeleting;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ListingCard({
    required this.listing,
    required this.isDeleting,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderGray),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardImage(listing: listing),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          listing.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDarkText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _StatusBadge(status: listing.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${listing.locality}, ${listing.city}',
                    style: const TextStyle(
                        color: AppColors.secondaryGrayText, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _InfoPill(
                          icon: Icons.currency_rupee,
                          label: '₹${listing.price.toStringAsFixed(0)}'),
                      const SizedBox(width: 8),
                      _InfoPill(
                          icon: Icons.bed_outlined,
                          label: '${listing.bedrooms} bed'),
                      const SizedBox(width: 8),
                      _InfoPill(
                          icon: Icons.straighten_outlined,
                          label:
                              '${listing.areaSqft.toStringAsFixed(0)} sq.ft'),
                      const Spacer(),
                      if (!isDeleting) ...[
                        _IconBtn(
                            icon: Icons.edit_outlined,
                            color: AppColors.cyanBlue,
                            onTap: onEdit),
                        const SizedBox(width: 4),
                        _IconBtn(
                            icon: Icons.delete_outline_rounded,
                            color: Colors.red.shade400,
                            onTap: onDelete),
                      ] else
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.red),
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

class _CardImage extends StatelessWidget {
  final ListingEntity listing;

  const _CardImage({required this.listing});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2.4,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            listing.imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: AppColors.veryLightPurpleBg,
              alignment: Alignment.center,
              child: const Icon(Icons.home_outlined,
                  size: 40, color: AppColors.mainPurple),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black.withOpacity(0.45), Colors.transparent],
              ),
            ),
          ),
          if (listing.isBoosted)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.92),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Boosted',
                  style: TextStyle(
                    color: AppColors.mainPurple,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 10,
            left: 12,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: listing.listingFor == 'rent'
                    ? AppColors.cyanBlue
                    : AppColors.mintGreen,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                listing.listingFor.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Empty / Error ────────────────────────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.home_work_outlined, size: 64, color: AppColors.borderGray),
          SizedBox(height: 16),
          Text('No listings found',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondaryGrayText)),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 56, color: AppColors.borderGray),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: AppColors.secondaryGrayText)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared small widgets ─────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final ListingStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _color(status).withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: _color(status),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Color _color(ListingStatus s) {
    switch (s) {
      case ListingStatus.active:
        return AppColors.mintGreen;
      case ListingStatus.pending:
        return AppColors.cyanBlue;
      case ListingStatus.draft:
        return AppColors.secondaryGrayText;
      case ListingStatus.sold:
      case ListingStatus.rented:
        return AppColors.mainPurple;
    }
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.secondaryGrayText),
        const SizedBox(width: 3),
        Text(label,
            style: const TextStyle(
                fontSize: 12, color: AppColors.secondaryGrayText)),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _IconBtn(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}
