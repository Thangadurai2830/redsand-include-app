import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

class DashboardPropertyCategories extends StatelessWidget {
  final void Function(String propertyType) onCategoryTap;

  const DashboardPropertyCategories({super.key, required this.onCategoryTap});

  static const _categories = [
    _Category('Apartment', Icons.apartment_rounded, AppColors.mainPurple,
        Color(0xFFF0EEFF), 'apartment'),
    _Category('Villa', Icons.villa_rounded, AppColors.cyanBlue,
        AppColors.softSkyBlue, 'villa'),
    _Category(
        'House', Icons.home_filled, AppColors.deepRoyalPurple,
        AppColors.veryLightPurpleBg, 'house'),
    _Category('Farm House', Icons.agriculture_rounded, AppColors.mintGreen,
        AppColors.lightMint, 'farmhouse'),
    _Category('Plot', Icons.landscape_rounded, Color(0xFFEA580C),
        Color(0xFFFFF1E6), 'plot'),
    _Category('Commercial', Icons.storefront_rounded, Color(0xFF8B5CF6),
        Color(0xFFF3F0FF), 'commercial'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Browse by Category',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDarkText,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'What type of property are you looking for?',
                style: TextStyle(
                    fontSize: 12, color: AppColors.secondaryGrayText),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (_, i) => _CategoryTile(
              category: _categories[i],
              onTap: () => onCategoryTap(_categories[i].type),
            ),
          ),
        ),
      ],
    );
  }
}

class _Category {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final String type;

  const _Category(this.label, this.icon, this.color, this.bg, this.type);
}

class _CategoryTile extends StatelessWidget {
  final _Category category;
  final VoidCallback onTap;

  const _CategoryTile({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderGray),
          boxShadow: [
            BoxShadow(
              color: category.color.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: category.bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(category.icon, color: category.color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              category.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDarkText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
