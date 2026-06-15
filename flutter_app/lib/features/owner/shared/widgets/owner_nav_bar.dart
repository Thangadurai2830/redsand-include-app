import 'package:flutter/material.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';

enum OwnerTab { home, leads, add, profile }

class OwnerNavBar extends StatelessWidget {
  final OwnerTab activeTab;

  const OwnerNavBar({super.key, required this.activeTab});

  @override
  Widget build(BuildContext context) {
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
            children: [
              _NavBtn(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Home',
                selected: activeTab == OwnerTab.home,
                onTap: () => _go(context, OwnerTab.home),
              ),
              _NavBtn(
                icon: Icons.groups_outlined,
                activeIcon: Icons.groups_rounded,
                label: 'Leads',
                selected: activeTab == OwnerTab.leads,
                onTap: () => _go(context, OwnerTab.leads),
              ),
              _NavBtn(
                icon: Icons.add_circle_outline_rounded,
                activeIcon: Icons.add_circle_rounded,
                label: 'Add',
                selected: activeTab == OwnerTab.add,
                onTap: () => _go(context, OwnerTab.add),
              ),
              _NavBtn(
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'Profile',
                selected: activeTab == OwnerTab.profile,
                onTap: () => _go(context, OwnerTab.profile),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _go(BuildContext context, OwnerTab tab) {
    if (tab == activeTab) return;
    final nav = Navigator.of(context);
    final String routeName;
    switch (tab) {
      case OwnerTab.home:
        routeName = AppRoutes.ownerDashboard;
      case OwnerTab.leads:
        routeName = AppRoutes.seekerLeads;
      case OwnerTab.add:
        routeName = AppRoutes.addListing;
      case OwnerTab.profile:
        routeName = AppRoutes.profile;
    }
    nav.pushReplacementNamed(routeName);
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavBtn({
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
            ),
          ],
        ),
      ),
    );
  }
}
