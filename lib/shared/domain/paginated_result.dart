import 'package:equatable/equatable.dart';

/// Shared pagination model reusable across feature domains.
final class PaginatedResult<T> extends Equatable {
  const PaginatedResult({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalItems,
  });

  final List<T> items;
  final int page;
  final int pageSize;
  final int totalItems;

  bool get hasNextPage => page * pageSize < totalItems;

  @override
  List<Object?> get props => [items, page, pageSize, totalItems];
}
