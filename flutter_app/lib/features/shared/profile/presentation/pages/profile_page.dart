import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/theme/app_colors.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../splash/presentation/bloc/splash_bloc.dart';
import '../../../splash/presentation/pages/splash_page.dart';
import '../../domain/entities/profile_update_request.dart';
import '../../domain/entities/site_visit_record.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../../../../owner/shared/widgets/owner_nav_bar.dart';
import '../../../../user/shared/presentation/widgets/user_bottom_nav_bar.dart';
import 'guest_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileBloc _bloc;
  late final Future<String?> _roleFuture;

  @override
  void initState() {
    super.initState();
    _bloc = di.sl<ProfileBloc>()..add(const ProfileLoadRequested());
    _roleFuture = _readRole();
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _roleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
                child: CircularProgressIndicator(color: AppColors.mainPurple)),
          );
        }
        if (snapshot.data == null) {
          return const GuestProfilePage();
        }
        return BlocProvider.value(
          value: _bloc,
          child: _ProfileView(isOwner: snapshot.data == 'owner'),
        );
      },
    );
  }

  Future<String?> _readRole() async {
    const secureStorage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true, resetOnError: true),
    );
    final raw = await secureStorage.read(key: 'auth_token');
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return (map['role'] as String?)?.toLowerCase();
    } catch (_) {
      return 'user';
    }
  }
}

class _ProfileView extends StatefulWidget {
  final bool isOwner;
  const _ProfileView({required this.isOwner});

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  bool _isLoggingOut = false;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        if (state.message == 'Account deleted') {
          _navigateToSplash(context);
          return;
        }
        if (state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message!)),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          appBar: _ProfileAppBar(
            profile: state.profile,
            onEdit: state.profile != null
                ? () => _showEditProfileSheet(context, state.profile!)
                : null,
          ),
          bottomNavigationBar: widget.isOwner
              ? const OwnerNavBar(activeTab: OwnerTab.profile)
              : const UserBottomNavBar(currentTab: UserNavTab.profile),
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ProfileState state) {
    if (state.status == ProfileStatus.loading ||
        state.status == ProfileStatus.initial) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.mainPurple),
      );
    }

    if (state.status == ProfileStatus.failure && state.profile == null) {
      return _ErrorState(
        onRetry: () =>
            context.read<ProfileBloc>().add(const ProfileLoadRequested()),
      );
    }

    final profile = state.profile;
    if (profile == null) return const SizedBox.shrink();

    return RefreshIndicator(
      color: AppColors.mainPurple,
      onRefresh: () async =>
          context.read<ProfileBloc>().add(const ProfileRefreshRequested()),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                // ── Hero header ──────────────────────────────────────────
                _HeroHeader(profile: profile),

                // ── Info tiles ───────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: _InfoSection(profile: profile),
                ),

                // ── Visit History ────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: _VisitsSection(
                    visits: state.visits,
                    isLoading: state.isLoadingVisits,
                    onRefresh: () => context
                        .read<ProfileBloc>()
                        .add(const VisitHistoryRefreshRequested()),
                    onDownloadReceipt: (visit) =>
                        _showReceiptLink(context, visit),
                    onCancel: (visit) => _confirmCancelVisit(context, visit),
                  ),
                ),

                // ── Account actions ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: _AccountActions(
                    isLoggingOut: _isLoggingOut,
                    onLogout: () => _confirmLogout(context),
                    onDeleteAccount: () => _confirmDeleteAccount(context),
                    isDeletingAccount: state.isDeletingAccount,
                  ),
                ),

                const SizedBox(height: 36),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditProfileSheet(
      BuildContext context, UserProfile profile) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(
        profile: profile,
        onSave: (request) {
          context.read<ProfileBloc>().add(ProfileUpdateRequested(request));
        },
      ),
    );
  }

  Future<void> _showReceiptLink(
      BuildContext context, SiteVisitRecord visit) async {
    if (visit.receiptUrl == null || visit.receiptUrl!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Receipt not available for this visit yet.')),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Visit Receipt'),
          content: SelectableText(visit.receiptUrl!),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: visit.receiptUrl!));
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
              child: const Text('Copy link'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white,
              ),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _navigateToSplash(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => di.sl<SplashBloc>(),
          child: const SplashPage(),
        ),
      ),
      (_) => false,
    );
  }

  Future<void> _confirmCancelVisit(
      BuildContext context, SiteVisitRecord visit) async {
    final bloc = context.read<ProfileBloc>();
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: const Text('Cancel Visit'),
            content: Text('Cancel your visit to ${visit.propertyName}?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep it'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white),
                child: const Text('Cancel visit'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;
    bloc.add(CancelSiteVisitRequested(visit.id));
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final bloc = context.read<ProfileBloc>();
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: const Text('Delete Account'),
            content: const Text(
              'This will permanently delete your account and all data. This cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;
    bloc.add(const DeleteAccountRequested());
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Text('Logout'),
              content:
                  const Text('Are you sure you want to logout?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white),
                  child: const Text('Logout'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!shouldLogout || !mounted) return;
    await _logoutAndReturnToSplash();
  }

  Future<void> _logoutAndReturnToSplash() async {
    setState(() => _isLoggingOut = true);
    try {
      final authRepository = di.sl<AuthRepository>();
      final result = await authRepository.clearToken();
      if (!mounted) return;

      result.fold(
        (_) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Logout failed. Please try again.')),
          );
        },
        (_) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => BlocProvider(
                create: (_) => di.sl<SplashBloc>(),
                child: const SplashPage(),
              ),
            ),
            (_) => false,
          );
        },
      );
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }
}

