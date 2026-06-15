import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../di/injection_container.dart' as di;

// Shared
import '../../features/shared/splash/presentation/bloc/splash_bloc.dart';
import '../../features/shared/splash/presentation/pages/splash_page.dart';
import '../../features/shared/auth/presentation/pages/login_page.dart';
import '../../features/shared/auth/domain/entities/user_role.dart';
import '../../features/shared/register/presentation/bloc/register_bloc.dart';
import '../../features/shared/register/presentation/pages/register_page.dart';
import '../../features/shared/onboarding/presentation/bloc/onboarding_bloc.dart';
import '../../features/shared/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/shared/role_selection/presentation/pages/role_selection_page.dart';
import '../../features/shared/profile/presentation/pages/profile_page.dart';
import '../../features/shared/filter/presentation/pages/filter_page.dart';
import '../../features/shared/filter/domain/entities/filter_entity.dart';
import '../../features/user/home/domain/entities/listing_entity.dart';

// User
import '../../features/user/dashboard/presentation/pages/user_dashboard_page.dart';
import '../../features/user/home/presentation/bloc/home_bloc.dart';
import '../../features/user/home/presentation/bloc/home_event.dart';
import '../../features/user/home/presentation/pages/home_page.dart';
import '../../features/user/search_result/presentation/bloc/search_result_bloc.dart';
import '../../features/user/search_result/presentation/pages/search_result_page.dart';
import '../../features/user/property_details/presentation/bloc/property_details_bloc.dart';
import '../../features/user/property_details/presentation/pages/property_details_page.dart';
import '../../features/user/saved_listings/presentation/bloc/saved_listings_bloc.dart';
import '../../features/user/saved_listings/presentation/pages/saved_listings_page.dart';
import '../../features/user/saved_searches/presentation/bloc/saved_searches_bloc.dart';
import '../../features/user/saved_searches/presentation/pages/saved_searches_page.dart';
import '../../features/user/schedule_visit/presentation/pages/schedule_visit_page.dart';
import '../../features/user/reviews/presentation/bloc/reviews_bloc.dart';
import '../../features/user/reviews/presentation/pages/reviews_page.dart';
import '../../features/user/chat/presentation/bloc/chat_bloc.dart';
import '../../features/user/chat/presentation/bloc/conversations_bloc.dart';
import '../../features/user/chat/presentation/pages/chat_room_page.dart';
import '../../features/user/chat/presentation/pages/conversations_page.dart';
import '../../features/user/notifications/presentation/bloc/notification_bloc.dart';
import '../../features/user/notifications/presentation/bloc/notification_event.dart';
import '../../features/user/notifications/presentation/pages/notifications_page.dart';
import '../../features/user/contact/presentation/bloc/contact_bloc.dart';
import '../../features/user/contact/presentation/pages/contact_history_page.dart';

// Owner
import '../../features/owner/presentation/pages/owner_dashboard_page.dart';
import '../../features/owner/add_listing/presentation/bloc/add_listing_bloc.dart';
import '../../features/owner/add_listing/presentation/pages/add_listing_page.dart';
import '../../features/owner/presentation/bloc/manage_listing_bloc.dart';
import '../../features/owner/presentation/pages/manage_listing_page.dart';
import '../../features/owner/seeker_interactions/presentation/bloc/seeker_interactions_bloc.dart';
import '../../features/owner/seeker_interactions/presentation/pages/seeker_interactions_page.dart';
import '../../features/owner/domain/entities/owner_listing_entity.dart';

// Seller
import '../../features/seller/presentation/pages/seller_home_page.dart';
import '../../features/seller/presentation/pages/seller_manage_listing_page.dart';
import '../../features/seller/add_listing/presentation/seller_add_listing_page.dart';
import '../../features/seller/domain/entities/seller_listing_entity.dart';
import '../../features/seller/presentation/bloc/seller_listings_bloc.dart';

// Company
import '../../features/company/presentation/pages/company_dashboard_page.dart';

// Admin
import '../../features/admin/presentation/pages/admin_dashboard_page.dart';

// ── Route argument bundles ────────────────────────────────────────────────────

