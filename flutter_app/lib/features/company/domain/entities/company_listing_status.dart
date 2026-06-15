enum CompanyListingStatus {
  draft,
  pending,
  approved,
  flagged,
  leased;

  String get label => switch (this) {
        CompanyListingStatus.draft => 'Draft',
        CompanyListingStatus.pending => 'Pending',
        CompanyListingStatus.approved => 'Approved',
        CompanyListingStatus.flagged => 'Flagged',
        CompanyListingStatus.leased => 'Leased',
      };
}
