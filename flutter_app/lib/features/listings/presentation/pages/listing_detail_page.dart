import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/listing_status.dart';
import '../bloc/listings_bloc.dart';
import 'create_edit_listing_page.dart';

class ListingDetailPage extends StatelessWidget {
  final String listingId;
  final ListingEntity listing;

  const ListingDetailPage({
    super.key,
    required this.listingId,
    required this.listing,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ListingsBloc, ListingsState>(
      listenWhen: (prev, curr) =>
          prev.message != curr.message && curr.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.message!)));
        context.read<ListingsBloc>().add(const ListingsMessageCleared());
        if (state.mutationStatus == ListingMutationStatus.success &&
            state.listings.every((l) => l.id != listingId)) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final current = state.selectedListing?.id == listingId
            ? state.selectedListing!
            : listing;
        final isBusy = state.isMutating;

        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          body: CustomScrollView(
            slivers: [
              _DetailAppBar(
                listing: current,
                isBusy: isBusy,
                onEdit: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider.value(
                      value: context.read<ListingsBloc>(),
                      child: CreateEditListingPage(existing: current),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PriceRow(listing: current),
                      const SizedBox(height: 16),
                      _InfoGrid(listing: current),
                      const SizedBox(height: 20),
                      if (current.description != null &&
                          current.description!.isNotEmpty) ...[
                        const _SectionLabel('Description'),
                        const SizedBox(height: 8),
                        _DescriptionCard(description: current.description!),
                        const SizedBox(height: 20),
                      ],
                      if (current.amenities.isNotEmpty) ...[
                        const _SectionLabel('Amenities'),
                        const SizedBox(height: 8),
                        _AmenitiesCard(amenities: current.amenities),
                        const SizedBox(height: 20),
                      ],
                      if (current.latitude != null &&
                          current.longitude != null) ...[
                        const _SectionLabel('Location'),
                        const SizedBox(height: 8),
                        _LocationCard(listing: current),
                        const SizedBox(height: 20),
                      ],
                      const _SectionLabel('Status'),
                      const SizedBox(height: 8),
                      _StatusActions(
                          listing: current, isBusy: isBusy),
                      const SizedBox(height: 20),
                      if (current.mediaUrls.isNotEmpty) ...[
                        const _SectionLabel('Media'),
                        const SizedBox(height: 8),
                        _MediaGrid(
                            listing: current, isBusy: isBusy),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── App Bar ──────────────────────────────────────────────────────────────────

class _DetailAppBar extends StatelessWidget {
  final ListingEntity listing;
  final bool isBusy;
  final VoidCallback onEdit;

  const _DetailAppBar(
      {required this.listing, required this.isBusy, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 240,
      pinned: true,
      backgroundColor: AppColors.deepRoyalPurple,
      foregroundColor: Colors.white,
      actions: [
        IconButton(
          tooltip: 'Edit',
          icon: const Icon(Icons.edit_outlined),
          onPressed: isBusy ? null : onEdit,
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              listing.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: AppColors.veryLightPurpleBg,
                alignment: Alignment.center,
                child: const Icon(Icons.home_outlined,
                    size: 64, color: AppColors.mainPurple),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.6),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${listing.locality}, ${listing.city}',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.85), fontSize: 13),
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

// ─── Price Row ────────────────────────────────────────────────────────────────

class _PriceRow extends StatelessWidget {
  final ListingEntity listing;

  const _PriceRow({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '₹${listing.price.toStringAsFixed(0)}',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDarkText,
          ),
        ),
        if (listing.listingFor == 'rent')
          const Text(
            ' /mo',
            style: TextStyle(
                color: AppColors.secondaryGrayText, fontSize: 14),
          ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Info Grid ────────────────────────────────────────────────────────────────

class _InfoGrid extends StatelessWidget {
  final ListingEntity listing;

  const _InfoGrid({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _InfoItem(
              icon: Icons.bed_outlined,
              label: listing.bedrooms.toString(),
              sub: 'Beds'),
          _vDivider(),
          _InfoItem(
              icon: Icons.straighten_outlined,
              label: listing.areaSqft.toStringAsFixed(0),
              sub: 'sq.ft'),
          _vDivider(),
          _InfoItem(
              icon: Icons.home_work_outlined,
              label: listing.type,
              sub: 'Type'),
          if (listing.state != null) ...[
            _vDivider(),
            _InfoItem(
                icon: Icons.location_on_outlined,
                label: listing.state!,
                sub: 'State'),
          ],
        ],
      ),
    );
  }

  Widget _vDivider() => Container(
      width: 1, height: 36, color: AppColors.borderGray);
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;

  const _InfoItem(
      {required this.icon, required this.label, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: AppColors.mainPurple),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDarkText,
                fontSize: 13)),
        Text(sub,
            style: const TextStyle(
                fontSize: 11, color: AppColors.secondaryGrayText)),
      ],
    );
  }
}

// ─── Description / Amenities ──────────────────────────────────────────────────

class _DescriptionCard extends StatelessWidget {
  final String description;

  const _DescriptionCard({required this.description});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Text(
        description,
        style: const TextStyle(
            color: AppColors.primaryDarkText, height: 1.55, fontSize: 14),
      ),
    );
  }
}

class _AmenitiesCard extends StatelessWidget {
  final List<String> amenities;

  const _AmenitiesCard({required this.amenities});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: amenities
            .map((a) => Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.veryLightPurpleBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(a,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.mainPurple,
                          fontWeight: FontWeight.w600)),
                ))
            .toList(),
      ),
    );
  }
}

