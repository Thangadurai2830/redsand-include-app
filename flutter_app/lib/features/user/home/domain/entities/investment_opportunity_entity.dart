import 'package:equatable/equatable.dart';

class InvestmentOpportunityEntity extends Equatable {
  final String id;
  final String name;
  final String location;
  final String growthLabel;
  final String tag;

  const InvestmentOpportunityEntity({
    required this.id,
    required this.name,
    required this.location,
    required this.growthLabel,
    required this.tag,
  });

  @override
  List<Object?> get props => [id, name, location, growthLabel, tag];
}
