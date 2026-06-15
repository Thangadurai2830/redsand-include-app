import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/create_listing_params.dart';
import '../../domain/entities/seller_listing_detail_entity.dart';
import '../../domain/entities/seller_listing_entity.dart';
import '../../domain/entities/seller_listing_status.dart';
import '../bloc/seller_listings_bloc.dart';
import '../../../../../core/widgets/api_image.dart';

class SellerManageListingPage extends StatefulWidget {
  final SellerListingEntity listing;

  const SellerManageListingPage({super.key, required this.listing});

  @override
  State<SellerManageListingPage> createState() =>
      _SellerManageListingPageState();
}

class _SellerManageListingPageState extends State<SellerManageListingPage> {
  late final TextEditingController _localityCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _bedroomsCtrl;
  late final TextEditingController _areaCtrl;

  bool _isDirty = false;

  // Pending images picked locally but not yet uploaded
  final List<XFile> _pendingImages = [];
  bool _isUploadingPhotos = false;
  int _uploadProgress = 0;

  @override
  void initState() {
    super.initState();
    _localityCtrl = TextEditingController(text: widget.listing.locality);
    _cityCtrl = TextEditingController(text: widget.listing.city);
    _priceCtrl =
        TextEditingController(text: widget.listing.price.toStringAsFixed(0));
    _bedroomsCtrl =
        TextEditingController(text: widget.listing.bedrooms.toString());
    _areaCtrl = TextEditingController(text: '');
    context
        .read<SellerListingsBloc>()
        .add(SellerListingDetailRequested(widget.listing.id));
  }

  @override
  void dispose() {
    _localityCtrl.dispose();
    _cityCtrl.dispose();
    _priceCtrl.dispose();
    _bedroomsCtrl.dispose();
    _areaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (picked.isEmpty || !mounted) return;
    setState(() => _pendingImages.addAll(picked));
  }

  void _removePending(int index) {
    setState(() => _pendingImages.removeAt(index));
  }

