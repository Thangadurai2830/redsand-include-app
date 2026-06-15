import 'dart:io';

import '../../../../../core/widgets/api_image.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/owner_listing_entity.dart';
import '../../shared/widgets/owner_nav_bar.dart';
import '../../domain/entities/owner_listing_status.dart';
import '../bloc/manage_listing_bloc.dart';

class ManageListingPage extends StatelessWidget {
  final OwnerListingEntity listing;

  const ManageListingPage({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<ManageListingBloc>(param1: listing),
      child: const _ManageListingView(),
    );
  }
}

class _ManageListingView extends StatefulWidget {
  const _ManageListingView();

  @override
  State<_ManageListingView> createState() => _ManageListingViewState();
}

class _ManageListingViewState extends State<_ManageListingView> {
  final List<XFile> _pendingImages = [];
  bool _isUploadingPhotos = false;
  int _uploadProgress = 0;

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (picked.isEmpty || !mounted) return;
    setState(() => _pendingImages.addAll(picked));
  }

  void _removePending(int index) =>
      setState(() => _pendingImages.removeAt(index));

  Future<void> _savePhotos(BuildContext context) async {
    if (_pendingImages.isEmpty) return;
    final bloc = context.read<ManageListingBloc>();
    setState(() {
      _isUploadingPhotos = true;
      _uploadProgress = 0;
    });
    final total = _pendingImages.length;
    for (int i = 0; i < total; i++) {
      if (!mounted) return;
      bloc.add(ManageListingMediaUploadRequested(_pendingImages[i].path));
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ManageListingBloc, ManageListingState>(
      listenWhen: (prev, curr) =>
          (prev.message != curr.message && curr.message != null) ||
          curr.navigateBack != prev.navigateBack ||
          (prev.status != curr.status &&
              curr.status == ManageListingStatus.deleted),
      listener: (context, state) {
        if (state.navigateBack || state.status == ManageListingStatus.deleted) {
          if (state.message != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message!),
                backgroundColor: AppColors.deepRoyalPurple,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              ),
            );
          }
          Navigator.of(context).pop(true);
          return;
        }
        if (state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message!),
              backgroundColor: state.status == ManageListingStatus.failure
                  ? Colors.red.shade700
                  : AppColors.deepRoyalPurple,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            ),
          );
        }
        context
            .read<ManageListingBloc>()
            .add(const ManageListingMessageCleared());
      },
      builder: (context, state) {
        final isBusy = state.isSaving;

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
              if (state.isDirty)
                TextButton(
                  onPressed: isBusy
                      ? null
                      : () => context
                          .read<ManageListingBloc>()
                          .add(const ManageListingSaved()),
                  child: isBusy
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
          bottomNavigationBar: const OwnerNavBar(activeTab: OwnerTab.home),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _ListingInfoCard(listing: state.listing),
              const SizedBox(height: 20),
              const _SectionLabel('Photos'),
              const SizedBox(height: 12),
              _OwnerPhotoGrid(
                listing: state.listing,
                pendingImages: _pendingImages,
                isUploadingPhotos: _isUploadingPhotos,
                uploadProgress: _uploadProgress,
                onPickImages: _pickImages,
                onRemovePending: _removePending,
                onSavePhotos: () => _savePhotos(context),
              ),
              const SizedBox(height: 20),
              const _SectionLabel('Edit Listing Details'),
              const SizedBox(height: 12),
              _EditForm(state: state),
              const SizedBox(height: 24),
              const _SectionLabel('Status Actions'),
              const SizedBox(height: 12),
              _StatusActions(state: state),
              const SizedBox(height: 24),
              _DeleteCard(state: state),
            ],
          ),
        );
      },
    );
  }
}

// ─── Listing info card ────────────────────────────────────────────────────────

