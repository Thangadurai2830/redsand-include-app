enum ProjectStatus {
  upcoming,
  ongoing,
  completed;

  String get label => switch (this) {
        ProjectStatus.upcoming => 'Upcoming',
        ProjectStatus.ongoing => 'Ongoing',
        ProjectStatus.completed => 'Completed',
      };

  static ProjectStatus fromString(String raw) => ProjectStatus.values.firstWhere(
        (s) => s.name == raw.toLowerCase(),
        orElse: () => ProjectStatus.upcoming,
      );
}
