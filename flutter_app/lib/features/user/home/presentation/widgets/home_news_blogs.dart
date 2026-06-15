import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/blog_article_entity.dart';

class HomeNewsBlogs extends StatelessWidget {
  final List<BlogArticleEntity> articles;
  final bool isLoading;
  final VoidCallback? onSeeAll;

  const HomeNewsBlogs({
    super.key,
    required this.articles,
    this.isLoading = false,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latest News & Blogs',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDarkText,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Stay updated with the latest news and blogs in real estate.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.secondaryGrayText),
                    ),
                  ],
                ),
              ),
              if (onSeeAll != null)
                GestureDetector(
                  onTap: onSeeAll,
                  child: const Text(
                    'See all',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.mainPurple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 165,
          child: isLoading
              ? _LoadingRow()
              : articles.isEmpty
                  ? const SizedBox.shrink()
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: articles.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) =>
                          _ArticleCard(article: articles[i], index: i),
                    ),
        ),
      ],
    );
  }
}

class _ArticleCard extends StatelessWidget {
  final BlogArticleEntity article;
  final int index;

  const _ArticleCard({required this.article, required this.index});

  static const _palette = [
    (
      color: AppColors.deepRoyalPurple,
      bg: AppColors.veryLightPurpleBg,
      icon: Icons.account_balance_outlined
    ),
    (
      color: AppColors.cyanBlue,
      bg: AppColors.softSkyBlue,
      icon: Icons.straighten_outlined
    ),
    (
      color: AppColors.mintGreen,
      bg: AppColors.lightMint,
      icon: Icons.trending_up_rounded
    ),
    (
      color: AppColors.mainPurple,
      bg: AppColors.veryLightPurpleBg,
      icon: Icons.home_outlined
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final style = _palette[index % _palette.length];
    return Container(
      width: 180,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: style.bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(style.icon, color: style.color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            article.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDarkText,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: style.bg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  article.category,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: style.color,
                  ),
                ),
              ),
              Text(
                article.dateLabel,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.secondaryGrayText),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, __) => Container(
        width: 180,
        decoration: BoxDecoration(
          color: AppColors.borderGray,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}
