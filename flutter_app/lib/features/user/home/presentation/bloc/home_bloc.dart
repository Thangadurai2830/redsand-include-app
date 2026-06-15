import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/services/location_service.dart';
import '../../../../../core/usecases/usecase.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/search_params.dart';
import '../../domain/usecases/get_home_data.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetFeaturedListings getFeaturedListings;
  final GetRecommendedListings getRecommendedListings;
  final SearchListings searchListings;
  final GetSearchSuggestions getSearchSuggestions;
  final GetReputedSellers getReputedSellers;
  final GetBlogArticles getBlogArticles;
  final GetInvestmentOpportunities getInvestmentOpportunities;
  final LocationService locationService;

  HomeBloc({
    required this.getFeaturedListings,
    required this.getRecommendedListings,
    required this.searchListings,
    required this.getSearchSuggestions,
    required this.getReputedSellers,
    required this.getBlogArticles,
    required this.getInvestmentOpportunities,
    required this.locationService,
  }) : super(const HomeInitial()) {
    on<LoadHomeData>(_onLoadHomeData);
    on<ToggleListingFor>(_onToggleListingFor);
    on<SearchQueryChanged>(_onSearchQueryChanged);
    on<SubmitSearch>(_onSubmitSearch);
    on<ClearSearch>(_onClearSearch);
    on<HomeRefreshRequested>(_onRefreshRequested);
    on<HomeListingUpdatedSocket>(_onListingUpdatedSocket);
    on<HomeListingNewSocket>(_onListingNewSocket);
  }

  /// Checks GPS before loading. Returns false and emits the right state if blocked.
  Future<bool> _ensureLocation(Emitter<HomeState> emit) async {
    final result = await locationService.refresh();
    switch (result.status) {
      case LocationStatus.serviceDisabled:
        emit(const HomeLocationDisabled());
        return false;
      case LocationStatus.permissionPermanentlyDenied:
        emit(const HomeLocationPermissionDenied());
        return false;
      case LocationStatus.permissionDenied:
        emit(const HomeLocationDisabled());
        return false;
      case LocationStatus.granted:
        return true;
      case LocationStatus.error:
        return true; // allow load even if position fetch failed
    }
  }

  Future<void> _onLoadHomeData(
      LoadHomeData event, Emitter<HomeState> emit) async {
    emit(const HomeLoading());

    if (!await _ensureLocation(emit)) return;

    final listingParam = ListingParams(listingFor: event.listingFor);
    const noParams = NoParams();

    final featuredResult = await getFeaturedListings(listingParam);
    final recommendedResult = await getRecommendedListings(listingParam);

    if (featuredResult.isLeft() || recommendedResult.isLeft()) {
      emit(const HomeError('Failed to load listings'));
      return;
    }

    final sellersResult = await getReputedSellers(noParams);
    final blogsResult = await getBlogArticles(noParams);
    final investmentsResult = await getInvestmentOpportunities(noParams);

    emit(HomeLoaded(
      featuredListings: featuredResult.getOrElse(() => const []),
      recommendedListings: recommendedResult.getOrElse(() => const []),
      sellers: sellersResult.getOrElse(() => const []),
      blogArticles: blogsResult.getOrElse(() => const []),
      investments: investmentsResult.getOrElse(() => const []),
      listingFor: event.listingFor,
    ));
  }

  Future<void> _onToggleListingFor(
      ToggleListingFor event, Emitter<HomeState> emit) async {
    final current = state;
    if (current is! HomeLoaded) return;

    emit(HomeRefreshing(
      featuredListings: current.featuredListings,
      recommendedListings: current.recommendedListings,
      sellers: current.sellers,
      blogArticles: current.blogArticles,
      investments: current.investments,
      listingFor: event.listingFor,
    ));

    final featuredResult =
        await getFeaturedListings(ListingParams(listingFor: event.listingFor));
    final recommendedResult = await getRecommendedListings(
        ListingParams(listingFor: event.listingFor));

    emit(current.copyWith(
      featuredListings:
          featuredResult.getOrElse(() => current.featuredListings),
      recommendedListings:
          recommendedResult.getOrElse(() => current.recommendedListings),
      listingFor: event.listingFor,
    ));
  }

  Future<void> _onSearchQueryChanged(
      SearchQueryChanged event, Emitter<HomeState> emit) async {
    if (event.query.isEmpty) {
      add(const ClearSearch());
      return;
    }
    final result =
        await getSearchSuggestions(SuggestionParams(query: event.query));
    result.fold(
      (_) {},
      (suggestions) => emit(HomeSearchSuggestionsLoaded(suggestions)),
    );
  }

  Future<void> _onSubmitSearch(
      SubmitSearch event, Emitter<HomeState> emit) async {
    emit(const HomeLoading());
    final listingFor =
        (state is HomeLoaded) ? (state as HomeLoaded).listingFor : 'rent';
    final result = await searchListings(
      SearchParams(query: event.query, listingFor: listingFor),
    );
    result.fold(
      (_) => emit(const HomeError('Search failed')),
      (results) =>
          emit(HomeSearchResultsLoaded(results: results, query: event.query)),
    );
  }

  void _onClearSearch(ClearSearch event, Emitter<HomeState> emit) {
    final listingFor =
        (state is HomeLoaded) ? (state as HomeLoaded).listingFor : 'rent';
    add(LoadHomeData(listingFor: listingFor));
  }

  Future<void> _onRefreshRequested(
    HomeRefreshRequested event,
    Emitter<HomeState> emit,
  ) async {
    final current = state;
    final listingFor = current is HomeLoaded ? current.listingFor : 'rent';
    await _onLoadHomeData(LoadHomeData(listingFor: listingFor), emit);
  }

  void _onListingUpdatedSocket(
    HomeListingUpdatedSocket event,
    Emitter<HomeState> emit,
  ) {
    final current = state;
    if (current is! HomeLoaded) return;

    final id = event.data['id'] as String?;
    if (id == null) return;

    emit(current.copyWith(
      featuredListings: _patchListing(current.featuredListings, id, event.data),
      recommendedListings:
          _patchListing(current.recommendedListings, id, event.data),
    ));
  }

  void _onListingNewSocket(
    HomeListingNewSocket event,
    Emitter<HomeState> emit,
  ) {
    final current = state;
    if (current is! HomeLoaded) return;

    final listing = _listingFromSocket(event.data);
    if (listing == null) return;

    final alreadyExists =
        current.featuredListings.any((l) => l.id == listing.id);
    if (alreadyExists) return;

    emit(current.copyWith(
      featuredListings: [listing, ...current.featuredListings],
    ));
  }

  List<ListingEntity> _patchListing(
    List<ListingEntity> listings,
    String id,
    Map<String, dynamic> data,
  ) {
    return listings.map((l) {
      if (l.id != id) return l;
      return ListingEntity(
        id: l.id,
        title: data['title'] as String? ?? l.title,
        locality: data['locality'] as String? ?? l.locality,
        city: data['city'] as String? ?? l.city,
        price: (data['price'] as num?)?.toDouble() ?? l.price,
        type: data['type'] as String? ?? l.type,
        listingFor: data['listingFor'] as String? ?? l.listingFor,
        imageUrl: data['imageUrl'] as String? ?? l.imageUrl,
        isPremium: data['isPremium'] as bool? ?? l.isPremium,
        isBoosted: data['isBoosted'] as bool? ?? l.isBoosted,
        bedrooms: data['bedrooms'] as int? ?? l.bedrooms,
        areaSqft: (data['areaSqft'] as num?)?.toDouble() ?? l.areaSqft,
        latitude: (data['latitude'] as num?)?.toDouble() ?? l.latitude,
        longitude: (data['longitude'] as num?)?.toDouble() ?? l.longitude,
        amenities: (data['amenities'] as List?)?.cast<String>() ?? l.amenities,
      );
    }).toList();
  }

  ListingEntity? _listingFromSocket(Map<String, dynamic> data) {
    try {
      return ListingEntity(
        id: data['id'] as String,
        title: data['title'] as String,
        locality: data['locality'] as String? ?? '',
        city: data['city'] as String? ?? '',
        price: (data['price'] as num).toDouble(),
        type: data['type'] as String? ?? 'apartment',
        listingFor: data['listingFor'] as String? ?? 'rent',
        imageUrl: data['imageUrl'] as String? ?? '',
        isPremium: data['isPremium'] as bool? ?? false,
        isBoosted: data['isBoosted'] as bool? ?? false,
        bedrooms: data['bedrooms'] as int? ?? 0,
        areaSqft: (data['areaSqft'] as num?)?.toDouble() ?? 0.0,
        latitude: (data['latitude'] as num?)?.toDouble(),
        longitude: (data['longitude'] as num?)?.toDouble(),
        amenities: (data['amenities'] as List?)?.cast<String>() ?? const [],
      );
    } catch (_) {
      return null;
    }
  }
}
