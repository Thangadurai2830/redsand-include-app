import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../add_listing/presentation/pages/add_listing_page.dart';
import '../../../domain/entities/owner_listing_entity.dart';
import '../../../domain/entities/owner_listing_status.dart';
import 'boost_history_page.dart';
import 'boost_listing_page.dart';
import '../../../../../core/widgets/api_image.dart';

class BoostListingHubPage extends StatefulWidget {
  final List<OwnerListingEntity> listings;
  final OwnerListingEntity? preferredListing;

  const BoostListingHubPage({
    super.key,
    required this.listings,
    this.preferredListing,
  });

  @override
  State<BoostListingHubPage> createState() => _BoostListingHubPageState();
}

class _BoostListingHubPageState extends State<BoostListingHubPage> {
  String? _selectedListingId;

  @override
  void initState() {
    super.initState();
    final preferred = widget.preferredListing;
    if (preferred != null) {
      _selectedListingId = preferred.id;
    } else if (widget.listings.isNotEmpty) {
      _selectedListingId = widget.listings.first.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedListing = widget.listings.isEmpty
        ? null
        : widget.listings.firstWhere(
            (listing) => listing.id == _selectedListingId,
            orElse: () => widget.listings.first,
          );

    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        backgroundColor: AppColors.deepRoyalPurple,
        foregroundColor: Colors.white,
        title: const Text(
          'Boost Listing',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Boost History',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BoostHistoryPage()),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: selectedListing == null
                ? null
                : () async {
                    final boosted = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => BoostListingPage(
                          listingId: selectedListing.id,
                          listingTitle: selectedListing.title,
                        ),
                      ),
                    );
                    if (boosted == true && context.mounted) {
                      Navigator.of(context).pop(true);
                    }
                  },
            icon: const Icon(Icons.rocket_launch_outlined, size: 20),
            label: Text(
              selectedListing == null
                  ? 'No listing available'
                  : 'Continue to plans',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.mainPurple,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.borderGray,
              disabledForegroundColor: AppColors.secondaryGrayText,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
      ),
      body: widget.listings.isEmpty
          ? _EmptyBoostState(
              onAddListing: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddListingPage()),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                _BoostHero(
                  totalListings: widget.listings.length,
                  boostedCount: widget.listings
                      .where((listing) => listing.isBoosted)
                      .length,
                  activeCount: widget.listings
                      .where((listing) => listing.status.isActive)
                      .length,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Choose a listing to boost',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDarkText,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pick the property you want to push to featured, homepage, or badge placement.',
                  style: TextStyle(
                      color: AppColors.secondaryGrayText, height: 1.4),
                ),
                const SizedBox(height: 14),
                ...widget.listings.map(
                  (listing) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ListingChoiceCard(
                      listing: listing,
                      selected: listing.id == _selectedListingId,
                      onTap: () =>
                          setState(() => _selectedListingId = listing.id),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _BoostHero extends StatelessWidget {
  final int totalListings;
  final int boostedCount;
  final int activeCount;

  const _BoostHero({
    required this.totalListings,
    required this.boostedCount,
    required this.activeCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.ctaGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Boost your best listing',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select a property, choose a boost plan, and increase visibility in a few taps.',
            style: TextStyle(color: Colors.white.withOpacity(0.8), height: 1.4),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MiniMetric(
                  label: 'Listings',
                  value: '$totalListings',
                  icon: Icons.home_work_outlined),
              _MiniMetric(
                  label: 'Active',
                  value: '$activeCount',
                  icon: Icons.check_circle_outline),
              _MiniMetric(
                  label: 'Boosted',
                  value: '$boostedCount',
                  icon: Icons.rocket_launch_outlined),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MiniMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.75), fontSize: 12),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ListingChoiceCard extends StatelessWidget {
  final OwnerListingEntity listing;
  final bool selected;
  final VoidCallback onTap;

  const _ListingChoiceCard({
    required this.listing,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(listing.status);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.mainPurple : AppColors.borderGray,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.mainPurple.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 74,
                height: 74,
                child: ApiImage(
                  url: listing.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.veryLightPurpleBg,
                    alignment: Alignment.center,
                    child: const Icon(Icons.home_outlined,
                        color: AppColors.mainPurple),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          listing.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDarkText,
                          ),
                        ),
                      ),
                      if (selected)
                        const Icon(Icons.check_circle,
                            color: AppColors.mainPurple, size: 20),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${listing.locality}, ${listing.city}',
                    style: const TextStyle(
                        color: AppColors.secondaryGrayText, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Badge(label: listing.status.label, color: statusColor),
                      if (listing.isBoosted)
                        const _Badge(
                            label: 'Boosted', color: AppColors.mainPurple),
                      _Badge(
                        label: '₹${listing.price.toStringAsFixed(0)}',
                        color: AppColors.deepRoyalPurple,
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

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyBoostState extends StatelessWidget {
  final VoidCallback onAddListing;

  const _EmptyBoostState({required this.onAddListing});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderGray),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.veryLightPurpleBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.rocket_launch_outlined,
                    color: AppColors.mainPurple, size: 30),
              ),
              const SizedBox(height: 14),
              const Text(
                'No listings ready to boost',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDarkText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Create your first listing, then come back here to promote it.',
                style:
                    TextStyle(color: AppColors.secondaryGrayText, height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onAddListing,
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Add Listing'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.deepRoyalPurple,
                    side: const BorderSide(color: AppColors.borderGray),
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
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