class FilterPageArgs {
  final FilterEntity initialFilter;
  const FilterPageArgs({required this.initialFilter});
}

class SearchResultArgs {
  final String query;
  final FilterEntity initialFilter;
  const SearchResultArgs({required this.query, required this.initialFilter});
}

class PropertyDetailsArgs {
  final ListingEntity listing;
  const PropertyDetailsArgs({required this.listing});
}

class ScheduleVisitArgs {
  final ListingEntity listing;
  const ScheduleVisitArgs({required this.listing});
}

class ReviewsArgs {
  final ListingEntity listing;
  const ReviewsArgs({required this.listing});
}

class ChatRoomArgs {
  final String? roomId;
  final String? otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  const ChatRoomArgs({
    this.roomId,
    this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

abstract final class AppRoutes {
  static const splash          = '/';
  static const login           = '/login';
  static const register        = '/register';
  static const onboarding      = '/onboarding';
  static const roleSelection   = '/role-selection';
  static const profile         = '/profile';
  static const filter          = '/filter';

  // User
  static const userDashboard   = '/user/dashboard';
  static const home            = '/user/home';
  static const searchResult    = '/user/search-result';
  static const propertyDetails = '/user/property-details';
  static const savedListings   = '/user/saved-listings';
  static const savedSearches   = '/user/saved-searches';
  static const scheduleVisit   = '/user/schedule-visit';
  static const reviews         = '/user/reviews';
  static const conversations   = '/user/conversations';
  static const chatRoom        = '/user/chat-room';
  static const notifications   = '/user/notifications';
  static const contactHistory  = '/user/contact-history';

  // Owner
  static const ownerDashboard  = '/owner/dashboard';
  static const addListing      = '/owner/add-listing';
  static const manageListing   = '/owner/manage-listing';
  static const seekerLeads     = '/owner/seeker-leads';
  // Seller
  static const sellerDashboard     = '/seller/dashboard';
  static const sellerAddListing    = '/seller/add-listing';
  static const sellerManageListing = '/seller/manage-listing';

  // Company
  static const companyDashboard = '/company/dashboard';

  // Admin
  static const adminDashboard  = '/admin/dashboard';
}

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;

    switch (settings.name) {
      // ── Splash ──────────────────────────────────────────────────────────────
      case AppRoutes.splash:
        return _fade(BlocProvider(
          create: (_) => di.sl<SplashBloc>(),
          child: const SplashPage(),
        ));

      // ── Auth ────────────────────────────────────────────────────────────────
      case AppRoutes.roleSelection:
        return _slide(const RoleSelectionPage());

      case AppRoutes.login:
        final role = args is UserRole ? args : null;
        return _slide(LoginPage(selectedRole: role));

      case AppRoutes.register:
        return _slide(BlocProvider(
          create: (_) => di.sl<RegisterBloc>(),
          child: const RegisterPage(),
        ));

      case AppRoutes.onboarding:
        return _fade(BlocProvider(
          create: (_) => di.sl<OnboardingBloc>(),
          child: const OnboardingPage(),
        ));

      // ── Shared ──────────────────────────────────────────────────────────────
      case AppRoutes.profile:
        return _slide(const ProfilePage());

      case AppRoutes.filter:
        final filterArgs = args as FilterPageArgs;
        return _slide(FilterPage(initialFilter: filterArgs.initialFilter));

      // ── User ────────────────────────────────────────────────────────────────
      case AppRoutes.userDashboard:
        final isGuest = args is bool ? args : false;
        return _fade(UserDashboardPage(isGuest: isGuest));

      case AppRoutes.home:
        return _slide(BlocProvider(
          create: (_) => di.sl<HomeBloc>()..add(const LoadHomeData()),
          child: const HomePage(),
        ));

      case AppRoutes.searchResult:
        final srArgs = args as SearchResultArgs;
        return _slide(BlocProvider(
          create: (_) => di.sl<SearchResultBloc>(),
          child: SearchResultPage(
            query: srArgs.query,
            initialFilter: srArgs.initialFilter,
          ),
        ));

      case AppRoutes.propertyDetails:
        final pdArgs = args as PropertyDetailsArgs;
        return _slide(BlocProvider(
          create: (_) => di.sl<PropertyDetailsBloc>(),
          child: PropertyDetailsPage(listing: pdArgs.listing),
        ));

      case AppRoutes.savedListings:
        return _slide(BlocProvider(
          create: (_) => di.sl<SavedListingsBloc>(),
          child: const SavedListingsPage(),
        ));

      case AppRoutes.savedSearches:
        return _slide(BlocProvider(
          create: (_) => di.sl<SavedSearchesBloc>(),
          child: const SavedSearchesPage(),
        ));

      case AppRoutes.scheduleVisit:
        final svArgs = args as ScheduleVisitArgs;
        return _slide(ScheduleVisitPage(listing: svArgs.listing));

      case AppRoutes.reviews:
        final rvArgs = args as ReviewsArgs;
        return _slide(BlocProvider(
          create: (_) => di.sl<ReviewsBloc>(),
          child: ReviewsPage(listing: rvArgs.listing),
        ));

      case AppRoutes.conversations:
        return _slide(BlocProvider(
          create: (_) => di.sl<ConversationsBloc>(),
          child: const ConversationsPage(),
        ));

      case AppRoutes.chatRoom:
        final crArgs = args as ChatRoomArgs;
        return _slide(BlocProvider(
          create: (_) => di.sl<ChatBloc>(),
          child: ChatRoomPage(
            roomId: crArgs.roomId,
            otherUserId: crArgs.otherUserId,
            otherUserName: crArgs.otherUserName,
            otherUserAvatar: crArgs.otherUserAvatar,
          ),
        ));

      case AppRoutes.notifications:
        return _slide(BlocProvider(
          create: (_) => di.sl<NotificationBloc>()
            ..add(const NotificationsLoadRequested()),
          child: const NotificationsPage(),
        ));

      case AppRoutes.contactHistory:
        return _slide(BlocProvider(
          create: (_) => di.sl<ContactBloc>(),
          child: const ContactHistoryPage(),
        ));

      // ── Owner ────────────────────────────────────────────────────────────────
      case AppRoutes.ownerDashboard:
        return _fade(const OwnerDashboardPage());

      case AppRoutes.addListing:
        return _slide(BlocProvider(
          create: (_) => di.sl<AddListingBloc>(),
          child: const AddListingPage(),
        ));

      case AppRoutes.manageListing:
        final mlListing = args as OwnerListingEntity;
        return _slide(BlocProvider<ManageListingBloc>(
          create: (_) => di.sl<ManageListingBloc>(param1: mlListing, param2: null),
          child: ManageListingPage(listing: mlListing),
        ));

      case AppRoutes.seekerLeads:
        return _slide(BlocProvider(
          create: (_) => di.sl<SeekerInteractionsBloc>(),
          child: const SeekerInteractionsPage(),
        ));

      // ── Seller ───────────────────────────────────────────────────────────────
      case AppRoutes.sellerDashboard:
        return _fade(const SellerHomePage());

      case AppRoutes.sellerAddListing:
        return _slide(const SellerAddListingPage());

      case AppRoutes.sellerManageListing:
        final slListing = args as SellerListingEntity;
        return _slide(BlocProvider.value(
          value: di.sl<SellerListingsBloc>(),
          child: SellerManageListingPage(listing: slListing),
        ));

      // ── Company ───────────────────────────────────────────────────────────────
      case AppRoutes.companyDashboard:
        return _fade(const CompanyDashboardPage());

      // ── Admin ─────────────────────────────────────────────────────────────────
      case AppRoutes.adminDashboard:
        return _fade(const AdminDashboardPage());

      default:
        return _fade(const _NotFoundPage());
    }
  }

  static PageRouteBuilder<void> _fade(Widget page) => PageRouteBuilder(
        pageBuilder: (_, a, __) => page,
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 300),
      );

  static PageRouteBuilder<void> _slide(Widget page) => PageRouteBuilder(
        pageBuilder: (_, a, __) => page,
        transitionsBuilder: (_, a, __, child) => SlideTransition(
          position: Tween(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 280),
      );
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Text(
            '404 — Page not found',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
}
