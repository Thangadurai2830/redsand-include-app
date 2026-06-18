import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../../core/theme/app_colors.dart';
import '../../../domain/entities/add_listing_draft_entity.dart';
import '../../bloc/add_listing_bloc.dart';
import '../widgets/wizard_bottom_bar.dart';
import '../widgets/wizard_section_label.dart';
import '../widgets/option_chip.dart';

class Step1BasicPage extends StatefulWidget {
  const Step1BasicPage({super.key});

  @override
  State<Step1BasicPage> createState() => _Step1BasicPageState();
}

class _Step1BasicPageState extends State<Step1BasicPage> {
  final _titleController = TextEditingController();
  final _floorController = TextEditingController();
  final _totalFloorsController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final draft = context.read<AddListingBloc>().state.draft;
    if (_titleController.text != draft.title) {
      _titleController.text = draft.title;
    }
    if (_floorController.text.isEmpty && draft.floor != null) {
      _floorController.text = draft.floor.toString();
    }
    if (_totalFloorsController.text.isEmpty && draft.totalFloors != null) {
      _totalFloorsController.text = draft.totalFloors.toString();
    }
}

  @override
  void dispose() {
    _titleController.dispose();
    _floorController.dispose();
    _totalFloorsController.dispose();
    super.dispose();
  }

  void _emit(BuildContext context) {
    context.read<AddListingBloc>().add(AddListingBasicUpdated(
          title: _titleController.text.trim(),
          floor: int.tryParse(_floorController.text),
          totalFloors: int.tryParse(_totalFloorsController.text),
        ));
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
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Listing Purpose ───────────────────────────────────
                    const WizardSectionLabel('Listing Purpose', required: true),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OptionChip(
                          label: 'Rent',
                          icon: Icons.key_rounded,
                          selected: draft.listingFor == ListingFor.rent,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    listingFor: ListingFor.rent),
                              ),
                        ),
                        OptionChip(
                          label: 'Sale',
                          icon: Icons.sell_rounded,
                          selected: draft.listingFor == ListingFor.sale,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    listingFor: ListingFor.sale),
                              ),
                        ),
                        OptionChip(
                          label: 'PG / Hostel',
                          icon: Icons.hotel_rounded,
                          selected: draft.listingFor == ListingFor.pgHostel,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    listingFor: ListingFor.pgHostel),
                              ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── Property Type ─────────────────────────────────────
                    const WizardSectionLabel('Property Type', required: true),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OptionChip(
                          label: 'Apartment',
                          icon: Icons.apartment_rounded,
                          selected:
                              draft.propertyType == PropertyType.apartment,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    propertyType: PropertyType.apartment),
                              ),
                        ),
                        OptionChip(
                          label: 'Villa',
                          icon: Icons.villa_rounded,
                          selected: draft.propertyType == PropertyType.villa,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    propertyType: PropertyType.villa),
                              ),
                        ),
                        OptionChip(
                          label: 'Independent House',
                          icon: Icons.house_rounded,
                          selected: draft.propertyType == PropertyType.house,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    propertyType: PropertyType.house),
                              ),
                        ),
                        OptionChip(
                          label: 'Plot / Land',
                          icon: Icons.landscape_rounded,
                          selected: draft.propertyType == PropertyType.plot,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    propertyType: PropertyType.plot),
                              ),
                        ),
                        OptionChip(
                          label: 'Commercial',
                          icon: Icons.business_rounded,
                          selected:
                              draft.propertyType == PropertyType.commercial,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    propertyType: PropertyType.commercial),
                              ),
                        ),
                        OptionChip(
                          label: 'PG / Hostel',
                          icon: Icons.bed_rounded,
                          selected: draft.propertyType == PropertyType.pg,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    propertyType: PropertyType.pg),
                              ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── BHK ───────────────────────────────────────────────
                    const WizardSectionLabel('BHK Configuration'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OptionChip(
                          label: 'Studio',
                          selected: draft.bhk == BhkType.studio,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(bhk: BhkType.studio),
                              ),
                        ),
                        OptionChip(
                          label: '1 BHK',
                          selected: draft.bhk == BhkType.one,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(bhk: BhkType.one),
                              ),
                        ),
                        OptionChip(
                          label: '2 BHK',
                          selected: draft.bhk == BhkType.two,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(bhk: BhkType.two),
                              ),
                        ),
                        OptionChip(
                          label: '3 BHK',
                          selected: draft.bhk == BhkType.three,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(bhk: BhkType.three),
                              ),
                        ),
                        OptionChip(
                          label: '4 BHK',
                          selected: draft.bhk == BhkType.four,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(bhk: BhkType.four),
                              ),
                        ),
                        OptionChip(
                          label: '5+ BHK',
                          selected: draft.bhk == BhkType.fivePlus,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(bhk: BhkType.fivePlus),
                              ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── Floor row ─────────────────────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: _NumberField(
                            controller: _floorController,
                            label: 'Floor No.',
                            hint: 'e.g. 3',
                            onChanged: (_) => _emit(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _NumberField(
                            controller: _totalFloorsController,
                            label: 'Total Floors',
                            hint: 'e.g. 10',
                            onChanged: (_) => _emit(context),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── Furnishing Status ─────────────────────────────────
                    const WizardSectionLabel('Furnishing Status'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OptionChip(
                          label: 'Unfurnished',
                          icon: Icons.chair_outlined,
                          selected: draft.furnishingStatus ==
                              FurnishingStatus.unfurnished,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    furnishingStatus:
                                        FurnishingStatus.unfurnished),
                              ),
                        ),
                        OptionChip(
                          label: 'Semi-Furnished',
                          icon: Icons.chair_rounded,
                          selected: draft.furnishingStatus ==
                              FurnishingStatus.semifurnished,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    furnishingStatus:
                                        FurnishingStatus.semifurnished),
                              ),
                        ),
                        OptionChip(
                          label: 'Fully Furnished',
                          icon: Icons.weekend_rounded,
                          selected: draft.furnishingStatus ==
                              FurnishingStatus.fullyfurnished,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    furnishingStatus:
                                        FurnishingStatus.fullyfurnished),
                              ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── Tenant Preference ─────────────────────────────────
                    const WizardSectionLabel('Tenant Preference'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OptionChip(
                          label: 'Anyone',
                          icon: Icons.people_alt_rounded,
                          selected:
                              draft.tenantPreference == TenantPreference.anyTenant,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    tenantPreference:
                                        TenantPreference.anyTenant),
                              ),
                        ),
                        OptionChip(
                          label: 'Family',
                          icon: Icons.family_restroom_rounded,
                          selected:
                              draft.tenantPreference == TenantPreference.family,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    tenantPreference: TenantPreference.family),
                              ),
                        ),
                        OptionChip(
                          label: 'Bachelor',
                          icon: Icons.person_rounded,
                          selected:
                              draft.tenantPreference == TenantPreference.bachelor,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    tenantPreference:
                                        TenantPreference.bachelor),
                              ),
                        ),
                        OptionChip(
                          label: 'Company',
                          icon: Icons.business_center_rounded,
                          selected:
                              draft.tenantPreference == TenantPreference.company,
                          onTap: () => context.read<AddListingBloc>().add(
                                const AddListingBasicUpdated(
                                    tenantPreference: TenantPreference.company),
                              ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── Listing Title ─────────────────────────────────────
                    const WizardSectionLabel('Listing Title (optional)'),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _titleController,
                      onChanged: (_) => _emit(context),
                      decoration: _inputDecoration(
                        'e.g. Spacious 2BHK near Metro',
                        prefixIcon: Icons.drive_file_rename_outline_rounded,
                      ),
                      textCapitalization: TextCapitalization.sentences,
                    ),
                  ],
                ),
              ),
            ),
            WizardBottomBar(
              onNext: draft.isStep1Valid
                  ? () => context
                      .read<AddListingBloc>()
                      .add(const AddListingStepAdvanced())
                  : null,
              nextLabel: 'Next: Pricing',
              isLoading: state.isLoading,
            ),
          ],
        );
      },
    );
  }
}

class _NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final ValueChanged<String> onChanged;

  const _NumberField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionLabel(label),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
                color: AppColors.secondaryGrayText, fontSize: 13),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
      ],
    );
  }
}

InputDecoration _inputDecoration(String hint, {IconData? prefixIcon}) =>
    InputDecoration(
      hintText: hint,
      hintStyle:
          const TextStyle(color: AppColors.secondaryGrayText, fontSize: 14),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 18, color: AppColors.secondaryGrayText)
          : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        borderSide: const BorderSide(color: AppColors.mainPurple, width: 1.5),
      ),
    );
