/// Standard API response wrapper.
class CommonResponseModel<T> {
  final bool success;
  final String message;
  final T? data;
  final int? statusCode;
  final Map<String, dynamic>? meta;

  const CommonResponseModel({
    required this.success,
    required this.message,
    this.data,
    this.statusCode,
    this.meta,
  });

  factory CommonResponseModel.fromJson(
    Map<String, dynamic> json,
    T? Function(dynamic)? fromJsonT,
  ) {
    final rawSuccess = json['success'];
    final success = rawSuccess is bool
        ? rawSuccess
        : rawSuccess is num
            ? rawSuccess != 0
            : rawSuccess?.toString().toLowerCase() == 'true';
    return CommonResponseModel(
      success: success,
      message: json['message']?.toString() ?? '',
      data: fromJsonT != null ? fromJsonT(json['data']) : json['data'] as T?,
      statusCode: json['status_code'] as int?,
      meta: json['meta'] as Map<String, dynamic>?,
    );
  }

  bool get hasData => data != null;

  /// Pagination helpers
  int get currentPage => meta?['current_page'] as int? ?? 1;
  int get totalPages => meta?['total_pages'] as int? ?? 1;
  int get totalCount => meta?['total_count'] as int? ?? 0;
  bool get hasNextPage => currentPage < totalPages;
}

/// List-based response
class PaginatedResponseModel<T> {
  final bool success;
  final String message;
  final List<T> data;
  final int currentPage;
  final int totalPages;
  final int totalCount;
  final Map<String, dynamic>? extra;

  const PaginatedResponseModel({
    required this.success,
    required this.message,
    required this.data,
    required this.currentPage,
    required this.totalPages,
    required this.totalCount,
    this.extra,
  });

  bool get hasNextPage => currentPage < totalPages;

  factory PaginatedResponseModel.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    final rawList = json['data'] as List<dynamic>? ?? [];
    final meta = json['meta'] as Map<String, dynamic>? ?? {};
    return PaginatedResponseModel(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      data: rawList
          .map((e) => fromJsonT(e as Map<String, dynamic>))
          .toList(),
      currentPage: meta['current_page'] as int? ?? 1,
      totalPages: meta['total_pages'] as int? ?? 1,
      totalCount: meta['total_count'] as int? ?? 0,
    );
  }
}