// ── App Bar ───────────────────────────────────────────────────────────────────

class _ProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final UserProfile? profile;
  final VoidCallback? onEdit;

  const _ProfileAppBar({this.profile, this.onEdit});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.primaryDarkText,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      title: const Text(
        'My Profile',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 0.8, color: AppColors.borderGray),
      ),
      actions: [
        if (onEdit != null)
          TextButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.mainPurple,
              textStyle: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}

// ── Hero Header ───────────────────────────────────────────────────────────────

class _HeroHeader extends StatelessWidget {
  final UserProfile profile;

  const _HeroHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFEEEEF5), width: 1),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.mainPurple.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              child: Text(
                profile.fullName.isNotEmpty
                    ? profile.fullName[0].toUpperCase()
                    : 'U',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            profile.fullName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkText,
            ),
          ),
          const SizedBox(height: 4),
          if (profile.email.isNotEmpty)
            Text(
              profile.email,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryGrayText,
              ),
            ),
          if (profile.phone.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              profile.phone,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryGrayText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Info Section ──────────────────────────────────────────────────────────────

class _InfoSection extends StatelessWidget {
  final UserProfile profile;

  const _InfoSection({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Column(
        children: [
          _InfoTile(
            icon: Icons.person_outline_rounded,
            label: 'Full Name',
            value: profile.fullName.isNotEmpty ? profile.fullName : 'Not set',
          ),
          _Divider(),
          _InfoTile(
            icon: Icons.email_outlined,
            label: 'Email',
            value: profile.email.isNotEmpty ? profile.email : 'Not set',
          ),
          _Divider(),
          _InfoTile(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: profile.phone.isNotEmpty ? profile.phone : 'Not set',
          ),
          if (profile.address.isNotEmpty) ...[
            _Divider(),
            _InfoTile(
              icon: Icons.location_on_outlined,
              label: 'Address',
              value: profile.address,
              isLast: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, isLast ? 14 : 0),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.deepRoyalPurple.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.deepRoyalPurple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.secondaryGrayText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.primaryDarkText,
                    fontWeight: FontWeight.w600,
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

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, indent: 64, endIndent: 16);
  }
}

// ── Visits Section ────────────────────────────────────────────────────────────

class _VisitsSection extends StatelessWidget {
  final List<SiteVisitRecord> visits;
  final bool isLoading;
  final VoidCallback onRefresh;
  final ValueChanged<SiteVisitRecord> onDownloadReceipt;
  final ValueChanged<SiteVisitRecord> onCancel;

  const _VisitsSection({
    required this.visits,
    required this.isLoading,
    required this.onRefresh,
    required this.onDownloadReceipt,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          children: [
            const Text(
              'Visit History',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDarkText,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: isLoading ? null : onRefresh,
              child: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.mainPurple),
                    )
                  : const Icon(Icons.refresh_rounded,
                      size: 20, color: AppColors.secondaryGrayText),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (visits.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderGray),
            ),
            child: Column(
              children: [
                Icon(Icons.calendar_today_outlined,
                    size: 40, color: AppColors.mainPurple.withOpacity(0.4)),
                const SizedBox(height: 12),
                const Text(
                  'No visits yet',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDarkText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Your scheduled property visits will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryGrayText,
                  ),
                ),
              ],
            ),
          )
        else
          ...visits.map(
            (visit) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _VisitCard(
                visit: visit,
                onDownloadReceipt: () => onDownloadReceipt(visit),
                onCancel: () => onCancel(visit),
              ),
            ),
          ),
      ],
    );
  }
}

