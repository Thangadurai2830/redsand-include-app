import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../bloc/seller_dashboard_bloc.dart';
import '../bloc/seller_leads_bloc.dart';
import '../bloc/seller_profile_bloc.dart';
import 'seller_dashboard_page.dart';
import 'seller_leads_page.dart';
import 'seller_profile_page.dart';

// SellerHomePage only provides blocs — nav logic lives in _SellerHomeView
// which is already a child of MultiBlocProvider, so context.read() always works.
class SellerHomePage extends StatelessWidget {
  const SellerHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              di.sl<SellerDashboardBloc>()..add(const SellerDashboardStarted()),
        ),
        BlocProvider(
          create: (_) =>
              di.sl<SellerLeadsBloc>()..add(const SellerLeadsStarted()),
        ),
        BlocProvider(
          create: (_) =>
              di.sl<SellerProfileBloc>()..add(const SellerProfileStarted()),
        ),
      ],
      child: const _SellerHomeView(),
    );
  }
}

class _SellerHomeView extends StatefulWidget {
  const _SellerHomeView();

  @override
  State<_SellerHomeView> createState() => _SellerHomeViewState();
}

class _SellerHomeViewState extends State<_SellerHomeView> {
  // 0=Dashboard, 1=Leads, 2=Add(modal), 3=Profile
  int _currentIndex = 0;

  static const _tabs = [
    _TabItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    _TabItem(
      icon: Icons.groups_outlined,
      activeIcon: Icons.groups_rounded,
      label: 'Leads',
    ),
    _TabItem(
      icon: Icons.add_circle_outline_rounded,
      activeIcon: Icons.add_circle_rounded,
      label: 'Add',
    ),
    _TabItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  // Add tab (index 2) has no page — map nav index → stack index
  int get _stackIndex {
    if (_currentIndex < 2) return _currentIndex;   // 0→0, 1→1
    if (_currentIndex > 2) return _currentIndex - 1; // 3→2
    return 0; // index 2 is Add modal, never used for stack
  }

  void _onNavTap(int index) {
    if (index == 2) {
      _showCreateListing();
      return;
    }
    setState(() => _currentIndex = index);
  }

  Future<void> _showCreateListing() async {
    await Navigator.of(context).pushNamed(AppRoutes.sellerAddListing);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _stackIndex,
        children: [
          SellerDashboardPage(
            onGoToListings: () => _showCreateListing(),
            onGoToLeads: () => setState(() => _currentIndex = 1),
          ),
          const SellerLeadsPage(),
          const SellerProfilePage(),
        ],
      ),
      bottomNavigationBar: _SellerNavBar(
        currentIndex: _currentIndex,
        tabs: _tabs,
        onTap: _onNavTap,
      ),
    );
  }
}

// ── Nav bar (owner-style: flat white + top shadow + pill indicator) ───────────

class _SellerNavBar extends StatelessWidget {
  final int currentIndex;
  final List<_TabItem> tabs;
  final ValueChanged<int> onTap;

  const _SellerNavBar({
    required this.currentIndex,
    required this.tabs,
    required this.onTap,
  });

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
              for (int i = 0; i < tabs.length; i++)
                _NavButton(
                  item: tabs[i],
                  selected: i == currentIndex,
                  onTap: () => onTap(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _TabItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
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
                selected ? item.activeIcon : item.icon,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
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

class _TabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _TabItem({required this.icon, required this.activeIcon, required this.label});
}

