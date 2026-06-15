import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../shared/profile/presentation/pages/guest_profile_page.dart';
import '../../../../shared/profile/presentation/pages/profile_page.dart';
import '../../../saved_listings/presentation/pages/saved_listings_page.dart';
import '../../../dashboard/presentation/pages/user_dashboard_page.dart';
import '../../../search/presentation/pages/search_page.dart';
import '../../../chat/presentation/pages/conversations_page.dart';

enum UserNavTab { home, search, saved, messages, profile }

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final UserNavTab tab;

  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.tab,
  });
}

class UserBottomNavBar extends StatelessWidget {
  final UserNavTab currentTab;
  final bool isGuest;
  final VoidCallback? onSearchTap;

  const UserBottomNavBar({
    super.key,
    required this.currentTab,
    this.isGuest = false,
    this.onSearchTap,
  });

  static void navigateTo(BuildContext context, UserNavTab tab,
      {bool isGuest = false, String? listingFor}) {
    switch (tab) {
      case UserNavTab.home:
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (_) => UserDashboardPage(isGuest: isGuest)),
          (route) => false,
        );
      case UserNavTab.search:
        Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => SearchPage(
                    isGuest: isGuest,
                    initialListingFor: listingFor,
                  )),
        );
      case UserNavTab.saved:
        Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => SavedListingsPage(isGuest: isGuest)),
        );
      case UserNavTab.messages:
        if (!isGuest) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ConversationsPage()),
          );
        }
      case UserNavTab.profile:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                isGuest ? const GuestProfilePage() : const ProfilePage(),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <_NavItemData>[
      const _NavItemData(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Home',
        tab: UserNavTab.home,
      ),
      const _NavItemData(
        icon: Icons.search_outlined,
        activeIcon: Icons.search_rounded,
        label: 'Search',
        tab: UserNavTab.search,
      ),
      const _NavItemData(
        icon: Icons.bookmark_border_rounded,
        activeIcon: Icons.bookmark_rounded,
        label: 'Saved',
        tab: UserNavTab.saved,
      ),
      if (!isGuest)
        const _NavItemData(
          icon: Icons.chat_bubble_outline_rounded,
          activeIcon: Icons.chat_bubble_rounded,
          label: 'Messages',
          tab: UserNavTab.messages,
        ),
      const _NavItemData(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Profile',
        tab: UserNavTab.profile,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: items.map((item) {
              final selected = currentTab == item.tab;
              return _NavItem(
                icon: item.icon,
                activeIcon: item.activeIcon,
                label: item.label,
                selected: selected,
                onTap: () => _navigate(context, item.tab),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, UserNavTab tab) {
    if (tab == currentTab) return;
    if (tab == UserNavTab.search && onSearchTap != null) {
      onSearchTap!();
      return;
    }
    navigateTo(context, tab, isGuest: isGuest);
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? AppColors.mainPurple : AppColors.secondaryGrayText;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.mainPurple.withOpacity(0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                selected ? activeIcon : icon,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
