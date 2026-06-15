enum SellerListingStatus {
  draft,
  pending,
  approved,
  flagged,
  sold;

  String get label => switch (this) {
        SellerListingStatus.draft => 'Draft',
        SellerListingStatus.pending => 'Pending',
        SellerListingStatus.approved => 'Approved',
        SellerListingStatus.flagged => 'Flagged',
        SellerListingStatus.sold => 'Sold',
      };
}
