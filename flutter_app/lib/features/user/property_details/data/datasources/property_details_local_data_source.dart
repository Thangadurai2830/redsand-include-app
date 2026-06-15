import '../../../home/domain/entities/listing_entity.dart';
import '../../domain/entities/property_details_entity.dart';

abstract class PropertyDetailsLocalDataSource {
  PropertyDetailsEntity? getForDummyListing(ListingEntity listing);
}

class PropertyDetailsLocalDataSourceImpl
    implements PropertyDetailsLocalDataSource {
  @override
  PropertyDetailsEntity? getForDummyListing(ListingEntity listing) => null;
}
