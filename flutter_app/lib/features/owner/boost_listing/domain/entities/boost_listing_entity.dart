enum BoostPlan { featuredSlot, homepagePlacement, boostedBadge }

extension BoostPlanX on BoostPlan {
  String get apiValue {
    switch (this) {
      case BoostPlan.featuredSlot:
        return 'featuredSlot';
      case BoostPlan.homepagePlacement:
        return 'homepagePlacement';
      case BoostPlan.boostedBadge:
        return 'boostedBadge';
    }
  }

  /// Backend boostType values: FEATURED, TOP_SEARCH, HIGHLIGHTED
  String get boostType {
    switch (this) {
      case BoostPlan.featuredSlot:
        return 'FEATURED';
      case BoostPlan.homepagePlacement:
        return 'TOP_SEARCH';
      case BoostPlan.boostedBadge:
        return 'HIGHLIGHTED';
    }
  }

  int get defaultDuration {
    switch (this) {
      case BoostPlan.featuredSlot:
        return 7;
      case BoostPlan.homepagePlacement:
        return 30;
      case BoostPlan.boostedBadge:
        return 14;
    }
  }

  String get label {
    switch (this) {
      case BoostPlan.featuredSlot:
        return 'Featured Slot';
      case BoostPlan.homepagePlacement:
        return 'Homepage Placement';
      case BoostPlan.boostedBadge:
        return 'Boosted Badge';
    }
  }

  String get description {
    switch (this) {
      case BoostPlan.featuredSlot:
        return 'Pin your listing to the top of search results for 7 days.';
      case BoostPlan.homepagePlacement:
        return 'Show your listing in the Featured section on the homepage.';
      case BoostPlan.boostedBadge:
        return 'Add a Boosted badge to your card to attract more clicks.';
    }
  }
}

class BoostResultEntity {
  final String listingId;
  final BoostPlan plan;
  final bool isBoosted;
  final DateTime? boostedUntil;

  const BoostResultEntity({
    required this.listingId,
    required this.plan,
    required this.isBoosted,
    this.boostedUntil,
  });
}
