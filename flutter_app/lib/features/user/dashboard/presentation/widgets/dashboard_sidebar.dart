import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

class DashboardSidebar extends StatefulWidget {
  final bool isLoggedIn;
  final String? userName;
  final VoidCallback onLoginTap;
  final VoidCallback onPostProperty;
  final VoidCallback onProfile;
  final VoidCallback onLogout;
  final VoidCallback? onSavedListings;
  final VoidCallback? onSavedSearches;
  final VoidCallback? onFeatureSelection;
  final VoidCallback? onBrowse;

  const DashboardSidebar({
    super.key,
    required this.isLoggedIn,
    this.userName,
    required this.onLoginTap,
    required this.onPostProperty,
    required this.onProfile,
    required this.onLogout,
    this.onSavedListings,
    this.onSavedSearches,
    this.onFeatureSelection,
    this.onBrowse,
  });

  @override
  State<DashboardSidebar> createState() => _DashboardSidebarState();
}

class _DashboardSidebarState extends State<DashboardSidebar> {
  bool _myAccountExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      width: 300,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _RedSandLogo(),
                  IconButton(
                    icon: const Icon(Icons.close,
                        color: AppColors.primaryDarkText),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Profile / Login card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFE05C7A), Color(0xFFD94F6C)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    InkWell(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.isLoggedIn
                            ? widget.onProfile()
                            : widget.onLoginTap();
                      },
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(14)),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.25),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.person_outline_rounded,
                                  color: Colors.white, size: 26),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.isLoggedIn
                                        ? (widget.userName ?? 'My Profile')
                                        : 'Login / Sign Up',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  if (widget.isLoggedIn)
                                    const Text(
                                      'View & edit your profile',
                                      style: TextStyle(
                                          color: Colors.white70, fontSize: 11),
                                    ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                color: Colors.white70, size: 22),
                          ],
                        ),
                      ),
                    ),
                    Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: Colors.white.withOpacity(0.2)),
                    InkWell(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onPostProperty();
                      },
                      borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(14)),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10)),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Post property',
                                  style: TextStyle(
                                      color: AppColors.primaryDarkText,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                    color: AppColors.mintGreen,
                                    borderRadius: BorderRadius.circular(6)),
                                child: const Text(
                                  'FREE',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                    leading: const Icon(Icons.search_rounded,
                        color: AppColors.secondaryGrayText, size: 20),
                    title: const Text(
                      'Browse Properties',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDarkText),
                    ),
                    onTap: () => _closeAndRun(context, widget.onBrowse),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  if (widget.isLoggedIn) ...[
                    _ExpandableNavItem(
                      icon: Icons.manage_accounts_outlined,
                      label: 'My Account',
                      isExpanded: _myAccountExpanded,
                      onToggle: () => setState(
                          () => _myAccountExpanded = !_myAccountExpanded),
                      children: [
                        _NavSubItem(
                          icon: Icons.person_outline_rounded,
                          label: 'My Profile',
                          onTap: () => _closeAndRun(context, widget.onProfile),
                        ),
                        _NavSubItem(
                          icon: Icons.bookmark_outline_rounded,
                          label: 'Saved Listings',
                          onTap: () =>
                              _closeAndRun(context, widget.onSavedListings),
                        ),
                        _NavSubItem(
                          icon: Icons.notifications_active_outlined,
                          label: 'Saved Searches',
                          onTap: () =>
                              _closeAndRun(context, widget.onSavedSearches),
                        ),
                        _NavSubItem(
                          icon: Icons.tune_rounded,
                          label: 'Preferences',
                          onTap: () =>
                              _closeAndRun(context, widget.onFeatureSelection),
                        ),
                      ],
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onLogout();
                        },
                        icon: const Icon(Icons.logout_rounded,
                            color: Colors.red, size: 18),
                        label: const Text('Logout',
                            style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w600)),
                        style: TextButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 10),
                        ),
                      ),
                    ),
                  ] else ...[
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 2),
                      leading: const Icon(Icons.login_rounded,
                          color: AppColors.secondaryGrayText, size: 20),
                      title: const Text(
                        'Login / Sign Up',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDarkText),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onLoginTap();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _closeAndRun(BuildContext context, VoidCallback? action) {
    Navigator.of(context).pop();
    action?.call();
  }
}

class _RedSandLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RichText(
      text: const TextSpan(
        children: [
          TextSpan(
            text: 'RED ',
            style: TextStyle(
                color: AppColors.primaryDarkText,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5),
          ),
          TextSpan(
            text: 'SAND',
            style: TextStyle(
                color: Color(0xFFD94F6C),
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }
}

class _ExpandableNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isExpanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  const _ExpandableNavItem({
    required this.icon,
    required this.label,
    required this.isExpanded,
    required this.onToggle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
          leading: Icon(icon, color: AppColors.secondaryGrayText, size: 20),
          title: Text(label,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDarkText)),
          trailing: AnimatedRotation(
            turns: isExpanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppColors.secondaryGrayText),
          ),
          onTap: onToggle,
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 200),
          crossFadeState:
              isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox.shrink(),
          secondChild: Column(children: children),
        ),
      ],
    );
  }
}

class _NavSubItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _NavSubItem(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(52, 0, 20, 0),
      leading: Icon(icon, size: 18, color: AppColors.mainPurple),
      title: Text(label,
          style: const TextStyle(
              fontSize: 14,
              color: AppColors.secondaryGrayText,
              fontWeight: FontWeight.w500)),
      onTap: onTap,
    );
  }
}
