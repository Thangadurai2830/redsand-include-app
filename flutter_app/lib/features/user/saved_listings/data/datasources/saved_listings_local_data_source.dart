import '../models/saved_listing_model.dart';

abstract class SavedListingsLocalDataSource {
  Future<List<SavedListingModel>> getSavedListings();
  Future<void> removeSavedListing(String listingId);
}

class SavedListingsLocalDataSourceImpl implements SavedListingsLocalDataSource {
  @override
  Future<List<SavedListingModel>> getSavedListings() async {
    return const [];
  }

  @override
  Future<void> removeSavedListing(String listingId) async {}
}