class _VisitCard extends StatelessWidget {
  final SiteVisitRecord visit;
  final VoidCallback onDownloadReceipt;
  final VoidCallback onCancel;

  const _VisitCard({
    required this.visit,
    required this.onDownloadReceipt,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final statusLower = visit.status.toLowerCase();
    final isCompleted = statusLower == 'completed';
    final isCancelled = statusLower == 'cancelled';
    final isScheduled = statusLower == 'scheduled';

    final statusColor = isCompleted
        ? const Color(0xFF22C55E)
        : isCancelled
            ? Colors.redAccent
            : AppColors.cyanBlue;

    final statusLabel = isCompleted
        ? 'Completed'
        : isCancelled
            ? 'Cancelled'
            : isScheduled
                ? 'Scheduled'
                : visit.status;

    final hasReceipt =
        isCompleted && visit.receiptUrl != null && visit.receiptUrl!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Column(
        children: [
          // Top row: property name + status
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isCompleted
                        ? Icons.check_circle_outline_rounded
                        : isCancelled
                            ? Icons.cancel_outlined
                            : Icons.calendar_month_outlined,
                    size: 20,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.propertyName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDarkText,
                        ),
                      ),
                      if (visit.propertyAddress.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          visit.propertyAddress,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryGrayText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Date & time row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 13, color: AppColors.secondaryGrayText),
                const SizedBox(width: 4),
                Text(
                  visit.visitDate,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondaryGrayText),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.access_time_outlined,
                    size: 13, color: AppColors.secondaryGrayText),
                const SizedBox(width: 4),
                Text(
                  visit.visitTime,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondaryGrayText),
                ),
              ],
            ),
          ),

          // Actions row — only show relevant actions
          if (!isCancelled)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Cancel — only for scheduled visits
                  if (isScheduled)
                    TextButton.icon(
                      onPressed: onCancel,
                      icon:
                          const Icon(Icons.cancel_outlined, size: 15),
                      label: const Text('Cancel'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red.shade600,
                        textStyle: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                    ),

                  // Receipt — only for completed visits that have a receipt
                  if (hasReceipt)
                    TextButton.icon(
                      onPressed: onDownloadReceipt,
                      icon: const Icon(Icons.receipt_long_outlined, size: 15),
                      label: const Text('Receipt'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.mainPurple,
                        textStyle: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                    ),
                ],
              ),
            )
          else
            const SizedBox(height: 14),
        ],
      ),
    );
  }
}

// ── Account Actions ───────────────────────────────────────────────────────────

class _AccountActions extends StatelessWidget {
  final bool isLoggingOut;
  final bool isDeletingAccount;
  final VoidCallback onLogout;
  final VoidCallback onDeleteAccount;

  const _AccountActions({
    required this.isLoggingOut,
    required this.isDeletingAccount,
    required this.onLogout,
    required this.onDeleteAccount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Logout
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: isLoggingOut ? null : onLogout,
            icon: isLoggingOut
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.red),
                  )
                : const Icon(Icons.logout_rounded, size: 18),
            label: Text(isLoggingOut ? 'Logging out...' : 'Logout'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: Colors.red.shade700,
              side: BorderSide(color: Colors.red.shade200),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              textStyle:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Delete account
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: isDeletingAccount ? null : onDeleteAccount,
            icon: isDeletingAccount
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.red),
                  )
                : const Icon(Icons.delete_forever_outlined, size: 16),
            label: Text(
              isDeletingAccount ? 'Deleting account...' : 'Delete account',
            ),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red.shade400,
              textStyle:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Error State ───────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off_outlined,
                size: 64, color: AppColors.mainPurple.withOpacity(0.4)),
            const SizedBox(height: 16),
            const Text(
              'Unable to load profile',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDarkText),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please check your connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryGrayText),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.deepRoyalPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Edit Profile Sheet ────────────────────────────────────────────────────────

class _EditProfileSheet extends StatefulWidget {
  final UserProfile profile;
  final void Function(ProfileUpdateRequest) onSave;

  const _EditProfileSheet({required this.profile, required this.onSave});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.fullName);
    _phoneCtrl = TextEditingController(text: widget.profile.phone);
    _addressCtrl = TextEditingController(text: widget.profile.address);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onSave(ProfileUpdateRequest(
      fullName: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
    ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderGray,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Edit Profile',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Full name',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Name is required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Phone',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Phone is required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Address',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'Save Changes',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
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
