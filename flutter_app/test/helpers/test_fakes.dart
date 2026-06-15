import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/services/location_service.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/user/home/domain/entities/blog_article_entity.dart';
import 'package:flutter_app/features/user/home/domain/entities/investment_opportunity_entity.dart';
import 'package:flutter_app/features/user/home/domain/entities/listing_entity.dart';
import 'package:flutter_app/features/user/home/domain/entities/search_params.dart';
import 'package:flutter_app/features/user/home/domain/entities/search_suggestion_entity.dart';
import 'package:flutter_app/features/user/home/domain/entities/seller_entity.dart';
import 'package:flutter_app/features/user/home/domain/repositories/home_repository.dart';
import 'package:flutter_app/features/user/home/domain/usecases/get_home_data.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/property_details_entity.dart';
import 'package:flutter_app/features/user/property_details/domain/repositories/property_details_repository.dart';
import 'package:flutter_app/features/shared/auth/data/datasources/auth_local_data_source.dart';
import 'package:flutter_app/features/shared/auth/data/datasources/auth_remote_data_source.dart';
import 'package:flutter_app/features/shared/auth/data/models/auth_token_model.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/auth_token.dart';
import 'package:flutter_app/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_app/features/shared/auth/domain/usecases/check_auth_status.dart';
import 'package:flutter_app/features/shared/auth/domain/usecases/login.dart';
import 'package:flutter_app/features/shared/auth/domain/usecases/login_with_google.dart';
import 'package:flutter_app/features/shared/auth/domain/usecases/logout.dart';
import 'package:flutter_app/features/shared/feature_selection/domain/entities/app_feature.dart';
import 'package:flutter_app/features/shared/feature_selection/domain/repositories/feature_repository.dart';
import 'package:flutter_app/features/shared/feature_selection/domain/usecases/get_features.dart';
import 'package:flutter_app/features/shared/feature_selection/domain/usecases/save_features.dart';
import 'package:flutter_app/features/shared/feature_selection/domain/usecases/toggle_feature.dart';
import 'package:flutter_app/features/shared/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:flutter_app/features/shared/onboarding/data/datasources/onboarding_remote_data_source.dart';
import 'package:flutter_app/features/shared/onboarding/data/models/onboarding_slide_model.dart';
import 'package:flutter_app/features/shared/onboarding/domain/entities/onboarding_slide.dart';
import 'package:flutter_app/features/shared/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:flutter_app/features/shared/onboarding/domain/usecases/check_onboarding_status.dart';
import 'package:flutter_app/features/shared/onboarding/domain/usecases/get_onboarding_slides.dart';
import 'package:flutter_app/features/shared/onboarding/domain/usecases/mark_onboarding_complete.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/profile_update_request.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/site_visit_record.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/user_profile.dart';
import 'package:flutter_app/features/shared/profile/domain/repositories/profile_repository.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/cancel_site_visit.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/delete_account.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/get_profile.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/get_site_visits.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/update_profile.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/update_site_visit_status.dart';
import 'package:flutter_app/features/user/saved_searches/domain/entities/saved_search_alert.dart';
import 'package:flutter_app/features/user/saved_searches/domain/repositories/saved_searches_repository.dart';
import 'package:flutter_app/features/user/saved_searches/domain/usecases/get_saved_searches.dart';
import 'package:flutter_app/features/user/saved_searches/domain/usecases/remove_saved_search.dart';
import 'package:flutter_app/features/user/saved_searches/domain/usecases/save_saved_search.dart';

// ─── Auth ────────────────────────────────────────────────────────────────────

class FakeAuthLocalDataSource implements AuthLocalDataSource {
  AuthTokenModel? token;
  bool throwOnGet = false;
  bool throwOnSave = false;
  bool throwOnDelete = false;

  @override
  Future<void> deleteToken() async {
    if (throwOnDelete) throw const CacheFailure();
    token = null;
  }

  @override
  Future<AuthTokenModel?> getToken() async {
    if (throwOnGet) throw const CacheFailure();
    return token;
  }

  @override
  Future<void> saveToken(AuthTokenModel token) async {
    if (throwOnSave) throw const CacheFailure();
    this.token = token;
  }
}

