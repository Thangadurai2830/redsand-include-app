import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Core
import '../bloc/socket_bloc.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../services/location_service.dart';
import '../services/user_socket_service.dart';

// Auth feature
import '../../features/shared/auth/data/datasources/auth_local_data_source.dart';
import '../../features/shared/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/shared/auth/data/repositories/auth_repository_impl.dart';
import '../../features/shared/auth/domain/repositories/auth_repository.dart';
import '../../features/shared/auth/domain/usecases/check_auth_status.dart';
import '../../features/shared/auth/domain/usecases/login.dart';
import '../../features/shared/auth/domain/usecases/logout.dart';
import '../../features/shared/auth/domain/usecases/login_with_google.dart';
import '../../features/shared/auth/presentation/bloc/login_bloc.dart';

// Splash feature
import '../../features/shared/splash/presentation/bloc/splash_bloc.dart';

// Onboarding feature
import '../../features/shared/onboarding/data/datasources/onboarding_local_data_source.dart';
import '../../features/shared/onboarding/data/datasources/onboarding_remote_data_source.dart';
import '../../features/shared/onboarding/data/repositories/onboarding_repository_impl.dart';
import '../../features/shared/onboarding/domain/repositories/onboarding_repository.dart';
import '../../features/shared/onboarding/domain/usecases/check_onboarding_status.dart';
import '../../features/shared/onboarding/domain/usecases/get_onboarding_slides.dart';
import '../../features/shared/onboarding/domain/usecases/mark_onboarding_complete.dart';
import '../../features/shared/onboarding/presentation/bloc/onboarding_bloc.dart';

// Search feature
import '../../features/user/search/data/datasources/search_remote_data_source.dart';
import '../../features/user/search/data/repositories/search_repository_impl.dart';
import '../../features/user/search/domain/repositories/search_repository.dart';
import '../../features/user/search/domain/usecases/get_map_listings.dart';
import '../../features/user/search/domain/usecases/get_search_suggestions.dart';
import '../../features/user/search/domain/usecases/search_listings.dart';

// Search result feature
import '../../features/user/search_result/presentation/bloc/search_result_bloc.dart';

// Saved searches feature
import '../../features/user/saved_searches/data/datasources/saved_searches_local_data_source.dart';
import '../../features/user/saved_searches/data/datasources/saved_searches_remote_data_source.dart';
import '../../features/user/saved_searches/data/repositories/saved_searches_repository_impl.dart';
import '../../features/user/saved_searches/domain/repositories/saved_searches_repository.dart';
import '../../features/user/saved_searches/domain/usecases/get_saved_searches.dart';
import '../../features/user/saved_searches/domain/usecases/remove_saved_search.dart';
import '../../features/user/saved_searches/domain/usecases/save_saved_search.dart';
import '../../features/user/saved_searches/presentation/bloc/saved_searches_bloc.dart';

// Home feature
import '../../features/user/home/data/datasources/home_remote_data_source.dart';
import '../../features/user/home/data/repositories/home_repository_impl.dart';
import '../../features/user/home/domain/repositories/home_repository.dart';
import '../../features/user/home/domain/usecases/get_home_data.dart';
import '../../features/user/home/presentation/bloc/home_bloc.dart';

// Property details feature
import '../../features/user/property_details/data/datasources/property_details_remote_data_source.dart';
import '../../features/user/property_details/data/repositories/property_details_repository_impl.dart';
import '../../features/user/property_details/domain/repositories/property_details_repository.dart';
import '../../features/user/property_details/domain/usecases/get_property_details.dart';
import '../../features/user/property_details/domain/usecases/save_listing.dart';
import '../../features/user/property_details/domain/usecases/reveal_contact.dart';
import '../../features/user/property_details/presentation/bloc/property_details_bloc.dart';

// Reviews feature
import '../../features/user/reviews/data/datasources/reviews_remote_data_source.dart';
import '../../features/user/reviews/data/repositories/reviews_repository_impl.dart';
import '../../features/user/reviews/domain/repositories/reviews_repository.dart';
import '../../features/user/reviews/domain/usecases/delete_review.dart';
import '../../features/user/reviews/domain/usecases/get_property_reviews.dart';
import '../../features/user/reviews/domain/usecases/submit_review.dart';
import '../../features/user/reviews/domain/usecases/update_review.dart';
import '../../features/user/reviews/presentation/bloc/reviews_bloc.dart';

// Schedule visit feature
import '../../features/user/schedule_visit/data/datasources/schedule_visit_remote_data_source.dart';
import '../../features/user/schedule_visit/data/repositories/schedule_visit_repository_impl.dart';
import '../../features/user/schedule_visit/domain/repositories/schedule_visit_repository.dart';
import '../../features/user/schedule_visit/domain/usecases/schedule_visit.dart';
import '../../features/user/schedule_visit/presentation/bloc/schedule_visit_bloc.dart';

// Saved listings feature
import '../../features/user/saved_listings/data/datasources/saved_listings_local_data_source.dart';
import '../../features/user/saved_listings/data/datasources/saved_listings_remote_data_source.dart';
import '../../features/user/saved_listings/data/repositories/saved_listings_repository_impl.dart';
import '../../features/user/saved_listings/domain/repositories/saved_listings_repository.dart';
import '../../features/user/saved_listings/domain/usecases/add_saved_listing.dart';
import '../../features/user/saved_listings/domain/usecases/get_saved_listings.dart';
import '../../features/user/saved_listings/domain/usecases/remove_saved_listing.dart';
import '../../features/user/saved_listings/presentation/bloc/saved_listings_bloc.dart';

