enum UnitStatus {
  pending,
  available,
  sold,
  reserved;

  String get label => switch (this) {
        UnitStatus.pending => 'Pending',
        UnitStatus.available => 'Available',
        UnitStatus.sold => 'Sold',
        UnitStatus.reserved => 'Reserved',
      };

  static UnitStatus fromString(String raw) => UnitStatus.values.firstWhere(
        (s) => s.name == raw.toLowerCase(),
        orElse: () => UnitStatus.pending,
      );
}
