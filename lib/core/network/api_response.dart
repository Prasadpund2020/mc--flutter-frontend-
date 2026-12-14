/// Standardized backend envelope `{ success: true, data: T, meta?: ... }`.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.data,
    this.meta,
  });

  final bool success;
  final T data;
  final PaginationMeta? meta;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? rawData) parser,
  ) {
    final rawMeta = json['meta'];
    return ApiResponse<T>(
      success: json['success'] == true,
      data: parser(json['data']),
      meta: rawMeta is Map<String, dynamic>
          ? PaginationMeta.fromJson(rawMeta)
          : null,
    );
  }
}

/// Optional pagination metadata returned by list endpoints.
class PaginationMeta {
  const PaginationMeta({
    this.total = 0,
    this.page = 1,
    this.limit = 20,
    this.totalPages = 1,
  });

  final int total;
  final int page;
  final int limit;
  final int totalPages;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit:
          (json['limit'] as num?)?.toInt() ??
          (json['perPage'] as num?)?.toInt() ??
          20,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}
