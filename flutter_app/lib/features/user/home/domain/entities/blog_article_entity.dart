import 'package:equatable/equatable.dart';

class BlogArticleEntity extends Equatable {
  final String id;
  final String title;
  final String category;
  final String dateLabel;
  final String? url;

  const BlogArticleEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.dateLabel,
    this.url,
  });

  @override
  List<Object?> get props => [id, title, category, dateLabel, url];
}
