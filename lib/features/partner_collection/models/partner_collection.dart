class PartnerCollectionRefData {
  const PartnerCollectionRefData({
    this.partnerId,
    this.partnerName,
    this.partnershipObjects = const [],
    this.structures = const [],
  });

  final int? partnerId;
  final String? partnerName;
  final List<PartnerObject> partnershipObjects;
  final List<PartnerStructure> structures;

  factory PartnerCollectionRefData.fromJson(Map<String, dynamic> json) {
    final partner = json['partner'] as Map<String, dynamic>?;
    return PartnerCollectionRefData(
      partnerId: partner?['id'] as int?,
      partnerName: partner?['name'] as String?,
      partnershipObjects: (json['partnership_objects'] as List<dynamic>? ?? [])
          .map((e) => PartnerObject.fromJson(e as Map<String, dynamic>))
          .toList(),
      structures: (json['structures'] as List<dynamic>? ?? [])
          .map((e) => PartnerStructure.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PartnerObject {
  const PartnerObject({required this.id, required this.name});
  final int id;
  final String name;
  factory PartnerObject.fromJson(Map<String, dynamic> json) =>
      PartnerObject(id: json['id'] as int, name: json['name'] as String? ?? '');
}

class PartnerStructure {
  const PartnerStructure({required this.id, required this.name});
  final int id;
  final String name;
  factory PartnerStructure.fromJson(Map<String, dynamic> json) =>
      PartnerStructure(id: json['id'] as int, name: json['name'] as String? ?? '');
}

class PartnerCollectionActivity {
  PartnerCollectionActivity({
    required this.title,
    this.description = '',
    this.structureId,
    this.startDate,
    this.endDate,
  });

  String title;
  String description;
  int? structureId;
  DateTime? startDate;
  DateTime? endDate;

  Map<String, dynamic> toJson() {
    final body = <String, dynamic>{'title': title};
    if (description.isNotEmpty) body['description'] = description;
    if (structureId != null) body['structure'] = structureId;
    if (startDate != null) body['start_date'] = startDate!.toIso8601String().substring(0, 10);
    if (endDate != null) body['end_date'] = endDate!.toIso8601String().substring(0, 10);
    return body;
  }
}

class PartnerCollectionForm {
  const PartnerCollectionForm({
    required this.id,
    required this.status,
    required this.period,
    required this.createdAt,
    this.partnerName,
    this.activitiesCount = 0,
  });

  final int id;
  final String status;
  final String period;
  final DateTime createdAt;
  final String? partnerName;
  final int activitiesCount;

  String get statusLabel => switch (status) {
        'draft' => 'Brouillon',
        'submitted' => 'Soumis',
        'approved' => 'Approuvé',
        _ => status,
      };

  factory PartnerCollectionForm.fromJson(Map<String, dynamic> json) =>
      PartnerCollectionForm(
        id: json['id'] as int,
        status: json['status'] as String? ?? 'draft',
        period: json['period'] as String? ?? '',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
        partnerName: json['partner_name'] as String?,
        activitiesCount: json['activities_count'] as int? ?? 0,
      );
}