class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  AuthTokenModel? loginToken;
  AuthTokenModel? googleToken;
  bool throwOnLogin = false;
  bool throwOnGoogle = false;

  @override
  Future<AuthTokenModel> login(String email, String password,
      {String? role, String? cfToken}) async {
    if (throwOnLogin || loginToken == null) throw const NetworkFailure();
    return loginToken!;
  }

  @override
  Future<AuthTokenModel> loginWithGoogle(String idToken) async {
    if (throwOnGoogle || googleToken == null) throw const NetworkFailure();
    return googleToken!;
  }

  @override
  Future<AuthTokenModel> refreshToken(String refreshToken) async {
    throw const NetworkFailure();
  }

  @override
  Future<void> revokeToken(String refreshToken) async {}
}

class FakeAuthRepository implements AuthRepository {
  AuthToken? storedToken;
  AuthToken? refreshedToken;
  AuthToken? loginToken;
  AuthToken? googleToken;
  bool throwOnGetStoredToken = false;
  bool throwOnRefreshToken = false;
  bool throwOnClearToken = false;
  bool throwOnLogin = false;
  bool throwOnGoogleLogin = false;

  @override
  Future<Either<Failure, AuthToken?>> getStoredToken() async {
    if (throwOnGetStoredToken) return const Left(CacheFailure());
    return Right(storedToken);
  }

  @override
  Future<Either<Failure, AuthToken>> refreshToken(String refreshToken) async {
    if (throwOnRefreshToken || refreshedToken == null) {
      return const Left(NetworkFailure());
    }
    return Right(refreshedToken!);
  }

  @override
  Future<Either<Failure, void>> clearToken() async {
    if (throwOnClearToken) return const Left(CacheFailure());
    storedToken = null;
    return const Right(null);
  }

  @override
  Future<Either<Failure, AuthToken>> login(String username, String password,
      {String? role, String? cfToken}) async {
    if (throwOnLogin || loginToken == null) return const Left(NetworkFailure());
    storedToken = loginToken;
    return Right(loginToken!);
  }

  @override
  Future<Either<Failure, AuthToken>> loginWithGoogle(String idToken) async {
    if (throwOnGoogleLogin || googleToken == null) {
      return const Left(NetworkFailure());
    }
    storedToken = googleToken;
    return Right(googleToken!);
  }

  @override
  Future<Either<Failure, void>> revokeToken() async => const Right(null);
}

// ─── Onboarding ──────────────────────────────────────────────────────────────

class FakeOnboardingLocalDataSource implements OnboardingLocalDataSource {
  List<OnboardingSlideModel>? cachedSlides;
  bool onboardingComplete = false;
  bool throwOnGetCachedSlides = false;
  bool throwOnCacheSlides = false;
  bool throwOnSetComplete = false;
  bool throwOnReadComplete = false;

  @override
  Future<void> cacheSlides(List<OnboardingSlideModel> slides) async {
    if (throwOnCacheSlides) throw const CacheFailure();
    cachedSlides = slides;
  }

  @override
  Future<List<OnboardingSlideModel>> getCachedSlides() async {
    if (throwOnGetCachedSlides || cachedSlides == null) {
      throw const CacheFailure();
    }
    return cachedSlides!;
  }

  @override
  Future<bool> isOnboardingComplete() async {
    if (throwOnReadComplete) throw const CacheFailure();
    return onboardingComplete;
  }

  @override
  Future<void> setOnboardingComplete() async {
    if (throwOnSetComplete) throw const CacheFailure();
    onboardingComplete = true;
  }
}

class FakeOnboardingRemoteDataSource implements OnboardingRemoteDataSource {
  List<OnboardingSlideModel>? slides;
  bool throwOnGetSlides = false;

  @override
  Future<List<OnboardingSlideModel>> getSlides() async {
    if (throwOnGetSlides || slides == null) throw const NetworkFailure();
    return slides!;
  }
}

class FakeOnboardingRepository implements OnboardingRepository {
  List<OnboardingSlide> slides = OnboardingSlideModel.defaults;
  bool completed = false;
  bool throwOnSlides = false;
  bool throwOnComplete = false;
  bool throwOnStatus = false;

  @override
  Future<Either<Failure, List<OnboardingSlide>>> getSlides() async {
    if (throwOnSlides) return const Left(NetworkFailure());
    return Right(slides);
  }

  @override
  Future<Either<Failure, void>> markOnboardingComplete() async {
    if (throwOnComplete) return const Left(CacheFailure());
    completed = true;
    return const Right(null);
  }