// Add listing feature
import '../../features/owner/add_listing/data/datasources/add_listing_remote_data_source.dart';
import '../../features/owner/add_listing/data/repositories/add_listing_repository_impl.dart';
import '../../features/owner/add_listing/domain/repositories/add_listing_repository.dart';
import '../../features/owner/add_listing/domain/usecases/create_listing.dart';
import '../../features/owner/add_listing/domain/usecases/delete_listing_media.dart';
import '../../features/owner/add_listing/domain/usecases/generate_ai_content.dart';
import '../../features/owner/add_listing/domain/usecases/upload_listing_media.dart';
import '../../features/owner/add_listing/presentation/bloc/add_listing_bloc.dart';

// Owner dashboard feature
import '../../features/owner/data/datasources/owner_dashboard_remote_data_source.dart';
import '../../features/owner/data/repositories/owner_dashboard_repository_impl.dart';
import '../../features/owner/domain/repositories/owner_dashboard_repository.dart';
import '../../features/owner/domain/usecases/delete_owner_listing.dart';
import '../../features/owner/domain/usecases/get_owner_analytics.dart';
import '../../features/owner/domain/usecases/get_owner_interests.dart';
import '../../features/owner/domain/usecases/get_owner_listing.dart';
import '../../features/owner/domain/usecases/get_owner_listings.dart';
import '../../features/owner/domain/usecases/get_owner_profile.dart';
import '../../features/owner/domain/usecases/update_owner_listing.dart';
import '../../features/owner/domain/usecases/update_owner_listing_status.dart';
import '../../features/owner/domain/usecases/update_owner_profile.dart';
import '../../features/owner/domain/usecases/delete_owner_profile.dart';
import '../../features/owner/domain/usecases/delete_owner_listing_media.dart';
import '../../features/owner/domain/usecases/upload_owner_listing_media.dart';
import '../../features/owner/presentation/bloc/owner_dashboard_bloc.dart';

// Manage listing feature
import '../../features/owner/domain/entities/owner_listing_entity.dart';
import '../../features/owner/presentation/bloc/manage_listing_bloc.dart';

// Seeker interactions feature
import '../../features/owner/seeker_interactions/data/datasources/seeker_interactions_remote_data_source.dart';
import '../../features/owner/seeker_interactions/data/repositories/seeker_interactions_repository_impl.dart';
import '../../features/owner/seeker_interactions/domain/repositories/seeker_interactions_repository.dart';
import '../../features/owner/seeker_interactions/domain/usecases/get_owner_seeker_interests.dart';
import '../../features/owner/seeker_interactions/domain/usecases/get_owner_site_visits.dart';
import '../../features/owner/seeker_interactions/domain/usecases/respond_to_site_visit.dart';
import '../../features/owner/seeker_interactions/presentation/bloc/seeker_interactions_bloc.dart';

// Seller dashboard feature
import '../../features/seller/data/datasources/seller_dashboard_remote_data_source.dart';
import '../../features/seller/data/repositories/seller_dashboard_repository_impl.dart';
import '../../features/seller/domain/repositories/seller_dashboard_repository.dart';
import '../../features/seller/domain/usecases/create_seller_listing.dart';
import '../../features/seller/domain/usecases/delete_seller_listing.dart';
import '../../features/seller/domain/usecases/delete_seller_listing_media.dart';
import '../../features/seller/domain/usecases/feature_seller_listing.dart';
import '../../features/seller/domain/usecases/get_seller_analytics.dart';
import '../../features/seller/domain/usecases/get_seller_inquiries.dart';
import '../../features/seller/domain/usecases/get_seller_leads.dart';
import '../../features/seller/domain/usecases/get_seller_listing_detail.dart';
import '../../features/seller/domain/usecases/get_seller_listings.dart';
import '../../features/seller/domain/usecases/get_seller_profile.dart';
import '../../features/seller/domain/usecases/send_counter_offer.dart';
import '../../features/seller/domain/usecases/update_seller_listing.dart';
import '../../features/seller/domain/usecases/upload_seller_listing_media.dart';
import '../../features/seller/presentation/bloc/seller_dashboard_bloc.dart';
import '../../features/seller/presentation/bloc/seller_leads_bloc.dart';
import '../../features/seller/presentation/bloc/seller_listings_bloc.dart';
import '../../features/seller/presentation/bloc/seller_profile_bloc.dart';

// Company dashboard feature
import '../../features/company/data/datasources/company_dashboard_remote_data_source.dart';
import '../../features/company/data/repositories/company_dashboard_repository_impl.dart';
import '../../features/company/domain/repositories/company_dashboard_repository.dart';
import '../../features/company/domain/usecases/add_company_agent.dart';
import '../../features/company/domain/usecases/add_company_unit.dart';
import '../../features/company/domain/usecases/assign_company_lead.dart';
import '../../features/company/domain/usecases/bulk_import_company_units.dart';
import '../../features/company/domain/usecases/create_company_campaign.dart';
import '../../features/company/domain/usecases/create_company_profile.dart';
import '../../features/company/domain/usecases/create_company_project.dart';
import '../../features/company/domain/usecases/get_company_agents.dart';
import '../../features/company/domain/usecases/get_company_analytics.dart';
import '../../features/company/domain/usecases/get_company_campaign.dart';
import '../../features/company/domain/usecases/get_company_campaigns.dart';
import '../../features/company/domain/usecases/get_company_leads.dart';
import '../../features/company/domain/usecases/get_company_profile.dart';
import '../../features/company/domain/usecases/get_company_project.dart';
import '../../features/company/domain/usecases/get_company_projects.dart';
import '../../features/company/domain/usecases/get_company_units.dart';
import '../../features/company/domain/usecases/update_company_agent.dart';
import '../../features/company/domain/usecases/update_company_campaign.dart';
import '../../features/company/domain/usecases/update_company_profile.dart';
import '../../features/company/domain/usecases/update_company_project.dart';
import '../../features/company/domain/usecases/update_company_unit.dart';
import '../../features/company/presentation/bloc/agents/company_agents_bloc.dart';
import '../../features/company/presentation/bloc/analytics/company_analytics_bloc.dart';
import '../../features/company/presentation/bloc/campaigns/company_campaigns_bloc.dart';
import '../../features/company/presentation/bloc/leads/company_leads_bloc.dart';
import '../../features/company/presentation/bloc/profile/company_profile_bloc.dart';
import '../../features/company/presentation/bloc/projects/company_projects_bloc.dart';

