import 'package:equatable/equatable.dart';
import '../../domain/entities/blog_article_entity.dart';
import '../../domain/entities/investment_opportunity_entity.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/search_suggestion_entity.dart';
import '../../domain/entities/seller_entity.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final List<ListingEntity> featuredListings;
  final List<ListingEntity> recommendedListings;
  final List<SellerEntity> sellers;
  final List<BlogArticleEntity> blogArticles;
  final List<InvestmentOpportunityEntity> investments;
  final String listingFor;

  const HomeLoaded({
    required this.featuredListings,
    required this.recommendedListings,
    required this.listingFor,
    this.sellers = const [],
    this.blogArticles = const [],
    this.investments = const [],
  });

  HomeLoaded copyWith({
    List<ListingEntity>? featuredListings,
    List<ListingEntity>? recommendedListings,
    List<SellerEntity>? sellers,
    List<BlogArticleEntity>? blogArticles,
    List<InvestmentOpportunityEntity>? investments,
    String? listingFor,
  }) {
    return HomeLoaded(
      featuredListings: featuredListings ?? this.featuredListings,
      recommendedListings: recommendedListings ?? this.recommendedListings,
      sellers: sellers ?? this.sellers,
      blogArticles: blogArticles ?? this.blogArticles,
      investments: investments ?? this.investments,
      listingFor: listingFor ?? this.listingFor,
    );
  }

  @override
  List<Object?> get props => [
        featuredListings,
        recommendedListings,
        sellers,
        blogArticles,
        investments,
        listingFor
      ];
}

class HomeRefreshing extends HomeLoaded {
  const HomeRefreshing({
    required super.featuredListings,
    required super.recommendedListings,
    required super.listingFor,
    super.sellers,
    super.blogArticles,
    super.investments,
  });
}

class HomeError extends HomeState {
  final String message;
  const HomeError(this.message);

  @override
  List<Object?> get props => [message];
}

/// GPS service is disabled — user must turn on location to proceed.
class HomeLocationDisabled extends HomeState {
  const HomeLocationDisabled();
}

/// Location permission was permanently denied — user must go to app settings.
class HomeLocationPermissionDenied extends HomeState {
  const HomeLocationPermissionDenied();
}

class HomeSearchSuggestionsLoaded extends HomeState {
  final List<SearchSuggestionEntity> suggestions;
  const HomeSearchSuggestionsLoaded(this.suggestions);

  @override
  List<Object?> get props => [suggestions];
}

class HomeSearchResultsLoaded extends HomeState {
  final List<ListingEntity> results;
  final String query;
  const HomeSearchResultsLoaded({required this.results, required this.query});

  @override
  List<Object?> get props => [results, query];
}