// ─── Location Card ────────────────────────────────────────────────────────────

class _LocationCard extends StatelessWidget {
  final ListingEntity listing;

  const _LocationCard({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, color: AppColors.mainPurple),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              [
                if (listing.locality.isNotEmpty) listing.locality,
                listing.city,
                if (listing.state != null) listing.state!,
                if (listing.pincode != null) listing.pincode!,
              ].join(', '),
              style: const TextStyle(
                  color: AppColors.primaryDarkText, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Status Actions ───────────────────────────────────────────────────────────

class _StatusActions extends StatelessWidget {
  final ListingEntity listing;
  final bool isBusy;

  const _StatusActions({required this.listing, required this.isBusy});

  @override
  Widget build(BuildContext context) {
    final status = listing.status;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StatusBadge(status: status),
              const SizedBox(width: 10),
              const Text('Current status',
                  style: TextStyle(
                      color: AppColors.secondaryGrayText, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ListingStatus.values
                .where((s) => s != status)
                .map((s) => _StatusButton(
                      label: s.label,
                      color: _statusColor(s),
                      onTap: isBusy
                          ? null
                          : () => _confirm(context, s),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  void _confirm(BuildContext context, ListingStatus newStatus) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Mark as ${newStatus.label}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(
            'Change listing status to "${newStatus.label}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<ListingsBloc>().add(
                    ListingStatusUpdateRequested(
                        listingId: listing.id, status: newStatus),
                  );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Color _statusColor(ListingStatus s) {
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

class _StatusButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _StatusButton(
      {required this.label, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Text(label,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13)),
      ),
    );
  }
}

// ─── Media Grid ───────────────────────────────────────────────────────────────

class _MediaGrid extends StatelessWidget {
  final ListingEntity listing;
  final bool isBusy;

  const _MediaGrid({required this.listing, required this.isBusy});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1,
        ),
        itemCount: listing.mediaUrls.length,
        itemBuilder: (context, index) {
          final url = listing.mediaUrls[index];
          return Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                          color: AppColors.veryLightPurpleBg,
                          child: const Icon(Icons.broken_image_outlined,
                              color: AppColors.borderGray),
                        )),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: isBusy
                      ? null
                      : () => _confirmDelete(context, url),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close_rounded,
                        size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, String url) {
    final mediaId = Uri.parse(url).pathSegments.last;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Media',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Remove this media from the listing?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context
                  .read<ListingsBloc>()
                  .add(ListingMediaDeleteRequested(mediaId));
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

// ─── Shared ───────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDarkText));
  }
}

class _StatusBadge extends StatelessWidget {
  final ListingStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _color(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(status.label,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w700)),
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