  @override
  Future<Either<Failure, bool>> hasCompletedOnboarding() async {
    if (throwOnStatus) return const Left(CacheFailure());
    return Right(completed);
  }
}

// ─── Auth use-case fakes ─────────────────────────────────────────────────────

class FakeCheckAuthStatus implements CheckAuthStatus {
  Either<Failure, AuthStatus> result;

  FakeCheckAuthStatus(this.result);

  @override
  AuthRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, AuthStatus>> call(NoParams params) async => result;
}

class FakeCheckOnboardingStatus implements CheckOnboardingStatus {
  Either<Failure, bool> result;

  FakeCheckOnboardingStatus(this.result);

  @override
  OnboardingRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, bool>> call(NoParams params) async => result;
}

class FakeLoginUseCase implements Login {
  Either<Failure, AuthToken> result;

  FakeLoginUseCase(this.result);

  @override
  AuthRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, AuthToken>> call(LoginParams params) async => result;
}

class FakeLogoutUseCase implements Logout {
  Either<Failure, void> result;

  FakeLogoutUseCase(this.result);

  @override
  AuthRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, void>> call(NoParams params) async => result;
}

class FakeLoginWithGoogleUseCase implements LoginWithGoogle {
  Either<Failure, AuthToken> result;

  FakeLoginWithGoogleUseCase(this.result);

  @override
  AuthRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, AuthToken>> call(String idToken) async => result;
}

class FakeGetOnboardingSlides implements GetOnboardingSlides {
  Either<Failure, List<OnboardingSlide>> result;

  FakeGetOnboardingSlides(this.result);

  @override
  OnboardingRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<OnboardingSlide>>> call(NoParams params) async =>
      result;
}

class FakeMarkOnboardingComplete implements MarkOnboardingComplete {
  Either<Failure, void> result;
  bool called = false;

  FakeMarkOnboardingComplete(this.result);

  @override
  OnboardingRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    called = true;
    return result;
  }
}

// ─── SavedSearches ───────────────────────────────────────────────────────────

class FakeSavedSearchesRepository implements SavedSearchesRepository {
  List<SavedSearchAlert> searches = [];
  bool throwOnGet = false;
  bool throwOnSave = false;
  bool throwOnRemove = false;
  SavedSearchAlert? savedResult;

  @override
  Future<Either<Failure, List<SavedSearchAlert>>> getSavedSearches() async {
    if (throwOnGet) return const Left(NetworkFailure());
    return Right(List.from(searches));
  }

  @override
  Future<Either<Failure, SavedSearchAlert>> saveSavedSearch(
      SavedSearchAlert search) async {
    if (throwOnSave) return const Left(NetworkFailure());
    final result = savedResult ?? search;
    searches.insert(0, result);
    return Right(result);
  }

  @override
  Future<Either<Failure, void>> removeSavedSearch(String id) async {
    if (throwOnRemove) return const Left(NetworkFailure());
    searches.removeWhere((s) => s.id == id);
    return const Right(null);
  }
}

class FakeGetSavedSearches implements GetSavedSearches {
  Either<Failure, List<SavedSearchAlert>> result;
  FakeGetSavedSearches(this.result);

  @override
  SavedSearchesRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<SavedSearchAlert>>> call() async => result;
}

class FakeSaveSavedSearch implements SaveSavedSearch {
  Either<Failure, SavedSearchAlert> result;
  FakeSaveSavedSearch(this.result);

  @override
  SavedSearchesRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, SavedSearchAlert>> call(
          SavedSearchAlert search) async =>
      result;
}

class FakeRemoveSavedSearch implements RemoveSavedSearch {
  Either<Failure, void> result;
  FakeRemoveSavedSearch(this.result);

  @override
  SavedSearchesRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, void>> call(String id) async => result;
}

// ─── Profile ─────────────────────────────────────────────────────────────────

class FakeProfileRepository implements ProfileRepository {
  UserProfile? profile;
  List<SiteVisitRecord> visits = [];
  bool throwOnGetProfile = false;
  bool throwOnUpdateProfile = false;
  bool throwOnGetVisits = false;
  bool throwOnCancelVisit = false;
  bool throwOnUpdateVisitStatus = false;
  bool throwOnDeleteAccount = false;

  @override
  Future<Either<Failure, UserProfile>> getProfile() async {
    if (throwOnGetProfile || profile == null) {
      return const Left(NetworkFailure());
    }
    return Right(profile!);
  }

