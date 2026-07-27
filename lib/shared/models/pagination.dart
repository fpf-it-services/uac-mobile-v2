class PaginatedResponse<T> {
  const PaginatedResponse({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  final int count;
  final List<T> results;
  final String? next;
  final String? previous;

  bool get hasMore => next != null;

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final raw = json['results'];
    final results = raw is List
        ? raw.map((e) => fromJson(e as Map<String, dynamic>)).toList()
        : <T>[];
    return PaginatedResponse(
      count: json['count'] as int? ?? 0,
      results: results,
      next: json['next']?.toString(),
      previous: json['previous']?.toString(),
    );
  }
}
