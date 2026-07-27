class Partnership {
  const Partnership({
    required this.id,
    required this.title,
    required this.status,
    required this.cooperationScope,
    required this.startDate,
    this.endDate,
    this.signatureDate,
    this.description,
    this.partnerName,
    this.entityName,
    this.typeName,
    this.countryName,
    this.partnerNames = const [],
    this.documents = const [],
    this.slug,
    this.projectCount = 0,
    this.createdAt,
    // Form / detail fields
    this.countryId,
    this.domainIds = const [],
    this.typeId,
    this.objectIds = const [],
    this.partnerIds = const [],
    this.parentPartnershipId,
    this.autoRenewal = false,
    this.contactEmail,
    this.website,
  });

  final int id;
  final String title;
  final String status;
  final String cooperationScope;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime? signatureDate;
  final String? description;
  final String? partnerName;
  final String? entityName;
  final String? typeName;
  final String? countryName;
  final List<String> partnerNames;
  final List<Map<String, String>> documents;
  final String? slug;
  final int projectCount;
  final DateTime? createdAt;

  // Form / detail fields (populated from detail endpoint)
  final int? countryId;
  final List<int> domainIds;
  final int? typeId;
  final List<int> objectIds;
  final List<int> partnerIds;
  final int? parentPartnershipId;
  final bool autoRenewal;
  final String? contactEmail;
  final String? website;

  bool get isActive => status == 'actif' || status == 'active';
  bool get isNational => cooperationScope == 'national';

  factory Partnership.fromJson(Map<String, dynamic> json) => Partnership(
        id: json['id'] as int,
        title: json['name'] as String? ?? json['title'] as String? ?? '',
        status: json['status'] as String? ?? '',
        cooperationScope:
            json['cooperation_type'] as String? ?? json['cooperation_scope'] as String? ?? 'national',
        startDate: DateTime.tryParse(json['start_date'] as String? ?? '') ??
            DateTime.now(),
        endDate: json['end_date'] != null
            ? DateTime.tryParse(json['end_date'] as String)
            : null,
        signatureDate: json['signature_date'] != null
            ? DateTime.tryParse(json['signature_date'] as String)
            : null,
        description: json['description'] as String?,
        partnerName: json['partner_name'] as String?,
        entityName: json['entity_name'] as String?,
        typeName: (json['type_detail'] as Map<String, dynamic>?)?['name'] as String?,
        countryName: (json['country_detail'] as Map<String, dynamic>?)?['name'] as String?,
        partnerNames: (json['partners_detail'] as List<dynamic>? ?? [])
            .map((p) => (p as Map<String, dynamic>)['name'] as String? ?? '')
            .where((n) => n.isNotEmpty)
            .toList(),
        documents: (json['documents'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map((d) => {
                  'name': d['name'] as String? ?? '',
                  'url': d['url'] as String? ?? '',
                })
            .where((d) => d['url']!.isNotEmpty)
            .toList(),
        slug: json['slug'] as String?,
        projectCount: json['partner_count'] as int? ?? json['project_count'] as int? ?? 0,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)
            : null,
        // Detail/form fields
        countryId: _intId(json['country']),
        domainIds: _intList(json['domains']),
        typeId: _intId(json['type']),
        objectIds: _intList(json['partnership_objects'] ?? json['objects']),
        partnerIds: _intList(json['partners']),
        parentPartnershipId: json['parent_partnership'] as int?,
        autoRenewal: json['auto_renewal'] as bool? ?? false,
        contactEmail: json['contact_email'] as String?,
        website: json['website'] as String?,
      );

  static int? _intId(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is Map) return v['id'] as int?;
    return null;
  }

  static List<int> _intList(dynamic v) {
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'status': status,
        'cooperation_scope': cooperationScope,
        'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate!.toIso8601String(),
        if (description != null) 'description': description,
      };
}

class PartnershipStats {
  const PartnershipStats({
    required this.total,
    required this.active,
    required this.inactive,
    required this.national,
    required this.international,
  });

  final int total;
  final int active;
  final int inactive;
  final int national;
  final int international;

  factory PartnershipStats.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    return PartnershipStats(
      total: data['total'] as int? ?? 0,
      active: data['active'] as int? ?? 0,
      inactive: data['inactive'] as int? ?? 0,
      national: data['national'] as int? ?? 0,
      international: data['international'] as int? ?? 0,
    );
  }
}