  @override
  Future<Either<Failure, UserProfile>> updateProfile(
      ProfileUpdateRequest request) async {
    if (throwOnUpdateProfile || profile == null) {
      return const Left(NetworkFailure());
    }
    final updated = UserProfile(
      fullName: request.fullName,
      email: profile!.email,
      phone: request.phone,
      address: request.address,
      avatarUrl: profile!.avatarUrl,
    );
    profile = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, List<SiteVisitRecord>>> getSiteVisits() async {
    if (throwOnGetVisits) return const Left(NetworkFailure());
    return Right(List.from(visits));
  }

  @override
  Future<Either<Failure, void>> cancelSiteVisit(String visitId) async {
    if (throwOnCancelVisit) return const Left(NetworkFailure());
    visits.removeWhere((v) => v.id == visitId);
    return const Right(null);
  }

  @override
  Future<Either<Failure, SiteVisitRecord>> updateSiteVisitStatus(
      String visitId, String status) async {
    if (throwOnUpdateVisitStatus) return const Left(NetworkFailure());
    final idx = visits.indexWhere((v) => v.id == visitId);
    if (idx == -1) return const Left(NetworkFailure());
    final updated = SiteVisitRecord(
      id: visits[idx].id,
      propertyName: visits[idx].propertyName,
      propertyAddress: visits[idx].propertyAddress,
      visitDate: visits[idx].visitDate,
      visitTime: visits[idx].visitTime,
      status: status,
      receiptUrl: visits[idx].receiptUrl,
      notes: visits[idx].notes,
    );
    visits[idx] = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, void>> deleteAccount() async {
    if (throwOnDeleteAccount) return const Left(NetworkFailure());
    return const Right(null);
  }
}

class FakeGetProfile implements GetProfile {
  Either<Failure, UserProfile> result;
  FakeGetProfile(this.result);

  @override
  ProfileRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, UserProfile>> call(NoParams params) async => result;
}

class FakeUpdateProfile implements UpdateProfile {
  Either<Failure, UserProfile> result;
  FakeUpdateProfile(this.result);

  @override
  ProfileRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, UserProfile>> call(
          ProfileUpdateRequest params) async =>
      result;
}

class FakeGetSiteVisits implements GetSiteVisits {
  Either<Failure, List<SiteVisitRecord>> result;
  FakeGetSiteVisits(this.result);

  @override
  ProfileRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<SiteVisitRecord>>> call(NoParams params) async =>
      result;
}

class FakeCancelSiteVisit implements CancelSiteVisit {
  Either<Failure, void> result;
  FakeCancelSiteVisit(this.result);

  @override
  ProfileRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, void>> call(String visitId) async => result;
}

class FakeUpdateSiteVisitStatus implements UpdateSiteVisitStatus {
  Either<Failure, SiteVisitRecord> result;
  FakeUpdateSiteVisitStatus(this.result);

  @override
  ProfileRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, SiteVisitRecord>> call(
          String visitId, String status) async =>
      result;
}

class FakeDeleteAccount implements DeleteAccount {
  Either<Failure, void> result;
  FakeDeleteAccount(this.result);

  @override
  ProfileRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, void>> call() async => result;
}

// ─── FeatureSelection ─────────────────────────────────────────────────────────

class FakeFeatureRepository implements FeatureRepository {
  List<AppFeature> features = [];
  bool throwOnGet = false;
  bool throwOnToggle = false;
  bool throwOnSave = false;

  @override
  Future<Either<Failure, List<AppFeature>>> getFeatures() async {
    if (throwOnGet) return const Left(NetworkFailure());
    return Right(List.from(features));
  }

  @override
  Future<Either<Failure, AppFeature>> toggleFeature(
      String featureId, bool isEnabled) async {
    if (throwOnToggle) return const Left(NetworkFailure());
    final idx = features.indexWhere((f) => f.id == featureId);
    if (idx == -1) return const Left(NetworkFailure());
    final updated = features[idx].copyWith(isEnabled: isEnabled);
    features[idx] = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, void>> saveFeatures(List<AppFeature> features) async {
    if (throwOnSave) return const Left(NetworkFailure());
    this.features = List.from(features);
    return const Right(null);
  }
}

class FakeGetFeatures implements GetFeatures {
  Either<Failure, List<AppFeature>> result;
  FakeGetFeatures(this.result);

  @override
  FeatureRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<AppFeature>>> call(NoParams params) async =>
      result;
}

class FakeToggleFeature implements ToggleFeature {
  Either<Failure, AppFeature> result;
  FakeToggleFeature(this.result);

  @override
  FeatureRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, AppFeature>> call(ToggleFeatureParams params) async =>
      result;
}

class FakeSaveFeatures implements SaveFeatures {
  Either<Failure, void> result;
  FakeSaveFeatures(this.result);

  @override
  FeatureRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, void>> call(SaveFeaturesParams params) async => result;
}

// ─── Home ─────────────────────────────────────────────────────────────────────

class FakeHomeRepository implements HomeRepository {
  List<ListingEntity> featuredListings = [];
  List<ListingEntity> recommendedListings = [];
  List<ListingEntity> searchResults = [];
  List<SearchSuggestionEntity> suggestions = [];
  bool throwOnFeatured = false;
  bool throwOnRecommended = false;
  bool throwOnSearch = false;
  bool throwOnSuggestions = false;

  @override
  Future<Either<Failure, List<ListingEntity>>> getFeaturedListings(
      String listingFor) async {
    if (throwOnFeatured) return const Left(NetworkFailure());
    return Right(List.from(featuredListings));
  }

  @override
  Future<Either<Failure, List<ListingEntity>>> getRecommendedListings(
      String listingFor) async {
    if (throwOnRecommended) return const Left(NetworkFailure());
    return Right(List.from(recommendedListings));
  }

  @override
  Future<Either<Failure, List<ListingEntity>>> searchListings(
      SearchParams params) async {
    if (throwOnSearch) return const Left(NetworkFailure());
    return Right(List.from(searchResults));
  }

  @override
  Future<Either<Failure, List<SearchSuggestionEntity>>> getSearchSuggestions(
      String query) async {
    if (throwOnSuggestions) return const Left(NetworkFailure());
    return Right(List.from(suggestions));
  }

  @override
  Future<Either<Failure, List<SellerEntity>>> getReputedSellers() async =>
      const Right([]);

  @override
  Future<Either<Failure, List<BlogArticleEntity>>> getBlogArticles() async =>
      const Right([]);

  @override
  Future<Either<Failure, List<InvestmentOpportunityEntity>>>
      getInvestmentOpportunities() async => const Right([]);
}

class FakeGetFeaturedListings implements GetFeaturedListings {
  Either<Failure, List<ListingEntity>> result;
  FakeGetFeaturedListings(this.result);

  @override
  HomeRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<ListingEntity>>> call(
          ListingParams params) async =>
      result;
}

class FakeGetRecommendedListings implements GetRecommendedListings {
  Either<Failure, List<ListingEntity>> result;
  FakeGetRecommendedListings(this.result);

  @override
  HomeRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<ListingEntity>>> call(
          ListingParams params) async =>
      result;
}

class FakeSearchListings implements SearchListings {
  Either<Failure, List<ListingEntity>> result;
  FakeSearchListings(this.result);

  @override
  HomeRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<ListingEntity>>> call(
          SearchParams params) async =>
      result;
}

class FakeGetSearchSuggestions implements GetSearchSuggestions {
  Either<Failure, List<SearchSuggestionEntity>> result;
  FakeGetSearchSuggestions(this.result);

  @override
  HomeRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<SearchSuggestionEntity>>> call(
          SuggestionParams params) async =>
      result;
}

// ─── PropertyDetails ──────────────────────────────────────────────────────────

class FakePropertyDetailsRepository implements PropertyDetailsRepository {
  Either<Failure, PropertyDetailsEntity>? detailsResult;
  Either<Failure, void> saveResult = const Right(null);
  Either<Failure, void> revealResult = const Right(null);

  @override
  Future<Either<Failure, PropertyDetailsEntity>> getPropertyDetails(
      ListingEntity listing) async {
    if (detailsResult != null) return detailsResult!;
    return const Left(CacheFailure());
  }

  @override
  Future<Either<Failure, void>> saveListing(String listingId) async =>
      saveResult;

  @override
  Future<Either<Failure, void>> revealContact(String listingId) async =>
      revealResult;
}

// ─── LocationService ──────────────────────────────────────────────────────────

class FakeLocationService extends LocationService {
  @override
  Future<LocationResult> requestAndFetch() async =>
      const LocationResult(status: LocationStatus.permissionDenied);
}