// Profile feature
import '../../features/shared/profile/data/datasources/profile_local_data_source.dart';
import '../../features/shared/profile/data/datasources/profile_remote_data_source.dart';
import '../../features/shared/profile/data/repositories/profile_repository_impl.dart';
import '../../features/shared/profile/domain/repositories/profile_repository.dart';
import '../../features/shared/profile/domain/usecases/cancel_site_visit.dart';
import '../../features/shared/profile/domain/usecases/delete_account.dart';
import '../../features/shared/profile/domain/usecases/get_profile.dart';
import '../../features/shared/profile/domain/usecases/get_site_visits.dart';
import '../../features/shared/profile/domain/usecases/update_profile.dart';
import '../../features/shared/profile/domain/usecases/update_site_visit_status.dart';
import '../../features/shared/profile/presentation/bloc/profile_bloc.dart';

// Role selection feature
import '../../features/shared/role_selection/data/datasources/role_selection_local_data_source.dart';
import '../../features/shared/role_selection/data/repositories/role_selection_repository_impl.dart';
import '../../features/shared/role_selection/domain/repositories/role_selection_repository.dart';
import '../../features/shared/role_selection/domain/usecases/save_selected_role.dart';
import '../../features/shared/role_selection/presentation/bloc/role_selection_bloc.dart';

// Register feature
import '../../features/shared/register/data/datasources/register_remote_data_source.dart';
import '../../features/shared/register/data/repositories/register_repository_impl.dart';
import '../../features/shared/register/domain/repositories/register_repository.dart';
import '../../features/shared/register/domain/usecases/register_user_usecase.dart';
import '../../features/shared/register/presentation/bloc/register_bloc.dart';

// Notifications feature
import '../../features/user/notifications/data/datasources/notification_remote_data_source.dart';
import '../../features/user/notifications/data/repositories/notification_repository_impl.dart';
import '../../features/user/notifications/domain/repositories/notification_repository.dart';
import '../../features/user/notifications/domain/usecases/delete_notification.dart';
import '../../features/user/notifications/domain/usecases/get_notification_history.dart';
import '../../features/user/notifications/domain/usecases/get_notifications.dart';
import '../../features/user/notifications/domain/usecases/mark_all_notifications_read.dart';
import '../../features/user/notifications/domain/usecases/mark_notification_read.dart';
import '../../features/user/notifications/presentation/bloc/notification_bloc.dart';

// Chat feature
import '../../features/user/chat/data/datasources/chat_remote_data_source.dart';
import '../../features/user/chat/data/repositories/chat_repository_impl.dart';
import '../../features/user/chat/domain/repositories/chat_repository.dart';
import '../../features/user/chat/domain/usecases/block_user.dart';
import '../../features/user/chat/domain/usecases/get_conversations.dart';
import '../../features/user/chat/domain/usecases/get_messages.dart';
import '../../features/user/chat/domain/usecases/get_or_create_room.dart';
import '../../features/user/chat/domain/usecases/mark_read.dart';
import '../../features/user/chat/domain/usecases/send_message.dart';
import '../../features/user/chat/domain/usecases/unblock_user.dart';
import '../../features/user/chat/domain/usecases/upload_chat_media.dart';
import '../../features/user/chat/presentation/bloc/chat_bloc.dart';
import '../../features/user/chat/presentation/bloc/conversations_bloc.dart';

// Theme
import '../theme/theme_cubit.dart';


// Contact feature
import '../../features/user/contact/data/datasources/contact_remote_data_source.dart';
import '../../features/user/contact/data/repositories/contact_repository_impl.dart';
import '../../features/user/contact/domain/repositories/contact_repository.dart';
import '../../features/user/contact/domain/usecases/get_contact_history.dart';
import '../../features/user/contact/domain/usecases/reveal_contact.dart';
import '../../features/user/contact/domain/usecases/send_enquiry.dart';
import '../../features/user/contact/presentation/bloc/contact_bloc.dart';

// Leads management feature
import '../../features/shared/leads/data/datasources/leads_remote_data_source.dart';
import '../../features/shared/leads/data/repositories/leads_repository_impl.dart';
import '../../features/shared/leads/domain/repositories/leads_repository.dart';
import '../../features/shared/leads/domain/usecases/assign_lead.dart';
import '../../features/shared/leads/domain/usecases/create_lead.dart';
import '../../features/shared/leads/domain/usecases/update_lead_status.dart';
import '../../features/shared/leads/presentation/bloc/leads_management_bloc.dart';

// Upload service
import '../services/upload_service.dart';

// Push notification service
import '../services/push_notification_service.dart';

// Feature selection feature
import '../../features/shared/feature_selection/data/datasources/feature_local_data_source.dart';
import '../../features/shared/feature_selection/data/repositories/feature_repository_impl.dart';
import '../../features/shared/feature_selection/domain/repositories/feature_repository.dart';
import '../../features/shared/feature_selection/domain/usecases/get_features.dart';
import '../../features/shared/feature_selection/domain/usecases/toggle_feature.dart';
import '../../features/shared/feature_selection/domain/usecases/save_features.dart';
import '../../features/shared/feature_selection/presentation/bloc/feature_selection_bloc.dart';

