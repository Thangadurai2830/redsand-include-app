import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../bloc/profile/company_profile_bloc.dart';

class CompanyProfilePage extends StatelessWidget {
  const CompanyProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CompanyProfileBloc, CompanyProfileState>(
      listenWhen: (p, c) =>
          p.successMessage != c.successMessage && c.successMessage != null ||
          p.errorMessage != c.errorMessage && c.errorMessage != null,
      listener: (context, state) {
        final msg = state.successMessage ?? state.errorMessage;
        if (msg != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(msg)));
        }
      },
      builder: (context, state) {
        if (state.status == CompanyProfileStatus.loading) {
          return const Center(
              child: CircularProgressIndicator(color: AppColors.mainPurple));
        }
        if (!state.hasProfile) {
          return _NoProfileView(
            onCreateTap: () => _showProfileForm(context, state),
          );
        }
        final p = state.profile!;
        return RefreshIndicator(
          onRefresh: () async {
            context
                .read<CompanyProfileBloc>()
                .add(const CompanyProfileLoadRequested());
          },
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _ProfileHeader(
                name: p.name,
                logo: p.logo,
                isVerified: p.isVerified,
              ),
              const SizedBox(height: 20),
              _InfoTile(label: 'RERA ID', value: p.reraId.isEmpty ? '—' : p.reraId),
              const SizedBox(height: 12),
              _InfoTile(label: 'User ID', value: p.userId),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: state.isLoading
                      ? null
                      : () => _showProfileForm(context, state),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profile'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showProfileForm(BuildContext context, CompanyProfileState state) {
    final nameCtrl =
        TextEditingController(text: state.profile?.name ?? '');
    final reraCtrl =
        TextEditingController(text: state.profile?.reraId ?? '');
    final logoCtrl =
        TextEditingController(text: state.profile?.logo ?? '');
    final isEdit = state.hasProfile;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEdit ? 'Edit Profile' : 'Create Profile',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            _FormField(controller: nameCtrl, label: 'Company Name'),
            const SizedBox(height: 12),
            _FormField(controller: reraCtrl, label: 'RERA ID'),
            const SizedBox(height: 12),
            _FormField(
                controller: logoCtrl,
                label: 'Logo URL',
                keyboardType: TextInputType.url),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (isEdit) {
                    context.read<CompanyProfileBloc>().add(
                          CompanyProfileUpdateRequested(
                            name: nameCtrl.text.trim(),
                            reraId: reraCtrl.text.trim(),
                            logo: logoCtrl.text.trim(),
                          ),
                        );
                  } else {
                    context.read<CompanyProfileBloc>().add(
                          CompanyProfileCreateRequested(
                            name: nameCtrl.text.trim(),
                            reraId: reraCtrl.text.trim(),
                            logo: logoCtrl.text.trim().isEmpty
                                ? null
                                : logoCtrl.text.trim(),
                          ),
                        );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.mainPurple,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(isEdit ? 'Save Changes' : 'Create'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoProfileView extends StatelessWidget {
  final VoidCallback onCreateTap;
  const _NoProfileView({required this.onCreateTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.business_outlined,
                size: 64, color: AppColors.mainPurple),
            const SizedBox(height: 16),
            const Text('No company profile yet',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Create your company profile to get started.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryGrayText)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onCreateTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Create Profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final String name;
  final String logo;
  final bool isVerified;

  const _ProfileHeader({
    required this.name,
    required this.logo,
    required this.isVerified,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: Colors.white.withOpacity(0.2),
            backgroundImage: logo.isNotEmpty ? NetworkImage(logo) : null,
            child: logo.isEmpty
                ? const Icon(Icons.business, color: Colors.white, size: 32)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                if (isVerified)
                  _Badge(
                      label: '✓ Verified',
                      color: AppColors.mintGreen.withOpacity(0.8)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(999)),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600)),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.secondaryGrayText, fontSize: 13)),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDarkText)),
        ],
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType keyboardType;

  const _FormField({
    required this.controller,
    required this.label,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}
