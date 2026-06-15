import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../owner/add_listing/domain/entities/add_listing_draft_entity.dart';
import '../../../owner/add_listing/presentation/bloc/add_listing_bloc.dart';
import '../../../owner/add_listing/presentation/pages/widgets/wizard_bottom_bar.dart';
import '../../../owner/add_listing/presentation/pages/widgets/wizard_section_label.dart';

class SellerAddListingStep6PublishPage extends StatelessWidget {
  const SellerAddListingStep6PublishPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddListingBloc, AddListingState>(
      builder: (context, state) {
        final draft = state.draft;
        final bloc = context.read<AddListingBloc>();
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ReviewBanner(),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Expanded(
                          child: WizardSectionLabel('Property Description'),
                        ),
                        _AiGenerateButton(
                          isLoading:
                              state.status == AddListingStatus.generatingAi,
                          onTap: () => bloc
                              .add(const AddListingAiDescriptionRequested()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _DescriptionField(
                      initialValue: draft.aiDescription,
                      onChanged: (v) =>
                          bloc.add(AddListingDescriptionEdited(v)),
                    ),
                    const SizedBox(height: 20),
                    const WizardSectionLabel('Review Summary'),
                    const SizedBox(height: 12),
                    _ReviewSection(
                      title: 'Basic Info',
                      step: 0,
                      isValid: draft.isStep1Valid,
                      rows: [
                        if (draft.propertyType != null)
                          _ReviewRow('Type', _propTypeLabel(draft.propertyType!)),
                        _ReviewRow('Purpose', _purposeLabel(draft.listingFor)),
                        if (draft.bhk != null)
                          _ReviewRow('BHK', _bhkLabel(draft.bhk!)),
                        if (draft.furnishingStatus != null)
                          _ReviewRow(
                              'Furnishing', _furnishLabel(draft.furnishingStatus!)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _ReviewSection(
                      title: 'Pricing',
                      step: 1,
                      isValid: draft.isStep2Valid,
                      rows: [
                        if (draft.rent != null)
                          _ReviewRow(
                            draft.listingFor == ListingFor.sale
                                ? 'Price'
                                : 'Rent',
                            draft.listingFor == ListingFor.sale
                                ? '₹${draft.rent!.toStringAsFixed(0)}'
                                : '₹${draft.rent!.toStringAsFixed(0)}/mo',
                          ),
                        if (draft.deposit != null)
                          _ReviewRow('Deposit',
                              '₹${draft.deposit!.toStringAsFixed(0)}'),
                        if (draft.maintenanceCharges != null &&
                            draft.maintenanceCharges! > 0)
                          _ReviewRow('Maintenance',
                              '₹${draft.maintenanceCharges!.toStringAsFixed(0)}/mo'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _ReviewSection(
                      title: 'Amenities',
                      step: 2,
                      isValid: true,
                      rows: draft.allAmenities.isEmpty
                          ? [const _ReviewRow('Amenities', 'None selected')]
                          : [_ReviewRow('', draft.allAmenities.join(', '))],
                    ),
                    const SizedBox(height: 10),
                    _ReviewSection(
                      title: 'Media',
                      step: 3,
                      isValid: draft.isStep4Valid,
                      rows: [
                        _ReviewRow('Photos',
                            '${draft.uploadedPhotoUrls.length + draft.photoPaths.length} added'),
                        _ReviewRow('Videos',
                            '${draft.uploadedVideoUrls.length + draft.videoPaths.length} added'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _ReviewSection(
                      title: 'Location',
                      step: 4,
                      isValid: draft.isStep5Valid,
                      rows: [
                        if (draft.address != null && draft.address!.isNotEmpty)
                          _ReviewRow('Address', draft.address!),
                        if (draft.locality != null &&
                            draft.locality!.isNotEmpty)
                          _ReviewRow('Locality', draft.locality!),
                        if (draft.city != null && draft.city!.isNotEmpty)
                          _ReviewRow('City', draft.city!),
                        if (draft.state != null && draft.state!.isNotEmpty)
                          _ReviewRow('State', draft.state!),
                        if (draft.pincode != null &&
                            draft.pincode!.isNotEmpty)
                          _ReviewRow('Pincode', draft.pincode!),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _ModerationNote(),
                  ],
                ),
              ),
            ),
            WizardBottomBar(
              onNext: state.status == AddListingStatus.loading
                  ? null
                  : () => bloc.add(const AddListingSubmitted()),
              nextLabel: 'Submit Listing',
              isLoading: state.status == AddListingStatus.loading,
            ),
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _ReviewBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(Icons.checklist_rounded, color: Colors.white, size: 32),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Almost there!',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 4),
                Text(
                  'Review your listing and tap Submit. Our AI can write the description for you.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AiGenerateButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _AiGenerateButton({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          gradient: AppColors.ctaGradient,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            else
              const Icon(Icons.auto_awesome, size: 13, color: Colors.white),
            const SizedBox(width: 5),
            const Text(
              'Generate',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _DescriptionField extends StatefulWidget {
  final String initialValue;
  final ValueChanged<String> onChanged;

  const _DescriptionField(
      {required this.initialValue, required this.onChanged});

  @override
  State<_DescriptionField> createState() => _DescriptionFieldState();
}

class _DescriptionFieldState extends State<_DescriptionField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(_DescriptionField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _controller.text) {
      _controller.text = widget.initialValue;
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      maxLines: 6,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText:
            'Describe your property — or tap Generate to let AI write it.',
        hintStyle:
            const TextStyle(color: AppColors.secondaryGrayText),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(14),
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
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  final String title;
  final int step;
  final bool isValid;
  final List<_ReviewRow> rows;

  const _ReviewSection({
    required this.title,
    required this.step,
    required this.isValid,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isValid
              ? AppColors.borderGray
              : Colors.redAccent.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                Icon(
                  isValid ? Icons.check_circle_outline : Icons.error_outline,
                  size: 18,
                  color: isValid ? AppColors.mintGreen : Colors.redAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDarkText)),
                ),
                GestureDetector(
                  onTap: () => context
                      .read<AddListingBloc>()
                      .add(AddListingStepJumped(step)),
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                        color: AppColors.mainPurple,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          if (rows.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.borderGray),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(children: rows),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty)
            SizedBox(
              width: 100,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.secondaryGrayText, fontSize: 13)),
            ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: AppColors.primaryDarkText, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _ModerationNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softSkyBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What happens after you submit?',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDarkText),
          ),
          SizedBox(height: 10),
          _NoteRow(
            icon: Icons.check_circle_outline,
            color: AppColors.mintGreen,
            text: 'Approved — Your listing goes live immediately.',
          ),
          SizedBox(height: 6),
          _NoteRow(
            icon: Icons.flag_outlined,
            color: Colors.orange,
            text:
                'Flagged — Sent to admin review queue for manual inspection.',
          ),
        ],
      ),
    );
  }
}

class _NoteRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _NoteRow(
      {required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  color: AppColors.primaryDarkText, fontSize: 13)),
        ),
      ],
    );
  }
}

// ── Label helpers ──────────────────────────────────────────────────────────────

String _propTypeLabel(PropertyType v) {
  switch (v) {
    case PropertyType.apartment:
      return 'Apartment';
    case PropertyType.villa:
      return 'Villa';
    case PropertyType.house:
      return 'Independent House';
    case PropertyType.plot:
      return 'Plot / Land';
    case PropertyType.commercial:
      return 'Commercial';
    case PropertyType.pg:
      return 'PG / Hostel';
  }
}

String _purposeLabel(ListingFor v) {
  switch (v) {
    case ListingFor.rent:
      return 'Rent';
    case ListingFor.sale:
      return 'Sale';
    case ListingFor.pgHostel:
      return 'PG / Hostel';
  }
}

String _bhkLabel(BhkType v) {
  switch (v) {
    case BhkType.studio:
      return 'Studio';
    case BhkType.one:
      return '1 BHK';
    case BhkType.two:
      return '2 BHK';
    case BhkType.three:
      return '3 BHK';
    case BhkType.four:
      return '4 BHK';
    case BhkType.fivePlus:
      return '5+ BHK';
  }
}

String _furnishLabel(FurnishingStatus v) {
  switch (v) {
    case FurnishingStatus.unfurnished:
      return 'Unfurnished';
    case FurnishingStatus.semifurnished:
      return 'Semi-Furnished';
    case FurnishingStatus.fullyfurnished:
      return 'Fully Furnished';
  }
}
