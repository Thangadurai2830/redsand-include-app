import '../../../../shared/filter/domain/entities/filter_entity.dart';
import '../models/home_model.dart';

abstract class HomeLocalDataSource {
  Future<List<ListingModel>> getFeaturedListings(String listingFor);
  Future<List<ListingModel>> getRecommendedListings(String listingFor);
  Future<List<ListingModel>> searchListings(String query, String listingFor,
      {FilterEntity? filter});
  Future<List<SearchSuggestionModel>> getSearchSuggestions(String query);
  Future<List<SellerModel>> getReputedSellers();
  Future<List<BlogArticleModel>> getBlogArticles();
  Future<List<InvestmentOpportunityModel>> getInvestmentOpportunities();
}

class HomeLocalDataSourceImpl implements HomeLocalDataSource {
  @override
  Future<List<ListingModel>> getFeaturedListings(String listingFor) async =>
      const [];

  @override
  Future<List<ListingModel>> getRecommendedListings(String listingFor) async =>
      const [];

  @override
  Future<List<ListingModel>> searchListings(String query, String listingFor,
          {FilterEntity? filter}) async =>
      const [];

  @override
  Future<List<SearchSuggestionModel>> getSearchSuggestions(
          String query) async =>
      const [];

  @override
  Future<List<SellerModel>> getReputedSellers() async => const [];

  @override
  Future<List<BlogArticleModel>> getBlogArticles() async => const [];

  @override
  Future<List<InvestmentOpportunityModel>> getInvestmentOpportunities() async =>
      const [];
}