  Future<void> _savePhotos(BuildContext context) async {
    if (_pendingImages.isEmpty) return;
    final bloc = context.read<SellerListingsBloc>();
    setState(() {
      _isUploadingPhotos = true;
      _uploadProgress = 0;
    });
    final total = _pendingImages.length;
    for (int i = 0; i < total; i++) {
      if (!mounted) return;
      bloc.add(SellerListingMediaUploadRequested(
        UploadListingMediaParams(
          listingId: widget.listing.id,
          filePath: _pendingImages[i].path,
        ),
      ));
      // Small delay between uploads to avoid race conditions
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) setState(() => _uploadProgress = i + 1);
    }
    if (mounted) {
      setState(() {
        _pendingImages.clear();
        _isUploadingPhotos = false;
        _uploadProgress = 0;
      });
    }
  }

  void _onFieldChanged() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  void _save(BuildContext context) {
    context.read<SellerListingsBloc>().add(
          SellerListingUpdateRequested(
            UpdateListingParams(
              listingId: widget.listing.id,
              locality: _localityCtrl.text.trim(),
              city: _cityCtrl.text.trim(),
              price: double.tryParse(_priceCtrl.text),
              bhk: int.tryParse(_bedroomsCtrl.text),
              area: double.tryParse(_areaCtrl.text),
            ),
          ),
        );
    setState(() => _isDirty = false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SellerListingsBloc, SellerListingsState>(
      listenWhen: (prev, curr) =>
          prev.message != curr.message && curr.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message!),
            backgroundColor:
                state.message!.toLowerCase().contains('fail') ||
                        state.message!.toLowerCase().contains('error')
                    ? Colors.red.shade700
                    : AppColors.deepRoyalPurple,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
        context
            .read<SellerListingsBloc>()
            .add(const SellerListingsMessageCleared());

        final stillExists =
            state.listings.any((l) => l.id == widget.listing.id);
        if (!stillExists && mounted) {
          Navigator.of(context).pop(true);
        }

        final detail = state.selectedDetail;
        if (detail != null &&
            detail.id == widget.listing.id &&
            _areaCtrl.text.isEmpty) {
          _areaCtrl.text = detail.areaSqFt.toStringAsFixed(0);
        }
      },
      builder: (context, state) {
        final detail = state.selectedDetail?.id == widget.listing.id
            ? state.selectedDetail
            : null;
        final isSaving =
            state.mutationStatus == SellerListingMutationStatus.saving;
        final isDeleting =
            state.deletingListingIds.contains(widget.listing.id);

        if (detail != null && _areaCtrl.text.isEmpty) {
          _areaCtrl.text = detail.areaSqFt.toStringAsFixed(0);
        }

        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          appBar: AppBar(
            backgroundColor: AppColors.deepRoyalPurple,
            foregroundColor: Colors.white,
            title: const Text(
              'Manage Listing',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              if (_isDirty)
                TextButton(
                  onPressed: isSaving ? null : () => _save(context),
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'Save',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // ── Listing info card ──────────────────────────────────────
              _ListingInfoCard(listing: widget.listing, detail: detail),
              const SizedBox(height: 20),

              // ── Photos section ────────────────────────────────────────
              const _SectionLabel('Photos'),
              const SizedBox(height: 12),
              _PhotoGrid(
                listing: widget.listing,
                detail: detail,
                pendingImages: _pendingImages,
                isUploadingPhotos: _isUploadingPhotos,
                uploadProgress: _uploadProgress,
                onPickImages: _pickImages,
                onRemovePending: _removePending,
                onSavePhotos: () => _savePhotos(context),
              ),
              const SizedBox(height: 20),

              // ── Edit form ─────────────────────────────────────────────
              const _SectionLabel('Edit Listing Details'),
              const SizedBox(height: 12),
              _EditForm(
                localityCtrl: _localityCtrl,
                cityCtrl: _cityCtrl,
                priceCtrl: _priceCtrl,
                bedroomsCtrl: _bedroomsCtrl,
                areaCtrl: _areaCtrl,
                onChanged: _onFieldChanged,
              ),
              const SizedBox(height: 24),
              const _SectionLabel('Status Actions'),
              const SizedBox(height: 12),
              _StatusActions(
                listing: widget.listing,
                isBusy: isSaving,
              ),
              const SizedBox(height: 24),
              _DeleteCard(
                listingId: widget.listing.id,
                isDeleting: isDeleting,
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Listing info card (non-editable summary) ─────────────────────────────────

class _ListingInfoCard extends StatelessWidget {
  final SellerListingEntity listing;
  final SellerListingDetailEntity? detail;

  const _ListingInfoCard({required this.listing, required this.detail});

  @override
  Widget build(BuildContext context) {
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
              _StatusBadge(status: listing.status),
              if (listing.isFeatured) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.mainPurple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text('Featured',
                      style: TextStyle(
                          color: AppColors.mainPurple,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            listing.title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${listing.locality}, ${listing.city}',
            style:
                const TextStyle(color: AppColors.secondaryGrayText, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoPill(
                  icon: Icons.currency_rupee,
                  label: '₹${_fmtPrice(listing.price)}'),
              _InfoPill(
                  icon: Icons.bed_outlined,
                  label: '${listing.bedrooms} bed'),
              if (detail != null)
                _InfoPill(
                    icon: Icons.straighten_outlined,
                    label:
                        '${detail!.areaSqFt.toStringAsFixed(0)} sq.ft'),
              _InfoPill(
                  icon: Icons.group_outlined,
                  label: '${listing.interestedBuyersCount} leads'),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtPrice(double price) {
    if (price >= 10000000) return '${(price / 10000000).toStringAsFixed(1)}Cr';
    if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }
}

// ─── Photo grid ───────────────────────────────────────────────────────────────

class _PhotoGrid extends StatelessWidget {
  final SellerListingEntity listing;
  final SellerListingDetailEntity? detail;
  final List<XFile> pendingImages;
  final bool isUploadingPhotos;
  final int uploadProgress;
  final VoidCallback onPickImages;
  final void Function(int index) onRemovePending;
  final VoidCallback onSavePhotos;

  const _PhotoGrid({
    required this.listing,
    required this.detail,
    required this.pendingImages,
    required this.isUploadingPhotos,
    required this.uploadProgress,
    required this.onPickImages,
    required this.onRemovePending,
    required this.onSavePhotos,
  });

  @override
  Widget build(BuildContext context) {
    final uploaded = detail?.media
            .where((m) => m.type.toUpperCase() == 'IMAGE')
            .toList() ??
        [];
    final hasPending = pendingImages.isNotEmpty;
    final totalUploaded = uploaded.length;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Text(
                '$totalUploaded photo${totalUploaded == 1 ? '' : 's'} uploaded',
                style: const TextStyle(
                    color: AppColors.secondaryGrayText, fontSize: 13),
              ),
              const Spacer(),
              // Add button
              GestureDetector(
                onTap: isUploadingPhotos ? null : onPickImages,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.mainPurple,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                          size: 15, color: Colors.white),
                      SizedBox(width: 5),
                      Text('Add Photos',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Photo grid
          if (uploaded.isNotEmpty || pendingImages.isNotEmpty) ...[
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: uploaded.length + pendingImages.length,
              itemBuilder: (_, i) {
                if (i < uploaded.length) {
                  return _UploadedPhotoCell(
                    media: uploaded[i],
                    listingId: listing.id,
                    isFirst: i == 0,
                  );
                } else {
                  final pi = i - uploaded.length;
                  return _PendingPhotoCell(
                    file: pendingImages[pi],
                    onRemove: () => onRemovePending(pi),
                  );
                }
              },
            ),
          ] else ...[
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  Icon(Icons.photo_library_outlined,
                      size: 40, color: AppColors.borderGray),
                  const SizedBox(height: 8),
                  const Text(
                    'No photos yet\nTap "Add Photos" to get started',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.secondaryGrayText,
                        fontSize: 13,
                        height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Save photos button
          if (hasPending) ...[
            const SizedBox(height: 14),
            if (isUploadingPhotos)
              Column(
                children: [
                  LinearProgressIndicator(
                    value: pendingImages.isNotEmpty
                        ? uploadProgress / (uploadProgress + pendingImages.length)
                        : 1.0,
                    backgroundColor: AppColors.lightGrayBg,
                    valueColor: const AlwaysStoppedAnimation(AppColors.mainPurple),
                    borderRadius: BorderRadius.circular(4),
                    minHeight: 6,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Uploading $uploadProgress of ${uploadProgress + pendingImages.length}…',
                    style: const TextStyle(
                        color: AppColors.secondaryGrayText, fontSize: 12),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onSavePhotos,
                  icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: Text(
                      'Save ${pendingImages.length} Photo${pendingImages.length == 1 ? '' : 's'}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _UploadedPhotoCell extends StatelessWidget {
  final SellerListingMediaEntity media;
  final String listingId;
  final bool isFirst;

  const _UploadedPhotoCell({
    required this.media,
    required this.listingId,
    required this.isFirst,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: ApiImage(
            url: media.url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: AppColors.veryLightPurpleBg,
              child: const Icon(Icons.broken_image_outlined,
                  color: AppColors.mainPurple),
            ),
          ),
        ),
        // "Cover" label on first image
        if (isFirst)
          Positioned(
            bottom: 4,
            left: 4,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text('Cover',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        // Delete button
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: () => _confirmDelete(context),
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Photo',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Remove this photo from the listing?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<SellerListingsBloc>().add(
                    SellerListingMediaDeleteRequested(
                      DeleteListingMediaParams(
                        listingId: listingId,
                        mediaId: media.id,
                      ),
                    ),
                  );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _PendingPhotoCell extends StatelessWidget {
  final XFile file;
  final VoidCallback onRemove;

  const _PendingPhotoCell({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            File(file.path),
            fit: BoxFit.cover,
          ),
        ),
        // Pending badge
        Positioned(
          bottom: 4,
          left: 4,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.orange.shade700.withOpacity(0.85),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('Pending',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
          ),
        ),
        // Remove button
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.red.shade600,
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Edit Form ────────────────────────────────────────────────────────────────

class _EditForm extends StatelessWidget {
  final TextEditingController localityCtrl;
  final TextEditingController cityCtrl;
  final TextEditingController priceCtrl;
  final TextEditingController bedroomsCtrl;
  final TextEditingController areaCtrl;
  final VoidCallback onChanged;

  const _EditForm({
    required this.localityCtrl,
    required this.cityCtrl,
    required this.priceCtrl,
    required this.bedroomsCtrl,
    required this.areaCtrl,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Field(
                  label: 'Locality',
                  controller: localityCtrl,
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Field(
                  label: 'City',
                  controller: cityCtrl,
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Field(
                  label: 'Price (₹)',
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Field(
                  label: 'Bedrooms',
                  controller: bedroomsCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Field(
            label: 'Area (sq.ft)',
            controller: areaCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => onChanged(),
          ),
        ],
      ),
    );
  }
}

// ─── Status Actions ───────────────────────────────────────────────────────────

class _StatusActions extends StatelessWidget {
  final SellerListingEntity listing;
  final bool isBusy;

  const _StatusActions({required this.listing, required this.isBusy});

  @override
  Widget build(BuildContext context) {
    final status = listing.status;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StatusBadge(status: status),
              const SizedBox(width: 10),
              const Text(
                'Current status',
                style: TextStyle(
                    color: AppColors.secondaryGrayText, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (status == SellerListingStatus.approved) ...[
            _ActionButton(
              label: 'Mark as Sold',
              icon: Icons.check_circle_outline,
              color: AppColors.mintGreen,
              isBusy: isBusy,
              onTap: () => _confirm(
                context,
                title: 'Mark as Sold',
                body:
                    'This will remove the listing from active search. Continue?',
                onConfirm: () => _updateStatus(context, 'SOLD'),
              ),
            ),
            const SizedBox(height: 10),
            _ActionButton(
              label: 'Unpublish',
              icon: Icons.visibility_off_outlined,
              color: AppColors.secondaryGrayText,
              outlined: true,
              isBusy: isBusy,
              onTap: () => _confirm(
                context,
                title: 'Unpublish Listing',
                body:
                    'Move this listing back to Draft so it no longer appears in search?',
                onConfirm: () => _updateStatus(context, 'DRAFT'),
              ),
            ),
          ] else if (status == SellerListingStatus.sold) ...[
            _ActionButton(
              label: 'Re-publish Listing',
              icon: Icons.refresh_rounded,
              color: AppColors.cyanBlue,
              isBusy: isBusy,
              onTap: () => _updateStatus(context, 'APPROVED'),
            ),
          ] else if (status == SellerListingStatus.draft) ...[
            _ActionButton(
              label: 'Request Approval',
              icon: Icons.send_outlined,
              color: AppColors.mainPurple,
              isBusy: isBusy,
              onTap: () => _updateStatus(context, 'PENDING'),
            ),
          ] else if (status == SellerListingStatus.flagged) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.flag_outlined, color: Colors.orange, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This listing has been flagged for review. Our team will contact you.',
                      style: TextStyle(
                          color: AppColors.primaryDarkText,
                          fontSize: 13,
                          height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (status == SellerListingStatus.pending) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.softSkyBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.hourglass_top_rounded,
                      color: AppColors.cyanBlue, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your listing is under review. We\'ll notify you once it\'s approved.',
                      style: TextStyle(
                          color: AppColors.primaryDarkText,
                          fontSize: 13,
                          height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _updateStatus(BuildContext context, String status) {
    context.read<SellerListingsBloc>().add(
          SellerListingUpdateRequested(
            UpdateListingParams(listingId: listing.id),
          ),
        );
  }

  void _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required VoidCallback onConfirm,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.mainPurple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

// ─── Delete Card ─────────────────────────────────────────────────────────────

class _DeleteCard extends StatelessWidget {
  final String listingId;
  final bool isDeleting;

  const _DeleteCard({required this.listingId, required this.isDeleting});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.red.shade100),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.delete_outline_rounded,
                    color: Colors.red.shade400),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delete Listing',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDarkText),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Permanently removes this listing and all its data.',
                      style: TextStyle(
                          color: AppColors.secondaryGrayText,
                          fontSize: 13,
                          height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isDeleting ? null : () => _confirmDelete(context),
              icon: isDeleting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.red),
                    )
                  : const Icon(Icons.delete_forever_outlined, size: 18),
              label: Text(isDeleting ? 'Deleting…' : 'Delete Listing'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade600,
                side: BorderSide(color: Colors.red.shade300),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Listing',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text(
          'This will permanently delete the listing and cannot be undone. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context
                  .read<SellerListingsBloc>()
                  .add(SellerListingDeleteRequested(listingId));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ─── Shared small widgets ─────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: AppColors.primaryDarkText,
        ),
      );
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final List<TextInputFormatter> inputFormatters;
  final ValueChanged<String>? onChanged;

  const _Field({
    required this.label,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.inputFormatters = const [],
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.lightGrayBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.mainPurple, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.lightGrayBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.secondaryGrayText),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.primaryDarkText)),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool outlined;
  final bool isBusy;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.isBusy,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    if (outlined) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: isBusy ? null : onTap,
          icon: Icon(icon),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color.withOpacity(0.5)),
            minimumSize: const Size.fromHeight(48),
            shape: shape,
          ),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: isBusy ? null : onTap,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: shape,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final SellerListingStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _statusColor(status).withOpacity(0.92),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

Color _statusColor(SellerListingStatus status) => switch (status) {
      SellerListingStatus.draft => AppColors.secondaryGrayText,
      SellerListingStatus.pending => AppColors.cyanBlue,
      SellerListingStatus.approved => AppColors.mintGreen,
      SellerListingStatus.flagged => Colors.deepOrange,
      SellerListingStatus.sold => AppColors.mainPurple,
    };
