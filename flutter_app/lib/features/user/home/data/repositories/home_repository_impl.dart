import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/blog_article_entity.dart';
import '../../domain/entities/investment_opportunity_entity.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/search_params.dart';
import '../../domain/entities/search_suggestion_entity.dart';
import '../../domain/entities/seller_entity.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_data_source.dart';

class HomeRepositoryImpl implements HomeRepository {
  final HomeRemoteDataSource remoteDataSource;

  HomeRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<ListingEntity>>> getFeaturedListings(
      String listingFor) async {
    try {
      return Right(await remoteDataSource.getFeaturedListings(listingFor));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (_) {
      return const Right([]);
    }
  }

  @override
  Future<Either<Failure, List<ListingEntity>>> getRecommendedListings(
      String listingFor) async {
    try {
      return Right(await remoteDataSource.getRecommendedListings(listingFor));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (_) {
      return const Right([]);
    }
  }

  @override
  Future<Either<Failure, List<ListingEntity>>> searchListings(
      SearchParams params) async {
    try {
      return Right(await remoteDataSource.searchListings(params));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SearchSuggestionEntity>>> getSearchSuggestions(
      String query) async {
    try {
      return Right(await remoteDataSource.getSearchSuggestions(query));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (_) {
      return const Right([]);
    }
  }

  @override
  Future<Either<Failure, List<SellerEntity>>> getReputedSellers() async {
    try {
      return Right(await remoteDataSource.getReputedSellers());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (_) {
      return const Right([]);
    }
  }

  @override
  Future<Either<Failure, List<BlogArticleEntity>>> getBlogArticles() async {
    try {
      return Right(await remoteDataSource.getBlogArticles());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (_) {
      return const Right([]);
    }
  }

  @override
  Future<Either<Failure, List<InvestmentOpportunityEntity>>>
      getInvestmentOpportunities() async {
    try {
      return Right(await remoteDataSource.getInvestmentOpportunities());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (_) {
      return const Right([]);
    }
  }
}