// Listings feature
import '../../features/listings/data/datasources/listings_remote_data_source.dart';
import '../../features/listings/data/repositories/listings_repository_impl.dart';
import '../../features/listings/domain/repositories/listings_repository.dart';
import '../../features/listings/domain/usecases/create_listing.dart' as listings_uc;
import '../../features/listings/domain/usecases/delete_listing.dart' as listings_uc;
import '../../features/listings/domain/usecases/delete_listing_media.dart' as listings_uc;
import '../../features/listings/domain/usecases/get_listing_by_id.dart';
import '../../features/listings/domain/usecases/get_listings.dart';
import '../../features/listings/domain/usecases/update_listing.dart' as listings_uc;
import '../../features/listings/domain/usecases/update_listing_status.dart' as listings_uc;
import '../../features/listings/presentation/bloc/listings_bloc.dart';

// Admin feature
import '../../features/admin/data/datasources/admin_remote_data_source.dart';
import '../../features/admin/data/repositories/admin_repository_impl.dart';
import '../../features/admin/domain/repositories/admin_repository.dart';
import '../../features/admin/domain/usecases/approve_listing.dart' as admin_uc;
import '../../features/admin/domain/usecases/get_admin_listings.dart';
import '../../features/admin/domain/usecases/get_admin_users.dart';
import '../../features/admin/domain/usecases/get_audit_logs.dart';
import '../../features/admin/domain/usecases/get_dashboard_stats.dart';
import '../../features/admin/domain/usecases/get_dispute_by_id.dart';
import '../../features/admin/domain/usecases/get_disputes.dart';
import '../../features/admin/domain/usecases/get_feature_flags.dart';
import '../../features/admin/domain/usecases/get_moderation_queue.dart';
import '../../features/admin/domain/usecases/get_platform_stats.dart';
import '../../features/admin/domain/usecases/get_reports.dart';
import '../../features/admin/domain/usecases/moderation_action.dart' as admin_uc;
import '../../features/admin/domain/usecases/reject_listing.dart' as admin_uc;
import '../../features/admin/domain/usecases/resolve_dispute.dart' as admin_uc;
import '../../features/admin/domain/usecases/resolve_report.dart' as admin_uc;
import '../../features/admin/domain/usecases/set_user_status.dart' as admin_uc;
import '../../features/admin/domain/usecases/update_feature_flag.dart';
import '../../features/admin/domain/usecases/update_user.dart' as admin_uc;
import '../../features/admin/presentation/bloc/admin_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // ─── External ─────────────────────────────────────────────────────────────
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(sharedPreferences);

  // Secure storage — EncryptedSharedPreferences survives hard resets on Android.
  const oldStorage = FlutterSecureStorage();
  const newStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
  );
  // One-time migration: move token from old backend to new encrypted backend.
  final existingInNew = await newStorage.read(key: 'auth_token');
  if (existingInNew == null) {
    final existingInOld = await oldStorage.read(key: 'auth_token');
    if (existingInOld != null) {
      await newStorage.write(key: 'auth_token', value: existingInOld);
      await oldStorage.delete(key: 'auth_token');
    }
  }
  sl.registerSingleton<FlutterSecureStorage>(newStorage);

  sl.registerLazySingleton<Dio>(
      () => ApiClient.create(secureStorage: sl()));

  // ─── Location ─────────────────────────────────────────────────────────────
  sl.registerLazySingleton<LocationService>(() => LocationService());

  // ─── Socket ───────────────────────────────────────────────────────────────
  // Singleton so every feature BLoC that needs the service gets the same instance.
  sl.registerLazySingleton<SocketBloc>(
    () => SocketBloc(baseUrl: AppConfig.socketUrl),
  );

  // ─── Splash ───────────────────────────────────────────────────────────────
  sl.registerFactory(() => SplashBloc(
        checkAuthStatus: sl(),
        checkOnboardingStatus: sl(),
        locationService: sl(),
      ));

  // ─── Auth ─────────────────────────────────────────────────────────────────
  sl.registerFactory(() => LoginBloc(
        login: sl(),
        logout: sl(),
        loginWithGoogle: sl(),
      ));
  sl.registerLazySingleton(() => CheckAuthStatus(sl()));
  sl.registerLazySingleton(() => Login(sl()));
  sl.registerLazySingleton(() => Logout(sl()));
  sl.registerLazySingleton(() => LoginWithGoogle(sl()));
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(secureStorage: sl()),
  );
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Onboarding ───────────────────────────────────────────────────────────
  sl.registerFactory(() => OnboardingBloc(
        getOnboardingSlides: sl(),
        markOnboardingComplete: sl(),
        checkOnboardingStatus: sl(),
      ));
  sl.registerLazySingleton(() => GetOnboardingSlides(sl()));
  sl.registerLazySingleton(() => MarkOnboardingComplete(sl()));
  sl.registerLazySingleton(() => CheckOnboardingStatus(sl()));
  sl.registerLazySingleton<OnboardingRepository>(
    () => OnboardingRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<OnboardingRemoteDataSource>(
    () => OnboardingRemoteDataSourceImpl(dio: sl()),
  );
  sl.registerLazySingleton<OnboardingLocalDataSource>(
    () => OnboardingLocalDataSourceImpl(sharedPreferences: sl()),
  );

  // ─── Search ───────────────────────────────────────────────────────────────
  sl.registerLazySingleton<SearchRemoteDataSource>(
    () => SearchRemoteDataSourceImpl(dio: sl()),
  );
  sl.registerLazySingleton<SearchRepository>(
    () => SearchRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton(() => SearchListingsUseCase(sl()));
  sl.registerLazySingleton(() => GetSearchSuggestionsUseCase(sl()));
  sl.registerLazySingleton(() => GetMapListingsUseCase(sl()));

  // ─── Search Result ────────────────────────────────────────────────────────
  sl.registerFactory(() => SearchResultBloc(searchListings: sl()));

  // ─── Saved Searches ──────────────────────────────────────────────────────
  sl.registerFactory(() => SavedSearchesBloc(
        getSavedSearches: sl(),
        saveSavedSearch: sl(),
        removeSavedSearch: sl(),
      ));
  sl.registerLazySingleton(() => GetSavedSearches(sl()));
  sl.registerLazySingleton(() => SaveSavedSearch(sl()));
  sl.registerLazySingleton(() => RemoveSavedSearch(sl()));
  sl.registerLazySingleton<SavedSearchesRepository>(
    () => SavedSearchesRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<SavedSearchesRemoteDataSource>(
    () => SavedSearchesRemoteDataSourceImpl(dio: sl()),
  );
  sl.registerLazySingleton<SavedSearchesLocalDataSource>(
    () => SavedSearchesLocalDataSourceImpl(sharedPreferences: sl()),
  );

  // ─── Home ─────────────────────────────────────────────────────────────────
  sl.registerFactory(() => HomeBloc(
        getFeaturedListings: sl(),
        getRecommendedListings: sl(),
        searchListings: sl(),
        getSearchSuggestions: sl(),
        getReputedSellers: sl(),
        getBlogArticles: sl(),
        getInvestmentOpportunities: sl(),
        locationService: sl(),
      ));
  sl.registerLazySingleton(() => GetFeaturedListings(sl()));
  sl.registerLazySingleton(() => GetRecommendedListings(sl()));
  sl.registerLazySingleton(() => SearchListings(sl()));
  sl.registerLazySingleton(() => GetSearchSuggestions(sl()));
  sl.registerLazySingleton(() => GetReputedSellers(sl()));
  sl.registerLazySingleton(() => GetBlogArticles(sl()));
  sl.registerLazySingleton(() => GetInvestmentOpportunities(sl()));
  sl.registerLazySingleton<HomeRepository>(
    () => HomeRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Property Details ────────────────────────────────────────────────────
  sl.registerFactory(() => PropertyDetailsBloc(
        getPropertyDetails: sl(),
        saveListing: sl(),
        revealPropertyContact: sl(),
      ));
  sl.registerLazySingleton(() => GetPropertyDetails(sl()));
  sl.registerLazySingleton(() => SaveListing(sl()));
  sl.registerLazySingleton(() => RevealPropertyContact(sl()));
  sl.registerLazySingleton<PropertyDetailsRepository>(
    () => PropertyDetailsRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<PropertyDetailsRemoteDataSource>(
    () => PropertyDetailsRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Reviews ────────────────────────────────────────────────────────────
  sl.registerFactory(() => ReviewsBloc(
        getPropertyReviews: sl(),
        submitReview: sl(),
        updateReview: sl(),
        deleteReview: sl(),
      ));
  sl.registerLazySingleton(() => GetPropertyReviews(sl()));
  sl.registerLazySingleton(() => SubmitReview(sl()));
  sl.registerLazySingleton(() => UpdateReview(sl()));
  sl.registerLazySingleton(() => DeleteReview(sl()));
  sl.registerLazySingleton<ReviewsRepository>(
    () => ReviewsRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ReviewsRemoteDataSource>(
    () => ReviewsRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Schedule Visit ─────────────────────────────────────────────────────
  sl.registerFactory(() => ScheduleVisitBloc(scheduleVisit: sl()));
  sl.registerLazySingleton(() => ScheduleVisit(sl()));
  sl.registerLazySingleton<ScheduleVisitRepository>(
    () => ScheduleVisitRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ScheduleVisitRemoteDataSource>(
    () => ScheduleVisitRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Saved Listings ─────────────────────────────────────────────────────
  sl.registerFactory(() => SavedListingsBloc(
        getSavedListings: sl(),
        addSavedListing: sl(),
        removeSavedListing: sl(),
      ));
  sl.registerLazySingleton(() => GetSavedListings(sl()));
  sl.registerLazySingleton(() => AddSavedListing(sl()));
  sl.registerLazySingleton(() => RemoveSavedListing(sl()));
  sl.registerLazySingleton<SavedListingsRepository>(
    () => SavedListingsRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<SavedListingsRemoteDataSource>(
    () => SavedListingsRemoteDataSourceImpl(dio: sl()),
  );
  sl.registerLazySingleton<SavedListingsLocalDataSource>(
    () => SavedListingsLocalDataSourceImpl(),
  );

  // ─── Add Listing ────────────────────────────────────────────────────────
  sl.registerFactory(() => AddListingBloc(
        createListing: sl(),
        uploadListingMedia: sl(),
        generateAiContent: sl(),
      ));
  sl.registerLazySingleton(() => CreateListing(sl()));
  sl.registerLazySingleton(() => UploadListingMedia(sl()));
  sl.registerLazySingleton(() => DeleteListingMedia(sl()));
  sl.registerLazySingleton(() => GenerateAiContent(sl()));
  sl.registerLazySingleton<AddListingRepository>(
    () => AddListingRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<AddListingRemoteDataSource>(
    () => AddListingRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Owner Dashboard ────────────────────────────────────────────────────
  sl.registerFactory(() => OwnerDashboardBloc(
        getOwnerProfile: sl(),
        updateOwnerProfile: sl(),
        deleteOwnerProfile: sl(),
        getOwnerListings: sl(),
        getOwnerInterests: sl(),
        getOwnerAnalytics: sl(),
      ));
  sl.registerFactoryParam<ManageListingBloc, OwnerListingEntity, void>(
    (listing, _) => ManageListingBloc(
      listing: listing,
      updateOwnerListing: sl(),
      updateOwnerListingStatus: sl(),
      deleteOwnerListing: sl(),
      uploadOwnerListingMedia: sl(),
      deleteOwnerListingMedia: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetOwnerProfile(sl()));
  sl.registerLazySingleton(() => UpdateOwnerProfile(sl()));
  sl.registerLazySingleton(() => DeleteOwnerProfile(sl()));
  sl.registerLazySingleton(() => GetOwnerListings(sl()));
  sl.registerLazySingleton(() => GetOwnerListing(sl()));
  sl.registerLazySingleton(() => GetOwnerInterests(sl()));
  sl.registerLazySingleton(() => GetOwnerAnalytics(sl()));
  sl.registerLazySingleton(() => DeleteOwnerListing(sl()));
  sl.registerLazySingleton(() => UpdateOwnerListing(sl()));
  sl.registerLazySingleton(() => UploadOwnerListingMedia(sl()));
  sl.registerLazySingleton(() => DeleteOwnerListingMedia(sl()));
  sl.registerLazySingleton(() => UpdateOwnerListingStatus(sl()));
  sl.registerLazySingleton<OwnerDashboardRepository>(
    () => OwnerDashboardRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<OwnerDashboardRemoteDataSource>(
    () => OwnerDashboardRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Seeker Interactions ─────────────────────────────────────────────────
  sl.registerFactory(() => SeekerInteractionsBloc(
        getOwnerSeekerInterests: sl(),
        getOwnerSiteVisits: sl(),
        respondToSiteVisit: sl(),
      ));
  sl.registerLazySingleton(() => GetOwnerSeekerInterests(sl()));
  sl.registerLazySingleton(() => GetOwnerSiteVisits(sl()));
  sl.registerLazySingleton(() => RespondToSiteVisit(sl()));
  sl.registerLazySingleton<SeekerInteractionsRepository>(
    () => SeekerInteractionsRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<SeekerInteractionsRemoteDataSource>(
    () => SeekerInteractionsRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Seller Dashboard ───────────────────────────────────────────────────
  // Legacy overview bloc
  sl.registerFactory(() => SellerDashboardBloc(
        getSellerListings: sl(),
        getSellerInquiries: sl(),
        getSellerAnalytics: sl(),
        featureSellerListing: sl(),
      ));
  // Profile bloc
  sl.registerFactory(() => SellerProfileBloc(getSellerProfile: sl()));
  // Listings CRUD bloc
  sl.registerFactory(() => SellerListingsBloc(
        getSellerListings: sl(),
        createSellerListing: sl(),
        getSellerListingDetail: sl(),
        updateSellerListing: sl(),
        deleteSellerListing: sl(),
        uploadSellerListingMedia: sl(),
        deleteSellerListingMedia: sl(),
      ));
  // Leads bloc
  sl.registerFactory(() => SellerLeadsBloc(
        getSellerLeads: sl(),
        sendCounterOffer: sl(),
      ));
  // Use cases
  sl.registerLazySingleton(() => GetSellerProfile(sl()));
  sl.registerLazySingleton(() => GetSellerListings(sl()));
  sl.registerLazySingleton(() => CreateSellerListing(sl()));
  sl.registerLazySingleton(() => GetSellerListingDetail(sl()));
  sl.registerLazySingleton(() => UpdateSellerListing(sl()));
  sl.registerLazySingleton(() => DeleteSellerListing(sl()));
  sl.registerLazySingleton(() => UploadSellerListingMedia(sl()));
  sl.registerLazySingleton(() => DeleteSellerListingMedia(sl()));
  sl.registerLazySingleton(() => GetSellerLeads(sl()));
  sl.registerLazySingleton(() => SendCounterOffer(sl()));
  sl.registerLazySingleton(() => GetSellerInquiries(sl()));
  sl.registerLazySingleton(() => GetSellerAnalytics(sl()));
  sl.registerLazySingleton(() => FeatureSellerListing(sl()));
  // Repository & data source
  sl.registerLazySingleton<SellerDashboardRepository>(
    () => SellerDashboardRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<SellerDashboardRemoteDataSource>(
    () => SellerDashboardRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Company Dashboard ──────────────────────────────────────────────────
  // BLoCs
  sl.registerFactory(() => CompanyProfileBloc(
        getCompanyProfile: sl(),
        createCompanyProfile: sl(),
        updateCompanyProfile: sl(),
      ));
  sl.registerFactory(() => CompanyProjectsBloc(
        getCompanyProjects: sl(),
        getCompanyProject: sl(),
        createCompanyProject: sl(),
        updateCompanyProject: sl(),
      ));
  sl.registerFactory(() => CompanyAgentsBloc(
        getCompanyAgents: sl(),
        addCompanyAgent: sl(),
        updateCompanyAgent: sl(),
      ));
  sl.registerFactory(() => CompanyLeadsBloc(
        getCompanyLeads: sl(),
        assignCompanyLead: sl(),
      ));
  sl.registerFactory(() => CompanyCampaignsBloc(
        getCompanyCampaigns: sl(),
        getCompanyCampaign: sl(),
        createCompanyCampaign: sl(),
        updateCompanyCampaign: sl(),
      ));
  sl.registerFactory(
      () => CompanyAnalyticsBloc(getCompanyAnalytics: sl()));

  // Use cases
  sl.registerLazySingleton(() => GetCompanyProfile(sl()));
  sl.registerLazySingleton(() => CreateCompanyProfile(sl()));
  sl.registerLazySingleton(() => UpdateCompanyProfile(sl()));
  sl.registerLazySingleton(() => GetCompanyProjects(sl()));
  sl.registerLazySingleton(() => GetCompanyProject(sl()));
  sl.registerLazySingleton(() => CreateCompanyProject(sl()));
  sl.registerLazySingleton(() => UpdateCompanyProject(sl()));
  sl.registerLazySingleton(() => GetCompanyUnits(sl()));
  sl.registerLazySingleton(() => AddCompanyUnit(sl()));
  sl.registerLazySingleton(() => UpdateCompanyUnit(sl()));
  sl.registerLazySingleton(() => GetCompanyAgents(sl()));
  sl.registerLazySingleton(() => AddCompanyAgent(sl()));
  sl.registerLazySingleton(() => UpdateCompanyAgent(sl()));
  sl.registerLazySingleton(() => GetCompanyLeads(sl()));
  sl.registerLazySingleton(() => AssignCompanyLead(sl()));
  sl.registerLazySingleton(() => GetCompanyAnalytics(sl()));
  sl.registerLazySingleton(() => BulkImportCompanyUnits(sl()));
  sl.registerLazySingleton(() => GetCompanyCampaigns(sl()));
  sl.registerLazySingleton(() => GetCompanyCampaign(sl()));
  sl.registerLazySingleton(() => CreateCompanyCampaign(sl()));
  sl.registerLazySingleton(() => UpdateCompanyCampaign(sl()));

  // Repository & data source
  sl.registerLazySingleton<CompanyDashboardRepository>(
    () => CompanyDashboardRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<CompanyDashboardRemoteDataSource>(
    () => CompanyDashboardRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Profile ─────────────────────────────────────────────────────────────
  sl.registerFactory(() => ProfileBloc(
        getProfile: sl(),
        updateProfile: sl(),
        getSiteVisits: sl(),
        cancelSiteVisit: sl(),
        updateSiteVisitStatus: sl(),
        deleteAccount: sl(),
      ));
  sl.registerLazySingleton(() => GetProfile(sl()));
  sl.registerLazySingleton(() => UpdateProfile(sl()));
  sl.registerLazySingleton(() => GetSiteVisits(sl()));
  sl.registerLazySingleton(() => CancelSiteVisit(sl()));
  sl.registerLazySingleton(() => UpdateSiteVisitStatus(sl()));
  sl.registerLazySingleton(() => DeleteAccount(sl()));
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<ProfileRemoteDataSource>(
    () => ProfileRemoteDataSourceImpl(dio: sl()),
  );
  sl.registerLazySingleton<ProfileLocalDataSource>(
    () => ProfileLocalDataSourceImpl(sharedPreferences: sl()),
  );

  // ─── Role Selection ───────────────────────────────────────────────────────
  sl.registerFactory(() => RoleSelectionBloc(saveSelectedRole: sl()));
  sl.registerLazySingleton(() => SaveSelectedRole(sl()));
  sl.registerLazySingleton<RoleSelectionRepository>(
    () => RoleSelectionRepositoryImpl(dataSource: sl()),
  );
  sl.registerLazySingleton<RoleSelectionLocalDataSource>(
    () => RoleSelectionLocalDataSourceImpl(sharedPreferences: sl()),
  );

  // ─── Register ─────────────────────────────────────────────────────────────
  sl.registerFactory(() => RegisterBloc(registerUser: sl()));
  sl.registerLazySingleton(() => RegisterUserUsecase(sl()));
  sl.registerLazySingleton<RegisterRepository>(
    () => RegisterRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<RegisterRemoteDataSource>(
    () => RegisterRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Theme ────────────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => ThemeCubit(sharedPreferences: sl()));

  // ─── Contact ─────────────────────────────────────────────────────────────
  sl.registerFactory(() => ContactBloc(
        revealContact: sl(),
        sendEnquiry: sl(),
        getContactHistory: sl(),
      ));
  sl.registerLazySingleton(() => RevealContact(sl()));
  sl.registerLazySingleton(() => SendEnquiry(sl()));
  sl.registerLazySingleton(() => GetContactHistory(sl()));
  sl.registerLazySingleton<ContactRepository>(
    () => ContactRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ContactRemoteDataSource>(
    () => ContactRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Leads Management ────────────────────────────────────────────────────
  sl.registerFactory(() => LeadsManagementBloc(
        createLead: sl(),
        assignLead: sl(),
        updateLeadStatus: sl(),
      ));
  sl.registerLazySingleton(() => CreateLead(sl()));
  sl.registerLazySingleton(() => AssignLead(sl()));
  sl.registerLazySingleton(() => UpdateLeadStatus(sl()));
  sl.registerLazySingleton<LeadsRepository>(
    () => LeadsRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<LeadsRemoteDataSource>(
    () => LeadsRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Upload Service ──────────────────────────────────────────────────────
  sl.registerLazySingleton(() => UploadService(dio: sl()));

  // ─── Push Notifications ──────────────────────────────────────────────────
  sl.registerLazySingleton(() => PushNotificationService(dio: sl()));

  // ─── Notifications ───────────────────────────────────────────────────────
  sl.registerFactory(() => NotificationBloc(
        getNotifications: sl(),
        getNotificationHistory: sl(),
        markNotificationRead: sl(),
        markAllNotificationsRead: sl(),
        deleteNotification: sl(),
        socketService: sl<SocketBloc>().service,
      ));
  sl.registerLazySingleton(() => GetNotifications(sl()));
  sl.registerLazySingleton(() => GetNotificationHistory(sl()));
  sl.registerLazySingleton(() => MarkNotificationRead(sl()));
  sl.registerLazySingleton(() => MarkAllNotificationsRead(sl()));
  sl.registerLazySingleton(() => DeleteNotification(sl()));
  sl.registerLazySingleton<NotificationRepository>(
    () => NotificationRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<NotificationRemoteDataSource>(
    () => NotificationRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Chat ─────────────────────────────────────────────────────────────────
  sl.registerFactory(() {
    final socketBloc = sl<SocketBloc>();
    // service may be null if not yet connected; BLoC guards against this via
    // the nullable stream subscriptions being set up lazily.
    final socketService = socketBloc.service ??
        UserSocketService(baseUrl: AppConfig.socketUrl, token: '');
    return ChatBloc(
      getOrCreateRoom: sl(),
      getMessages: sl(),
      sendMessage: sl(),
      markRead: sl(),
      blockUser: sl(),
      unblockUser: sl(),
      uploadChatMedia: sl(),
      socketService: socketService,
      currentUserId: sl<SharedPreferences>().getString('userId') ?? '',
    );
  });
  sl.registerFactory(() {
    final socketBloc = sl<SocketBloc>();
    final socketService = socketBloc.service ??
        UserSocketService(baseUrl: AppConfig.socketUrl, token: '');
    return ConversationsBloc(
      getConversations: sl(),
      socketService: socketService,
    );
  });
  sl.registerLazySingleton(() => GetOrCreateRoom(sl()));
  sl.registerLazySingleton(() => GetMessages(sl()));
  sl.registerLazySingleton(() => SendMessage(sl()));
  sl.registerLazySingleton(() => MarkRead(sl()));
  sl.registerLazySingleton(() => GetConversations(sl()));
  sl.registerLazySingleton(() => BlockUser(sl()));
  sl.registerLazySingleton(() => UnblockUser(sl()));
  sl.registerLazySingleton(() => UploadChatMedia(sl()));
  sl.registerLazySingleton<ChatRepository>(
    () => ChatRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ChatRemoteDataSource>(
    () => ChatRemoteDataSourceImpl(dio: sl(), sharedPreferences: sl()),
  );

  // ─── Feature Selection ────────────────────────────────────────────────────
  sl.registerFactory(() => FeatureSelectionBloc(
        getFeatures: sl(),
        toggleFeature: sl(),
        saveFeatures: sl(),
      ));
  sl.registerLazySingleton(() => GetFeatures(sl()));
  sl.registerLazySingleton(() => ToggleFeature(sl()));
  sl.registerLazySingleton(() => SaveFeatures(sl()));
  sl.registerLazySingleton<FeatureRepository>(
    () => FeatureRepositoryImpl(dataSource: sl()),
  );
  sl.registerLazySingleton<FeatureLocalDataSource>(
    () => FeatureLocalDataSourceImpl(sharedPreferences: sl()),
  );

  // ─── Listings ─────────────────────────────────────────────────────────────
  sl.registerFactory(() => ListingsBloc(
        getListings: sl(),
        getListingById: sl(),
        createListing: sl(),
        updateListing: sl(),
        deleteListing: sl(),
        updateListingStatus: sl(),
        deleteListingMedia: sl(),
      ));
  sl.registerLazySingleton(() => GetListings(sl()));
  sl.registerLazySingleton(() => GetListingById(sl()));
  sl.registerLazySingleton(() => listings_uc.CreateListingUseCase(sl()));
  sl.registerLazySingleton(() => listings_uc.UpdateListing(sl()));
  sl.registerLazySingleton(() => listings_uc.DeleteListing(sl()));
  sl.registerLazySingleton(() => listings_uc.UpdateListingStatus(sl()));
  sl.registerLazySingleton(() => listings_uc.DeleteListingMediaUseCase(sl()));
  sl.registerLazySingleton<ListingsRepository>(
    () => ListingsRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ListingsRemoteDataSource>(
    () => ListingsRemoteDataSourceImpl(dio: sl()),
  );

  // ─── Admin ────────────────────────────────────────────────────────────────
  sl.registerFactory(() => AdminBloc(
        getDashboardStats: sl(),
        getPlatformStats: sl(),
        getAdminUsers: sl(),
        setUserStatusUC: sl(),
        updateUserUC: sl(),
        getFeatureFlags: sl(),
        updateFeatureFlag: sl(),
        getModerationQueue: sl(),
        getReports: sl(),
        resolveReportUC: sl(),
        getAdminListings: sl(),
        approveListingUC: sl(),
        rejectListingUC: sl(),
        getAuditLogs: sl(),
        getDisputes: sl(),
        getDisputeById: sl(),
        resolveDisputeUC: sl(),
        moderationActionUC: sl(),
      ));
  sl.registerLazySingleton(() => GetDashboardStats(sl()));
  sl.registerLazySingleton(() => GetPlatformStats(sl()));
  sl.registerLazySingleton(() => GetAdminUsers(sl()));
  sl.registerLazySingleton(() => admin_uc.SetUserStatus(sl()));
  sl.registerLazySingleton(() => admin_uc.UpdateUser(sl()));
  sl.registerLazySingleton(() => GetFeatureFlags(sl()));
  sl.registerLazySingleton(() => UpdateFeatureFlag(sl()));
  sl.registerLazySingleton(() => GetModerationQueue(sl()));
  sl.registerLazySingleton(() => GetReports(sl()));
  sl.registerLazySingleton(() => admin_uc.ResolveReport(sl()));
  sl.registerLazySingleton(() => GetAdminListings(sl()));
  sl.registerLazySingleton(() => admin_uc.ApproveListing(sl()));
  sl.registerLazySingleton(() => admin_uc.RejectListing(sl()));
  sl.registerLazySingleton(() => GetAuditLogs(sl()));
  sl.registerLazySingleton(() => GetDisputes(sl()));
  sl.registerLazySingleton(() => GetDisputeById(sl()));
  sl.registerLazySingleton(() => admin_uc.ResolveDispute(sl()));
  sl.registerLazySingleton(() => admin_uc.ModerationAction(sl()));
  sl.registerLazySingleton<AdminRepository>(
    () => AdminRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<AdminRemoteDataSource>(
    () => AdminRemoteDataSourceImpl(dio: sl()),
  );
}
