// ─── Agreement category (hierarchical) ───────────────────────────────────────

class AgreementCategory {
  const AgreementCategory({
    required this.id,
    required this.name,
    this.subcategories = const [],
  });

  final int id;
  final String name;
  final List<AgreementCategory> subcategories;

  bool get hasSubcategories => subcategories.isNotEmpty;

  factory AgreementCategory.fromJson(Map<String, dynamic> json) =>
      AgreementCategory(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        subcategories: (json['subcategories'] as List<dynamic>? ?? [])
            .map((c) => AgreementCategory.fromJson(c as Map<String, dynamic>))
            .toList(),
      );

  List<AgreementCategory> flatten() {
    return [this, ...subcategories.expand((c) => c.flatten())];
  }
}

// ─── Agreement model (template) ───────────────────────────────────────────────

class AgreementModel {
  const AgreementModel({
    required this.id,
    required this.title,
    required this.category,
    this.description,
    this.fileUrl,
    this.cooperationScope,
    this.createdAt,
  });

  final int id;
  final String title;
  final String category;
  final String? description;
  final String? fileUrl;
  final String? cooperationScope;
  final DateTime? createdAt;

  factory AgreementModel.fromJson(Map<String, dynamic> json) => AgreementModel(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        category: json['category'] as String? ?? '',
        description: json['description'] as String?,
        fileUrl: json['file_url'] as String?,
        cooperationScope: json['cooperation_scope'] as String?,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)
            : null,
      );
}

class Agreement {
  const Agreement({
    required this.id,
    required this.title,
    required this.status,
    this.partnershipTitle,
    this.modelTitle,
    this.categoryName,
    this.signedDate,
    this.expiryDate,
    this.fileUrl,
    this.createdAt,
    // Detail / edit fields
    this.categoryId,
    this.cooperationType,
    this.agreementTypeId,
    this.keywords,
    this.partners,
    this.fileName,
    this.fileSize,
    this.objectIds = const [],
    this.domainIds = const [],
    this.description,
  });

  final int id;
  final String title;
  final String status;
  final String? partnershipTitle;
  final String? modelTitle;
  final String? categoryName;
  final DateTime? signedDate;
  final DateTime? expiryDate;
  final String? fileUrl;
  final DateTime? createdAt;

  // Detail / edit fields
  final int? categoryId;
  final String? cooperationType;
  final int? agreementTypeId;
  final String? keywords;
  final String? partners;
  final String? fileName;
  final int? fileSize;
  final List<int> objectIds;
  final List<int> domainIds;
  final String? description;

  bool get isPending => status == 'pending';
  bool get isSigned => status == 'signed';

  String get fileSizeFormatted {
    if (fileSize == null) return '';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) {
      return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  factory Agreement.fromJson(Map<String, dynamic> json) {
    List<int> parseIds(dynamic v) {
      if (v == null) return const [];
      if (v is List) {
        return v.map((e) {
          if (e is int) return e;
          if (e is Map) return e['id'] as int? ?? 0;
          return 0;
        }).where((id) => id != 0).toList();
      }
      return const [];
    }

    return Agreement(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      partnershipTitle: json['partnership_title'] as String?,
      modelTitle: json['model_title'] as String?,
      categoryName: json['category_name'] as String?,
      signedDate: json['signature_date'] != null
          ? DateTime.tryParse(json['signature_date'] as String)
          : json['signed_date'] != null
              ? DateTime.tryParse(json['signed_date'] as String)
              : null,
      expiryDate: json['expiry_date'] != null
          ? DateTime.tryParse(json['expiry_date'] as String)
          : null,
      fileUrl: json['file'] as String? ?? json['file_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      // Detail / edit fields
      categoryId: json['category'] is int
          ? json['category'] as int
          : (json['category'] is Map
              ? (json['category'] as Map)['id'] as int?
              : null),
      cooperationType: json['cooperation_type'] as String?,
      agreementTypeId: json['agreement_type'] is int
          ? json['agreement_type'] as int
          : (json['agreement_type'] is Map
              ? (json['agreement_type'] as Map)['id'] as int?
              : null),
      keywords: json['keywords'] as String?,
      partners: json['partners'] as String?,
      fileName: json['file_name'] as String?,
      fileSize: json['file_size'] as int?,
      objectIds: parseIds(json['agreement_objects']),
      domainIds: parseIds(json['domains']),
      description: json['description'] as String?,
    );
  }
}
