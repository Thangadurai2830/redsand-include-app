enum ListingStatus { draft, pending, active, sold, rented }

extension ListingStatusX on ListingStatus {
  String get apiValue => name;

  String get label {
    switch (this) {
      case ListingStatus.draft:
        return 'Draft';
      case ListingStatus.pending:
        return 'Pending';
      case ListingStatus.active:
        return 'Active';
      case ListingStatus.sold:
        return 'Sold';
      case ListingStatus.rented:
        return 'Rented';
    }
  }
}

ListingStatus listingStatusFromApi(String? value) {
  switch (value?.trim().toLowerCase()) {
    case 'draft':
      return ListingStatus.draft;
    case 'pending':
      return ListingStatus.pending;
    case 'active':
    case 'approved':
      return ListingStatus.active;
    case 'sold':
      return ListingStatus.sold;
    case 'rented':
      return ListingStatus.rented;
    default:
      return ListingStatus.pending;
  }
}
