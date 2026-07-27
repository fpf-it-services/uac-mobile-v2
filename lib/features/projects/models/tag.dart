class Tag {
  const Tag({
    required this.id,
    required this.name,
    required this.color,
    this.isSystemTag = false,
    this.createdBy,
    this.createdAt,
  });

  final int id;
  final String name;
  final String color;
  final bool isSystemTag;
  final String? createdBy;
  final DateTime? createdAt;

  factory Tag.fromJson(Map<String, dynamic> json) => Tag(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        color: json['color'] as String? ?? '#007bff',
        isSystemTag: json['is_system_tag'] as bool? ?? false,
        createdBy: json['created_by'] as String?,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'color': color,
      };

  Tag copyWith({
    int? id,
    String? name,
    String? color,
    bool? isSystemTag,
    String? createdBy,
    DateTime? createdAt,
  }) =>
      Tag(
        id: id ?? this.id,
        name: name ?? this.name,
        color: color ?? this.color,
        isSystemTag: isSystemTag ?? this.isSystemTag,
        createdBy: createdBy ?? this.createdBy,
        createdAt: createdAt ?? this.createdAt,
      );
}
