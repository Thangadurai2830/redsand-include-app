import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../../core/theme/app_colors.dart';
import '../../bloc/add_listing_bloc.dart';
import '../widgets/wizard_bottom_bar.dart';
import '../widgets/wizard_section_label.dart';

class Step4MediaPage extends StatelessWidget {
  const Step4MediaPage({super.key});

  static final _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddListingBloc, AddListingState>(
      builder: (context, state) {
        final draft = state.draft;
        final bloc = context.read<AddListingBloc>();
        final allPhotos = [...draft.uploadedPhotoUrls, ...draft.photoPaths];
        final allVideos = [...draft.uploadedVideoUrls, ...draft.videoPaths];
        final isUploading = state.status == AddListingStatus.uploadingMedia;

        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MediaInfo(
                        photoCount: allPhotos.length,
                        videoCount: allVideos.length),
                    const SizedBox(height: 20),
                    const WizardSectionLabel('Photos'),
                    const SizedBox(height: 10),
                    _PhotoGrid(
                      paths: allPhotos,
                      onAdd: () => _pickPhotos(context),
                      onRemove: (path) {
                        if (draft.photoPaths.contains(path)) {
                          bloc.add(AddListingPhotoRemoved(path));
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    const WizardSectionLabel('Videos (optional)'),
                    const SizedBox(height: 10),
                    if (allVideos.isEmpty)
                      _AddMediaButton(
                        label: 'Add a video walkthrough',
                        icon: Icons.videocam_outlined,
                        onTap: () => _pickVideo(context),
                      )
                    else
                      Column(
                        children: [
                          ...allVideos.map(
                            (v) => _VideoRow(
                              path: v,
                              onRemove: () {
                                if (draft.videoPaths.contains(v)) {
                                  bloc.add(AddListingVideoRemoved(v));
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          _AddMediaButton(
                            label: 'Add another video',
                            icon: Icons.videocam_outlined,
                            onTap: () => _pickVideo(context),
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    const _MediaTipsCard(),
                  ],
                ),
              ),
            ),
            WizardBottomBar(
              onNext: allPhotos.isNotEmpty && !isUploading
                  ? () => _onNext(context, state)
                  : null,
              nextLabel: 'Next: Location',
              isLoading: isUploading,
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickPhotos(BuildContext context) async {
    final List<XFile> picked = await _picker.pickMultiImage(imageQuality: 85);
    if (picked.isEmpty) return;
    if (!context.mounted) return;
    context
        .read<AddListingBloc>()
        .add(AddListingPhotosAdded(picked.map((x) => x.path).toList()));
  }

  Future<void> _pickVideo(BuildContext context) async {
    final XFile? picked = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 5),
    );
    if (picked == null) return;
    if (!context.mounted) return;
    context.read<AddListingBloc>().add(AddListingVideoAdded(picked.path));
  }

  void _onNext(BuildContext context, AddListingState state) {
    final draft = state.draft;
    // If there are local paths to upload and we have a listingId, upload first.
    // Otherwise just advance — upload will happen during final submission.
    if ((draft.photoPaths.isNotEmpty || draft.videoPaths.isNotEmpty) &&
        state.createdListing != null) {
      context.read<AddListingBloc>().add(
            AddListingMediaUploadRequested(state.createdListing!.id),
          );
    } else {
      context.read<AddListingBloc>().add(const AddListingStepAdvanced());
    }
  }
}

// ─── Media Info Banner ────────────────────────────────────────────────────────

class _MediaInfo extends StatelessWidget {
  final int photoCount;
  final int videoCount;

  const _MediaInfo({required this.photoCount, required this.videoCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softSkyBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.cyanBlue, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Add at least 3 photos. Listings with photos get 5× more views. '
              '${photoCount > 0 ? "$photoCount photo${photoCount != 1 ? 's' : ''}" : "No photos yet"}.'
              '${videoCount > 0 ? " $videoCount video${videoCount != 1 ? 's' : ''}." : ""}',
              style: const TextStyle(
                  color: AppColors.cyanBlue, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Photo Grid ───────────────────────────────────────────────────────────────

class _PhotoGrid extends StatelessWidget {
  final List<String> paths;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  const _PhotoGrid(
      {required this.paths, required this.onAdd, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: paths.length + 1,
      itemBuilder: (_, index) {
        if (index == paths.length) {
          return GestureDetector(
            onTap: onAdd,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.veryLightPurpleBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.lightLavender),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined,
                      color: AppColors.mainPurple, size: 28),
                  SizedBox(height: 4),
                  Text(
                    'Add Photo',
                    style: TextStyle(
                        color: AppColors.mainPurple,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          );
        }

        final path = paths[index];
        final isUrl = path.startsWith('http');

        return Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: isUrl
                  ? Image.network(path,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _PhotoError(index: index))
                  : Image.file(File(path),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _PhotoError(index: index)),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: () => onRemove(path),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 14),
                ),
              ),
            ),
            if (index == 0)
              Positioned(
                bottom: 4,
                left: 4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.mainPurple,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Cover',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PhotoError extends StatelessWidget {
  final int index;
  const _PhotoError({required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.veryLightPurpleBg,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.broken_image_outlined,
              color: AppColors.mainPurple, size: 28),
          Text(
            'Photo ${index + 1}',
            style: const TextStyle(
                color: AppColors.secondaryGrayText, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ─── Video Row ────────────────────────────────────────────────────────────────

class _VideoRow extends StatelessWidget {
  final String path;
  final VoidCallback onRemove;

  const _VideoRow({required this.path, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final name = path.split('/').last;
    final isUrl = path.startsWith('http');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.softSkyBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.play_circle_outline,
                color: AppColors.cyanBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isUrl ? 'Uploaded video' : name,
                  style: const TextStyle(
                      color: AppColors.primaryDarkText,
                      fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
                if (!isUrl)
                  const Text(
                    'Ready to upload',
                    style: TextStyle(
                        color: AppColors.secondaryGrayText, fontSize: 11),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline,
                color: Colors.redAccent, size: 20),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

// ─── Add Media Button ─────────────────────────────────────────────────────────

class _AddMediaButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _AddMediaButton(
      {required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.veryLightPurpleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.lightLavender),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.mainPurple, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.mainPurple,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Tips Card ────────────────────────────────────────────────────────────────

class _MediaTipsCard extends StatelessWidget {
  const _MediaTipsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Photo Tips',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.primaryDarkText),
          ),
          SizedBox(height: 8),
          _TipRow(
              icon: Icons.wb_sunny_outlined, text: 'Shoot in natural daylight'),
          _TipRow(
              icon: Icons.aspect_ratio_outlined,
              text: 'Use landscape orientation'),
          _TipRow(
              icon: Icons.home_outlined,
              text: 'Cover all rooms including kitchen & bathrooms'),
          _TipRow(
              icon: Icons.star_outline,
              text: 'First photo becomes the cover — make it count'),
        ],
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TipRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.secondaryGrayText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                  color: AppColors.secondaryGrayText, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
