import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/blog_article_entity.dart';
import '../entities/investment_opportunity_entity.dart';
import '../entities/listing_entity.dart';
import '../entities/search_params.dart';
import '../entities/search_suggestion_entity.dart';
import '../entities/seller_entity.dart';

abstract class HomeRepository {
  Future<Either<Failure, List<ListingEntity>>> getFeaturedListings(
      String listingFor);
  Future<Either<Failure, List<ListingEntity>>> getRecommendedListings(
      String listingFor);
  Future<Either<Failure, List<ListingEntity>>> searchListings(
      SearchParams params);
  Future<Either<Failure, List<SearchSuggestionEntity>>> getSearchSuggestions(
      String query);
  Future<Either<Failure, List<SellerEntity>>> getReputedSellers();
  Future<Either<Failure, List<BlogArticleEntity>>> getBlogArticles();
  Future<Either<Failure, List<InvestmentOpportunityEntity>>>
      getInvestmentOpportunities();
}