class _ListingInfoCard extends StatelessWidget {
  final OwnerListingEntity listing;
  const _ListingInfoCard({required this.listing});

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
            ],
          ),
          const SizedBox(height: 10),
          Text(listing.title,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDarkText)),
          const SizedBox(height: 4),
          Text('${listing.locality}, ${listing.city}',
              style: const TextStyle(
                  color: AppColors.secondaryGrayText, fontSize: 13)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoPill(
                  icon: Icons.currency_rupee,
                  label: '₹${listing.price.toStringAsFixed(0)}/mo'),
              _InfoPill(
                  icon: Icons.bed_outlined,
                  label: '${listing.bedrooms} bed'),
              _InfoPill(
                  icon: Icons.straighten_outlined,
                  label: '${listing.areaSqft.toStringAsFixed(0)} sq.ft'),
              _InfoPill(
                  icon: Icons.group_outlined,
                  label: '${listing.interestedBuyersCount} leads'),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Owner photo grid ─────────────────────────────────────────────────────────

class _OwnerPhotoGrid extends StatelessWidget {
  final OwnerListingEntity listing;
  final List<XFile> pendingImages;
  final bool isUploadingPhotos;
  final int uploadProgress;
  final VoidCallback onPickImages;
  final void Function(int) onRemovePending;
  final VoidCallback onSavePhotos;

  const _OwnerPhotoGrid({
    required this.listing,
    required this.pendingImages,
    required this.isUploadingPhotos,
    required this.uploadProgress,
    required this.onPickImages,
    required this.onRemovePending,
    required this.onSavePhotos,
  });

  @override
  Widget build(BuildContext context) {
    final uploaded = listing.media;
    final hasPending = pendingImages.isNotEmpty;
    final totalCount = uploaded.length + pendingImages.length;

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
          Row(
            children: [
              Text(
                uploaded.isEmpty
                    ? 'No photos yet'
                    : '${uploaded.length} photo${uploaded.length == 1 ? '' : 's'} uploaded',
                style: const TextStyle(
                    color: AppColors.secondaryGrayText, fontSize: 13),
              ),
              const Spacer(),
              GestureDetector(
                onTap: isUploadingPhotos ? null : onPickImages,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
          if (totalCount > 0) ...[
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
              itemCount: totalCount,
              itemBuilder: (_, i) {
                if (i < uploaded.length) {
                  final m = uploaded[i];
                  return _OwnerUploadedCell(
                    imageUrl: m.url,
                    isCover: i == 0,
                    onDelete: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Delete Photo?'),
                          content: const Text(
                              'This photo will be permanently removed.'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel')),
                            TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Delete',
                                    style: TextStyle(color: Colors.red))),
                          ],
                        ),
                      );
                      if (confirm == true && context.mounted) {
                        context.read<ManageListingBloc>().add(
                            ManageListingMediaDeleteRequested(m.id));
                      }
                    },
                  );
                }
                final pi = i - uploaded.length;
                return _PendingCell(
                  file: pendingImages[pi],
                  onRemove: () => onRemovePending(pi),
                );
              },
            ),
          ] else ...[
            const SizedBox(height: 20),
            const Center(
              child: Column(
                children: [
                  Icon(Icons.photo_library_outlined,
                      size: 40, color: AppColors.borderGray),
                  SizedBox(height: 8),
                  Text(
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
          if (hasPending) ...[
            const SizedBox(height: 14),
            if (isUploadingPhotos)
              Column(
                children: [
                  LinearProgressIndicator(
                    value: pendingImages.isNotEmpty
                        ? uploadProgress /
                            (uploadProgress + pendingImages.length)
                        : 1.0,
                    backgroundColor: AppColors.lightGrayBg,
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.mainPurple),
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

class _OwnerUploadedCell extends StatelessWidget {
  final String imageUrl;
  final bool isCover;
  final VoidCallback onDelete;

  const _OwnerUploadedCell({
    required this.imageUrl,
    required this.isCover,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: ApiImage(
            url: imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: AppColors.veryLightPurpleBg,
              child: const Icon(Icons.home_outlined, color: AppColors.mainPurple),
            ),
          ),
        ),
        if (isCover)
          Positioned(
            bottom: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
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
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onDelete,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  shape: BoxShape.circle),
              child: const Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _PendingCell extends StatelessWidget {
  final XFile file;
  final VoidCallback onRemove;
  const _PendingCell({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(File(file.path), fit: BoxFit.cover),
        ),
        Positioned(
          bottom: 4,
          left: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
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
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                  color: Colors.red.shade600, shape: BoxShape.circle),
              child: const Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Edit Form ────────────────────────────────────────────────────────────────

class _EditForm extends StatefulWidget {
  final ManageListingState state;

  const _EditForm({required this.state});

  @override
  State<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends State<_EditForm> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _localityCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _bedroomsCtrl;
  late final TextEditingController _areaCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.state;
    _titleCtrl = TextEditingController(text: s.title);
    _localityCtrl = TextEditingController(text: s.locality);
    _cityCtrl = TextEditingController(text: s.city);
    _priceCtrl = TextEditingController(text: s.price.toStringAsFixed(0));
    _bedroomsCtrl = TextEditingController(text: s.bedrooms.toString());
    _areaCtrl = TextEditingController(text: s.areaSqft.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _localityCtrl.dispose();
    _cityCtrl.dispose();
    _priceCtrl.dispose();
    _bedroomsCtrl.dispose();
    _areaCtrl.dispose();
    super.dispose();
  }

  void _notify() {
    context.read<ManageListingBloc>().add(ManageListingFieldChanged(
          title: _titleCtrl.text.trim(),
          locality: _localityCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          price: double.tryParse(_priceCtrl.text) ?? widget.state.price,
          bedrooms: int.tryParse(_bedroomsCtrl.text) ?? widget.state.bedrooms,
          areaSqft: double.tryParse(_areaCtrl.text) ?? widget.state.areaSqft,
        ));
  }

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
          _Field(
            label: 'Title',
            controller: _titleCtrl,
            onChanged: (_) => _notify(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Field(
                  label: 'Locality',
                  controller: _localityCtrl,
                  onChanged: (_) => _notify(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Field(
                  label: 'City',
                  controller: _cityCtrl,
                  onChanged: (_) => _notify(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Field(
                  label: 'Rent (₹/mo)',
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => _notify(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Field(
                  label: 'Bedrooms',
                  controller: _bedroomsCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => _notify(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Field(
            label: 'Area (sq.ft)',
            controller: _areaCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => _notify(),
          ),
        ],
      ),
    );
  }
}

// ─── Status Actions ───────────────────────────────────────────────────────────

class _StatusActions extends StatelessWidget {
  final ManageListingState state;

  const _StatusActions({required this.state});

  @override
  Widget build(BuildContext context) {
    final isBusy = state.isSaving;
    final currentStatus = state.listing.status;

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
              _StatusBadge(status: currentStatus),
              const SizedBox(width: 10),
              const Text(
                'Current status',
                style:
                    TextStyle(color: AppColors.secondaryGrayText, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (currentStatus != OwnerListingStatus.rented)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isBusy
                    ? null
                    : () => _confirm(
                          context,
                          title: 'Mark as Rented',
                          body:
                              'This will remove the listing from active search. Continue?',
                          onConfirm: () => context
                              .read<ManageListingBloc>()
                              .add(const ManageListingStatusChanged(
                                  OwnerListingStatus.rented)),
                        ),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Mark as Rented'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.mintGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          if (currentStatus == OwnerListingStatus.rented) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isBusy
                    ? null
                    : () => context.read<ManageListingBloc>().add(
                        const ManageListingStatusChanged(
                            OwnerListingStatus.approved)),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Re-publish Listing'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cyanBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
          if (currentStatus != OwnerListingStatus.draft &&
              currentStatus != OwnerListingStatus.rented) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isBusy
                    ? null
                    : () => _confirm(
                          context,
                          title: 'Unpublish Listing',
                          body:
                              'Move this listing back to Draft so it no longer appears in search?',
                          onConfirm: () => context
                              .read<ManageListingBloc>()
                              .add(const ManageListingStatusChanged(
                                  OwnerListingStatus.draft)),
                        ),
                icon: const Icon(Icons.visibility_off_outlined),
                label: const Text('Unpublish'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondaryGrayText,
                  side: const BorderSide(color: AppColors.borderGray),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ],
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
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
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
  final ManageListingState state;

  const _DeleteCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final isDeleting = state.status == ManageListingStatus.deleting;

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
                  .read<ManageListingBloc>()
                  .add(const ManageListingDeleteRequested());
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

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppColors.primaryDarkText,
      ),
    );
  }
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
          borderSide: const BorderSide(color: AppColors.mainPurple, width: 1.5),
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

class _StatusBadge extends StatelessWidget {
  final OwnerListingStatus status;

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
