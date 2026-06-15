import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../../core/theme/app_colors.dart';
import '../../bloc/add_listing_bloc.dart';
import '../widgets/wizard_bottom_bar.dart';
import '../widgets/wizard_section_label.dart';

class Step3AmenitiesPage extends StatefulWidget {
  const Step3AmenitiesPage({super.key});

  @override
  State<Step3AmenitiesPage> createState() => _Step3AmenitiesPageState();
}

class _Step3AmenitiesPageState extends State<Step3AmenitiesPage> {
  final _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  static const _coreAmenities = [
    ('parking', 'Parking', Icons.local_parking_outlined),
    ('lift', 'Lift / Elevator', Icons.elevator_outlined),
    ('gym', 'Gym', Icons.fitness_center_outlined),
    ('pool', 'Swimming Pool', Icons.pool_outlined),
    ('security', 'Security / CCTV', Icons.security_outlined),
    ('wifi', 'Wi-Fi', Icons.wifi_outlined),
    ('power_backup', 'Power Backup', Icons.power_outlined),
    ('ac', 'Air Conditioning', Icons.ac_unit_outlined),
  ];

  bool _amenityValue(AddListingBloc bloc, String key) {
    final d = bloc.state.draft;
    switch (key) {
      case 'parking':
        return d.hasParking;
      case 'lift':
        return d.hasLift;
      case 'gym':
        return d.hasGym;
      case 'pool':
        return d.hasPool;
      case 'security':
        return d.hasSecurity;
      case 'wifi':
        return d.hasWifi;
      case 'power_backup':
        return d.hasPowerBackup;
      case 'ac':
        return d.hasAc;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddListingBloc, AddListingState>(
      builder: (context, state) {
        final bloc = context.read<AddListingBloc>();
        final draft = state.draft;
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Amenities',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDarkText,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Select what the property offers.',
                                style: TextStyle(
                                    color: AppColors.secondaryGrayText,
                                    fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        _AiSuggestButton(
                          isLoading:
                              state.status == AddListingStatus.generatingAi,
                          onTap: () =>
                              bloc.add(const AddListingAiAmenitiesRequested()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisExtent: 64,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: _coreAmenities.length,
                      itemBuilder: (_, i) {
                        final (key, label, icon) = _coreAmenities[i];
                        final selected = _amenityValue(bloc, key);
                        return _AmenityTile(
                          label: label,
                          icon: icon,
                          selected: selected,
                          onTap: () => bloc.add(AddListingAmenityToggled(
                            amenityKey: key,
                            value: !selected,
                          )),
                        );
                      },
                    ),
                    if (draft.aiSuggestedAmenities.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const WizardSectionLabel('AI Suggested'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: draft.aiSuggestedAmenities.map((s) {
                          final alreadyAdded =
                              draft.customAmenities.contains(s);
                          return GestureDetector(
                            onTap: alreadyAdded
                                ? null
                                : () =>
                                    bloc.add(AddListingCustomAmenityAdded(s)),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: alreadyAdded
                                    ? AppColors.lightMint
                                    : AppColors.softSkyBlue,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    alreadyAdded ? Icons.check : Icons.add,
                                    size: 14,
                                    color: alreadyAdded
                                        ? AppColors.mintGreen
                                        : AppColors.cyanBlue,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    s,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: alreadyAdded
                                          ? AppColors.mintGreen
                                          : AppColors.cyanBlue,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const WizardSectionLabel('Add Custom Amenity'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _customController,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: 'e.g. Terrace Garden',
                              hintStyle: const TextStyle(
                                  color: AppColors.secondaryGrayText),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                    color: AppColors.borderGray),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                    color: AppColors.borderGray),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                    color: AppColors.mainPurple, width: 1.5),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _AddButton(
                          onTap: () {
                            final text = _customController.text.trim();
                            if (text.isNotEmpty) {
                              bloc.add(AddListingCustomAmenityAdded(text));
                              _customController.clear();
                            }
                          },
                        ),
                      ],
                    ),
                    if (draft.customAmenities.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: draft.customAmenities
                            .map((a) => Chip(
                                  label: Text(a),
                                  onDeleted: () => bloc
                                      .add(AddListingCustomAmenityRemoved(a)),
                                  backgroundColor: AppColors.veryLightPurpleBg,
                                  deleteIconColor: AppColors.mainPurple,
                                  labelStyle: const TextStyle(
                                      color: AppColors.primaryDarkText),
                                  side: const BorderSide(
                                      color: AppColors.lightLavender),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            WizardBottomBar(
              onNext: () => context
                  .read<AddListingBloc>()
                  .add(const AddListingStepAdvanced()),
              nextLabel: 'Next: Photos & Videos',
              isLoading: state.isLoading,
            ),
          ],
        );
      },
    );
  }
}

class _AmenityTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _AmenityTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: selected ? AppColors.veryLightPurpleBg : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.mainPurple : AppColors.borderGray,
            width: selected ? 1.5 : 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icon,
                size: 20,
                color: selected
                    ? AppColors.mainPurple
                    : AppColors.secondaryGrayText),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.mainPurple
                      : AppColors.primaryDarkText,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle,
                  size: 16, color: AppColors.mainPurple),
          ],
        ),
      ),
    );
  }
}

class _AiSuggestButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _AiSuggestButton({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: AppColors.ctaGradient,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            else
              const Icon(Icons.auto_awesome, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            const Text(
              'AI Suggest',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.mainPurple,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
