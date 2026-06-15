enum LeadStatus {
  newLead,
  contacted,
  siteVisit,
  negotiation,
  closed,
  lost;

  String get label => switch (this) {
        LeadStatus.newLead => 'New',
        LeadStatus.contacted => 'Contacted',
        LeadStatus.siteVisit => 'Site Visit',
        LeadStatus.negotiation => 'Negotiation',
        LeadStatus.closed => 'Closed',
        LeadStatus.lost => 'Lost',
      };

  static LeadStatus fromString(String raw) {
    final normalized = raw.toLowerCase().replaceAll('_', '');
    return switch (normalized) {
      'new' => LeadStatus.newLead,
      'contacted' => LeadStatus.contacted,
      'sitevisit' => LeadStatus.siteVisit,
      'negotiation' => LeadStatus.negotiation,
      'closed' => LeadStatus.closed,
      'lost' => LeadStatus.lost,
      _ => LeadStatus.newLead,
    };
  }
}

enum LeadScore {
  hot,
  warm,
  cold;

  String get label => switch (this) {
        LeadScore.hot => 'Hot',
        LeadScore.warm => 'Warm',
        LeadScore.cold => 'Cold',
      };

  static LeadScore fromString(String raw) => LeadScore.values.firstWhere(
        (s) => s.name == raw.toLowerCase(),
        orElse: () => LeadScore.cold,
      );
}
