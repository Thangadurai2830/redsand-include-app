import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:url_launcher/url_launcher.dart';

import '../../../../../../core/theme/app_colors.dart';
import '../../bloc/add_listing_bloc.dart';
import '../widgets/wizard_bottom_bar.dart';
import '../widgets/wizard_section_label.dart';

class Step5MapPage extends StatefulWidget {
  const Step5MapPage({super.key});

  @override
  State<Step5MapPage> createState() => _Step5MapPageState();
}

class _Step5MapPageState extends State<Step5MapPage> {
  final _addressController  = TextEditingController();
  final _localityController = TextEditingController();
  final _cityController     = TextEditingController();
  final _stateController    = TextEditingController();
  final _pincodeController  = TextEditingController();

  final fm.MapController _mapController = fm.MapController();
  ll.LatLng? _pinned;
  bool _geocoding        = false;
  bool _fetchingLocation = false;

  static const _defaultCenter = ll.LatLng(20.5937, 78.9629);
  static const _defaultZoom   = 5.0;
  static const _pinnedZoom    = 15.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final draft = context.read<AddListingBloc>().state.draft;
    if (_addressController.text.isEmpty && (draft.address ?? '').isNotEmpty) {
      _addressController.text = draft.address!;
    }
    if (_localityController.text.isEmpty && (draft.locality ?? '').isNotEmpty) {
      _localityController.text = draft.locality!;
    }
    if (_cityController.text.isEmpty && (draft.city ?? '').isNotEmpty) {
      _cityController.text = draft.city!;
    }
    if (_stateController.text.isEmpty && (draft.state ?? '').isNotEmpty) {
      _stateController.text = draft.state!;
    }
    if (_pincodeController.text.isEmpty && (draft.pincode ?? '').isNotEmpty) {
      _pincodeController.text = draft.pincode!;
    }
    if (draft.latitude != null && draft.longitude != null && _pinned == null) {
      _pinned = ll.LatLng(draft.latitude!, draft.longitude!);
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _localityController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  void _emitLocation() {
    if (_pinned == null) return;
    context.read<AddListingBloc>().add(AddListingLocationUpdated(
          latitude:  _pinned!.latitude,
          longitude: _pinned!.longitude,
          address:   _addressController.text.trim(),
          locality:  _localityController.text.trim(),
          city:      _cityController.text.trim(),
          state:     _stateController.text.trim(),
          pincode:   _pincodeController.text.trim(),
        ));
  }

  Future<void> _reverseGeocode(ll.LatLng pos) async {
    setState(() => _geocoding = true);
    try {
      final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (!mounted || marks.isEmpty) return;
      final p = marks.first;

      final street = [p.street, p.subLocality, p.locality]
          .where((s) => s != null && s.isNotEmpty)
          .join(', ');

      setState(() {
        if (street.isNotEmpty) _addressController.text = street;
        if (p.subLocality?.isNotEmpty ?? false) {
          _localityController.text = p.subLocality!;
        }
        if (p.locality?.isNotEmpty ?? false) {
          _cityController.text = p.locality!;
        }
        if (p.administrativeArea?.isNotEmpty ?? false) {
          _stateController.text = p.administrativeArea!;
        }
        if (p.postalCode?.isNotEmpty ?? false) {
          _pincodeController.text = p.postalCode!;
        }
      });
      _emitLocation();
    } catch (_) {
      // Geocoding failed — fields remain editable manually
    } finally {
      if (mounted) setState(() => _geocoding = false);
    }
  }

  void _onMapTap(fm.TapPosition _, ll.LatLng tapped) {
    setState(() => _pinned = tapped);
    _mapController.move(tapped, _pinnedZoom);
    _reverseGeocode(tapped);
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _fetchingLocation = true);
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Location permission denied. Enable it in Settings.'),
            behavior: SnackBarBehavior.floating,
          ));
        }
        return;
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Please turn on device location.'),
            behavior: SnackBarBehavior.floating,
          ));
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      if (!mounted) return;
      final latLng = ll.LatLng(pos.latitude, pos.longitude);
      setState(() => _pinned = latLng);
      _mapController.move(latLng, _pinnedZoom);
      await _reverseGeocode(latLng);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not get location: $e'),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _fetchingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddListingBloc, AddListingState>(
      builder: (context, state) {
        final draft = state.draft;
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Map card ──────────────────────────────────────────
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: AppColors.borderGray, width: 1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: SizedBox(
                          height: 230,
                          child: Stack(
                            children: [
                              fm.FlutterMap(
                                mapController: _mapController,
                                options: fm.MapOptions(
                                  initialCenter: _pinned ?? _defaultCenter,
                                  initialZoom:
                                      _pinned != null ? _pinnedZoom : _defaultZoom,
                                  onTap: _onMapTap,
                                ),
                                children: [
                                  fm.TileLayer(
                                    urlTemplate:
                                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    userAgentPackageName: 'com.redsand.app',
                                  ),
                                  if (_pinned != null)
                                    fm.MarkerLayer(
                                      markers: [
                                        fm.Marker(
                                          point: _pinned!,
                                          width: 40,
                                          height: 40,
                                          child: const Icon(
                                            Icons.location_pin,
                                            color: AppColors.mainPurple,
                                            size: 40,
                                          ),
                                        ),
                                      ],
                                    ),
                                  // OSM attribution (required by tile usage policy)
                                  fm.RichAttributionWidget(
                                    attributions: [
                                      fm.TextSourceAttribution(
                                        'OpenStreetMap contributors',
                                        onTap: () => launchUrl(Uri.parse(
                                            'https://openstreetmap.org/copyright')),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              // Geocoding loader overlay
                              if (_geocoding)
                                const Positioned.fill(
                                  child: ColoredBox(
                                    color: Color(0x44FFFFFF),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.mainPurple,
                                      ),
                                    ),
                                  ),
                                ),
                              // Tap hint when no pin yet
                              if (_pinned == null && !_geocoding)
                                const Positioned(
                                  bottom: 12,
                                  left: 0,
                                  right: 0,
                                  child: Center(child: _MapHint()),
                                ),
                              // Current location button (top-right)
                              Positioned(
                                top: 10,
                                right: 10,
                                child: _CurrentLocationButton(
                                  isLoading: _fetchingLocation,
                                  onTap: _useCurrentLocation,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Use current location banner (below map)
                    GestureDetector(
                      onTap: _fetchingLocation ? null : _useCurrentLocation,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.veryLightPurpleBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.lightLavender),
                        ),
                        child: Row(
                          children: [
                            if (_fetchingLocation)
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.mainPurple),
                              )
                            else
                              const Icon(Icons.my_location_rounded,
                                  size: 18, color: AppColors.mainPurple),
                            const SizedBox(width: 10),
                            Text(
                              _fetchingLocation
                                  ? 'Getting your location…'
                                  : 'Use my current location',
                              style: const TextStyle(
                                color: AppColors.mainPurple,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.chevron_right_rounded,
                                size: 18, color: AppColors.mainPurple),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ── Address fields ────────────────────────────────────
                    const WizardSectionLabel('Full Address'),
                    const SizedBox(height: 8),
                    _AddressField(
                      controller: _addressController,
                      hint: 'e.g. 5th Block, Koramangala',
                      onChanged: (_) => _emitLocation(),
                    ),

                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _LabeledField(
                            label: 'Locality / Area',
                            controller: _localityController,
                            hint: 'e.g. Koramangala',
                            onChanged: (_) => _emitLocation(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _LabeledField(
                            label: 'City *',
                            controller: _cityController,
                            hint: 'e.g. Bengaluru',
                            onChanged: (_) => _emitLocation(),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _LabeledField(
                            label: 'State',
                            controller: _stateController,
                            hint: 'e.g. Karnataka',
                            onChanged: (_) => _emitLocation(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _LabeledField(
                            label: 'Pincode',
                            controller: _pincodeController,
                            hint: 'e.g. 560034',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => _emitLocation(),
                          ),
                        ),
                      ],
                    ),

                    // Validation hint
                    if (!draft.isStep5Valid) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0F0),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.redAccent.withOpacity(0.25)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline,
                                size: 16, color: Colors.redAccent),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Drop a pin on the map or use current location, and fill in the City field.',
                                style: TextStyle(
                                    color: Colors.redAccent, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            WizardBottomBar(
              onNext: draft.isStep5Valid
                  ? () => context
                      .read<AddListingBloc>()
                      .add(const AddListingStepAdvanced())
                  : null,
              nextLabel: 'Next: Review & Publish',
              isLoading: state.isLoading,
            ),
          ],
        );
      },
    );
  }
}

// ── Current location FAB ──────────────────────────────────────────────────────

class _CurrentLocationButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _CurrentLocationButton(
      {required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isLoading
            ? const Padding(
                padding: EdgeInsets.all(10),
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.mainPurple),
              )
            : const Icon(Icons.my_location_rounded,
                size: 20, color: AppColors.mainPurple),
      ),
    );
  }
}

// ── Map hint overlay ──────────────────────────────────────────────────────────

class _MapHint extends StatelessWidget {
  const _MapHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.touch_app_outlined, size: 16, color: AppColors.mainPurple),
          SizedBox(width: 6),
          Text(
            'Tap map to drop a pin',
            style: TextStyle(
              color: AppColors.mainPurple,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Address text field ────────────────────────────────────────────────────────

class _AddressField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const _AddressField(
      {required this.controller,
      required this.hint,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      maxLines: 2,
      textCapitalization: TextCapitalization.words,
      decoration: _fieldDecoration(hint),
    );
  }
}

// ── Labeled field ─────────────────────────────────────────────────────────────

class _LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final ValueChanged<String> onChanged;

  const _LabeledField({
    required this.label,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionLabel(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: keyboardType,
          textCapitalization: TextCapitalization.words,
          decoration: _fieldDecoration(hint),
        ),
      ],
    );
  }
}

InputDecoration _fieldDecoration(String hint) => InputDecoration(
      hintText: hint,
      hintStyle:
          const TextStyle(color: AppColors.secondaryGrayText, fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderGray)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderGray)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppColors.mainPurple, width: 1.5)),
    );
