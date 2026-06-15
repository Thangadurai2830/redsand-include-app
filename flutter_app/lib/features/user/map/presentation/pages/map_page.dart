import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/di/injection_container.dart';
import '../../../../../core/services/location_service.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../../../property_details/presentation/pages/property_details_page.dart';
import '../../../shared/presentation/widgets/user_bottom_nav_bar.dart';

class MapPage extends StatefulWidget {
  final List<ListingEntity> listings;
  final bool isGuest;

  const MapPage({super.key, required this.listings, this.isGuest = false});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  Position? _currentPosition;
  ListingEntity? _selectedListing;
  bool _loadingLocation = false;
  String? _locationMessage;
  final fm.MapController _mapController = fm.MapController();

  @override
  void initState() {
    super.initState();
    // Seed from the cached position fetched at app startup (SplashBloc).
    // This avoids re-triggering the OS permission dialog on every map open.
    final cached = sl<LocationService>().lastPosition;
    if (cached != null) {
      _currentPosition = cached;
      _selectedListing =
          _sortedListings.isNotEmpty ? _sortedListings.first : null;
      _locationMessage = 'Showing properties near your current location.';
    } else {
      // No cached position yet — request silently (permission was already
      // asked at startup; this just fetches the position if it was granted).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _refreshCurrentLocation(silent: true);
      });
    }
  }

  Future<void> _refreshCurrentLocation(
      {bool silent = false, bool internalRetry = false}) async {
    if (_loadingLocation && !internalRetry) return;
    setState(() {
      _loadingLocation = true;
      if (!silent) {
        _locationMessage = 'Refreshing your location...';
      }
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationMessage =
              'Location services are off. Turn them on to center nearby properties.';
        });
        if (mounted) {
          await _showLocationDialog(
            title: 'Enable location services',
            message:
                'We need location services enabled to center the map and find properties near you.',
            primaryLabel: 'Open location settings',
            onPrimary: () => Geolocator.openLocationSettings(),
          );
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        setState(() {
          _locationMessage =
              'Location permission is required to show nearby listings.';
        });
        if (mounted) {
          await _showLocationDialog(
            title: 'Allow location access',
            message:
                'Enable location access so we can center the map around you and show nearby properties.',
            primaryLabel: 'Grant permission',
            onPrimary: () async {
              await Geolocator.requestPermission();
            },
          );
        }
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _locationMessage =
              'Location permission was permanently denied. Open app settings to enable it.';
        });
        if (mounted) {
          await _showLocationDialog(
            title: 'Enable in settings',
            message:
                'Location access is turned off for this app. Open settings to enable it.',
            primaryLabel: 'Open app settings',
            onPrimary: () => Geolocator.openAppSettings(),
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _selectedListing ??=
            _sortedListings.isNotEmpty ? _sortedListings.first : null;
        _locationMessage = 'Showing properties near your current location.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locationMessage = 'We could not fetch the current location right now.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingLocation = false;
        });
      }
    }
  }

  Future<void> _showLocationDialog({
    required String title,
    required String message,
    required String primaryLabel,
    required Future<void> Function() onPrimary,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.veryLightPurpleBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.my_location_rounded,
                    color: AppColors.mainPurple),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.primaryDarkText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: AppColors.secondaryGrayText,
              height: 1.45,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Not now'),
            ),
            ElevatedButton(
              onPressed: () async {
                await onPrimary();
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (mounted) {
                  await _refreshCurrentLocation(internalRetry: true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(primaryLabel),
            ),
          ],
        );
      },
    );
  }

  List<ListingEntity> get _sortedListings {
    final listings = [...widget.listings];
    if (_currentPosition == null) {
      return listings;
    }
    listings
        .sort((a, b) => _distanceToCurrent(a).compareTo(_distanceToCurrent(b)));
    return listings;
  }

  double _distanceToCurrent(ListingEntity listing) {
    final current = _currentPosition;
    final coords = _listingCoordinates(listing);
    if (current == null || coords == null) return double.infinity;
    return Geolocator.distanceBetween(
      current.latitude,
      current.longitude,
      coords.latitude,
      coords.longitude,
    );
  }

  _GeoPoint? _listingCoordinates(ListingEntity listing) {
    if (listing.latitude != null && listing.longitude != null) {
      return _GeoPoint(listing.latitude!, listing.longitude!);
    }
    return _fallbackCoordinates(listing.city, listing.locality);
  }

  _GeoPoint _mapCenter() {
    if (_currentPosition != null) {
      return _GeoPoint(_currentPosition!.latitude, _currentPosition!.longitude);
    }

    final points = widget.listings
        .map(_listingCoordinates)
        .whereType<_GeoPoint>()
        .toList(growable: false);
    if (points.isNotEmpty) {
      final avgLat =
          points.map((p) => p.latitude).reduce((a, b) => a + b) / points.length;
      final avgLng = points.map((p) => p.longitude).reduce((a, b) => a + b) /
          points.length;
      return _GeoPoint(avgLat, avgLng);
    }

    return const _GeoPoint(12.9716, 77.5946);
  }

  Widget _buildGoogleMap(
      List<ListingEntity> listings, ListingEntity? selected) {
    if (listings.isEmpty) {
      return _EmptyMapState(onLocateMe: () => _refreshCurrentLocation());
    }

    final center = _mapCenter();

    final markers = <fm.Marker>[
      for (final listing in listings)
        if (_listingCoordinates(listing) != null)
          fm.Marker(
            point: ll.LatLng(
              _listingCoordinates(listing)!.latitude,
              _listingCoordinates(listing)!.longitude,
            ),
            width: 80,
            height: 52,
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () {
                if (_selectedListing?.id == listing.id) {
                  _openDetails(listing);
                } else {
                  setState(() => _selectedListing = listing);
                }
              },
              child: _MapPin(
                listing: listing,
                isSelected: listing.id == selected?.id,
              ),
            ),
          ),
    ];

    return fm.FlutterMap(
      mapController: _mapController,
      options: fm.MapOptions(
        initialCenter: ll.LatLng(center.latitude, center.longitude),
        initialZoom: 12,
      ),
      children: [
        fm.TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.redsand.app',
        ),
        fm.MarkerLayer(markers: markers),
      ],
    );
  }

  void _openDetails(ListingEntity listing) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PropertyDetailsPage(listing: listing),
      ),
    );
  }

  Future<void> _openDirections(ListingEntity listing) async {
    final destination = _listingCoordinates(listing);
    if (destination == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Directions are not available for this property yet.')),
      );
      return;
    }

    final params = <String, String>{
      'api': '1',
      'destination': '${destination.latitude},${destination.longitude}',
      'travelmode': 'driving',
    };
    final current = _currentPosition;
    if (current != null) {
      params['origin'] = '${current.latitude},${current.longitude}';
    }

    final uri = Uri.https('www.google.com', '/maps/dir/', params);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  }

  String _distanceLabel(ListingEntity listing) {
    final meters = _distanceToCurrent(listing);
    if (meters.isInfinite) return 'No location data';
    if (meters < 1000) return '${meters.toStringAsFixed(0)} m away';
    return '${(meters / 1000).toStringAsFixed(1)} km away';
  }

  @override
  Widget build(BuildContext context) {
    final visibleListings = _sortedListings;
    final selected = _selectedListing ??
        (visibleListings.isNotEmpty ? visibleListings.first : null);

    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      bottomNavigationBar: UserBottomNavBar(
        currentTab: UserNavTab.search,
        isGuest: widget.isGuest,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _CompactMapAppBar(
              listingsCount: widget.listings.length,
              loading: _loadingLocation,
              hasLocation: _currentPosition != null,
              locationStatus: _locationMessage,
              onBack: () => Navigator.of(context).pop(),
              onLocateMe: () => _refreshCurrentLocation(),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: _buildGoogleMap(visibleListings, selected),
                ),
              ),
            ),
            if (selected != null) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _SelectedListingCard(
                  listing: selected,
                  distanceLabel: _distanceLabel(selected),
                  onOpenDirections: () => _openDirections(selected),
                  onOpenDetails: () => _openDetails(selected),
                  onFocus: () => setState(() => _selectedListing = selected),
                ),
              ),
            ],
            if (visibleListings.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: _ListingRail(
                  listings: visibleListings,
                  currentPosition: _currentPosition,
                  selectedListing: selected,
                  onTapListing: (listing) {
                    if (_selectedListing?.id == listing.id) {
                      _openDetails(listing);
                    } else {
                      setState(() => _selectedListing = listing);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CompactMapAppBar extends StatelessWidget {
  final int listingsCount;
  final bool loading;
  final bool hasLocation;
  final String? locationStatus;
  final VoidCallback onBack;
  final VoidCallback onLocateMe;

  const _CompactMapAppBar({
    required this.listingsCount,
    required this.loading,
    required this.hasLocation,
    required this.locationStatus,
    required this.onBack,
    required this.onLocateMe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back,
                    color: AppColors.primaryDarkText),
                onPressed: onBack,
              ),
              const Expanded(
                child: Text(
                  'Map View',
                  style: TextStyle(
                    color: AppColors.primaryDarkText,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.veryLightPurpleBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$listingsCount properties',
                  style: const TextStyle(
                    color: AppColors.mainPurple,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _LocateMeButton(loading: loading, onTap: onLocateMe),
            ],
          ),
          if (locationStatus != null)
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 2),
              child: Row(
                children: [
                  Icon(
                    hasLocation
                        ? Icons.gps_fixed_rounded
                        : Icons.gps_not_fixed_rounded,
                    size: 12,
                    color: hasLocation
                        ? AppColors.mainPurple
                        : AppColors.secondaryGrayText,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      locationStatus!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: hasLocation
                            ? AppColors.mainPurple
                            : AppColors.secondaryGrayText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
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

class _LocateMeButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;

  const _LocateMeButton({required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: loading ? null : AppColors.heroGradient,
          color: loading ? AppColors.lightGrayBg : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            loading
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.mainPurple.withOpacity(0.6),
                    ),
                  )
                : const Icon(Icons.my_location_rounded,
                    size: 14, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              loading ? 'Locating...' : 'Locate me',
              style: TextStyle(
                color: loading ? AppColors.secondaryGrayText : Colors.white,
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


class _ListingRail extends StatelessWidget {
  final List<ListingEntity> listings;
  final Position? currentPosition;
  final ListingEntity? selectedListing;
  final ValueChanged<ListingEntity> onTapListing;

  const _ListingRail({
    required this.listings,
    required this.currentPosition,
    required this.selectedListing,
    required this.onTapListing,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: listings.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final listing = listings[index];
          final selected = listing.id == selectedListing?.id;
          final distance = currentPosition == null ||
                  listing.latitude == null ||
                  listing.longitude == null
              ? null
              : Geolocator.distanceBetween(
                  currentPosition!.latitude,
                  currentPosition!.longitude,
                  listing.latitude ?? currentPosition!.latitude,
                  listing.longitude ?? currentPosition!.longitude,
                ).let((meters) => meters < 1000
                  ? '${meters.toStringAsFixed(0)} m'
                  : '${(meters / 1000).toStringAsFixed(1)} km');

          return GestureDetector(
            onTap: () => onTapListing(listing),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 230,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected ? AppColors.veryLightPurpleBg : AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? AppColors.mainPurple : AppColors.borderGray,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: listing.imageUrl.isNotEmpty
                        ? Image.network(
                            listing.imageUrl,
                            width: 68,
                            height: 68,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 68,
                            height: 68,
                            color: AppColors.veryLightPurpleBg,
                            child: const Icon(Icons.home_outlined,
                                color: AppColors.mainPurple),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          listing.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primaryDarkText,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${listing.locality}, ${listing.city}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.secondaryGrayText,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              currentPosition == null
                                  ? 'Nearby listing'
                                  : (distance ?? 'No distance'),
                              style: const TextStyle(
                                color: AppColors.mainPurple,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 16, color: AppColors.secondaryGrayText),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SelectedListingCard extends StatelessWidget {
  final ListingEntity listing;
  final String distanceLabel;
  final VoidCallback onOpenDirections;
  final VoidCallback onOpenDetails;
  final VoidCallback onFocus;

  const _SelectedListingCard({
    required this.listing,
    required this.distanceLabel,
    required this.onOpenDirections,
    required this.onOpenDetails,
    required this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onFocus,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.borderGray),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.place_outlined, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryDarkText,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${listing.locality}, ${listing.city}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.secondaryGrayText,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _TinyInfoChip(
                            icon: Icons.navigation_outlined,
                            label: distanceLabel),
                        _TinyInfoChip(
                            icon: Icons.bed_outlined,
                            label: '${listing.bedrooms} BHK'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: onOpenDirections,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mainPurple,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text(
                      'Directions',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenDetails,
                    child: const Text(
                      'Details',
                      style: TextStyle(
                          color: AppColors.mainPurple,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TinyInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TinyInfoChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.lightGrayBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.secondaryGrayText),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryGrayText,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMapState extends StatelessWidget {
  final VoidCallback onLocateMe;

  const _EmptyMapState({required this.onLocateMe});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEAF4FB), Color(0xFFD8ECF8)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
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
                child: const Icon(Icons.map_outlined,
                    size: 44, color: AppColors.mainPurple),
              ),
              const SizedBox(height: 18),
              const Text(
                'No map pins available yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primaryDarkText,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Turn on location to center the map and show nearby properties.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryGrayText,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: onLocateMe,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.mainPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: const Text(
                  'Enable location',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

_GeoPoint? _fallbackCoordinates(String city, String locality) {
  final normalized = '${city.toLowerCase()}|${locality.toLowerCase()}';
  const knownCities = <String, _GeoPoint>{
    'bangalore': _GeoPoint(12.9716, 77.5946),
    'bengaluru': _GeoPoint(12.9716, 77.5946),
    'mumbai': _GeoPoint(19.0760, 72.8777),
    'delhi': _GeoPoint(28.6139, 77.2090),
    'new delhi': _GeoPoint(28.6139, 77.2090),
    'hyderabad': _GeoPoint(17.3850, 78.4867),
    'chennai': _GeoPoint(13.0827, 80.2707),
    'pune': _GeoPoint(18.5204, 73.8567),
    'gurgaon': _GeoPoint(28.4595, 77.0266),
    'noida': _GeoPoint(28.5355, 77.3910),
  };

  final cityCenter =
      knownCities[city.toLowerCase()] ?? knownCities[locality.toLowerCase()];
  if (cityCenter != null) {
    final hash = normalized.hashCode.abs();
    final latJitter = ((hash % 1000) / 1000.0 - 0.5) * 0.06;
    final lngJitter = (((hash ~/ 1000) % 1000) / 1000.0 - 0.5) * 0.06;
    return _GeoPoint(
        cityCenter.latitude + latJitter, cityCenter.longitude + lngJitter);
  }
  return null;
}


class _MapPin extends StatelessWidget {
  final ListingEntity listing;
  final bool isSelected;

  const _MapPin({required this.listing, required this.isSelected});

  String _formatPrice() {
    final p = listing.price;
    if (listing.listingFor == 'rent') {
      if (p >= 100000) return '₹${(p / 1000).toStringAsFixed(0)}K';
      return '₹${p.toInt()}';
    }
    if (p >= 10000000) return '₹${(p / 10000000).toStringAsFixed(1)}Cr';
    if (p >= 100000) return '₹${(p / 100000).toStringAsFixed(0)}L';
    return '₹${p.toInt()}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // price bubble
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.deepRoyalPurple : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.deepRoyalPurple : AppColors.mainPurple,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.mainPurple.withOpacity(isSelected ? 0.45 : 0.18),
                blurRadius: isSelected ? 10 : 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            _formatPrice(),
            style: TextStyle(
              color: isSelected ? Colors.white : AppColors.mainPurple,
              fontSize: isSelected ? 12 : 11,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
        // teardrop stem
        CustomPaint(
          size: const Size(12, 7),
          painter: _PinStemPainter(
            color: isSelected ? AppColors.deepRoyalPurple : AppColors.mainPurple,
          ),
        ),
      ],
    );
  }
}

class _PinStemPainter extends CustomPainter {
  final Color color;
  const _PinStemPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PinStemPainter old) => old.color != color;
}

class _GeoPoint {
  final double latitude;
  final double longitude;

  const _GeoPoint(this.latitude, this.longitude);
}

extension _Let<T> on T {
  R let<R>(R Function(T value) block) => block(this);
}
