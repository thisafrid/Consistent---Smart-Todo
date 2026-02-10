import 'package:equatable/equatable.dart';

import 'task_filter.dart';

/// Represents a search query with text and optional filters
class SearchQuery extends Equatable {
  final String query;
  final TaskFilter? filter;

  const SearchQuery({
    this.query = '',
    this.filter,
  });

  bool get isEmpty => query.isEmpty && (filter == null || !filter!.hasFilters);
  bool get isNotEmpty => !isEmpty;

  SearchQuery copyWith({
    String? query,
    TaskFilter? filter,
  }) {
    return SearchQuery(
      query: query ?? this.query,
      filter: filter ?? this.filter,
    );
  }

  @override
  List<Object?> get props => [query, filter];
}
