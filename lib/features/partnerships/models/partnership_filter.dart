class PFilterCountry {
  const PFilterCountry({required this.id, required this.code, required this.name});
  final int id;
  final String code;
  final String name;

  factory PFilterCountry.fromJson(Map<String, dynamic> json) => PFilterCountry(
        id: json['id'] as int,
        code: json['code'] as String? ?? '',
        name: json['name'] as String? ?? '',
      );
}

class PFilterDomain {
  const PFilterDomain({this.id, required this.name});
  final int? id;
  final String name;

  factory PFilterDomain.fromJson(Map<String, dynamic> json) => PFilterDomain(
        id: json['id'] as int?,
        name: json['name'] as String? ?? '',
      );
}

class PFilterType {
  const PFilterType({required this.id, required this.name});
  final int id;
  final String name;

  factory PFilterType.fromJson(Map<String, dynamic> json) => PFilterType(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
      );
}

class PFilterObject {
  const PFilterObject({required this.id, required this.name});
  final int id;
  final String name;

  factory PFilterObject.fromJson(Map<String, dynamic> json) => PFilterObject(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
      );
}

class PFilterPartner {
  const PFilterPartner({required this.id, required this.name, this.countryName, this.isNational = false});
  final int id;
  final String name;
  final String? countryName;
  final bool isNational;

  factory PFilterPartner.fromJson(Map<String, dynamic> json) => PFilterPartner(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        countryName: json['country_name'] as String?,
        isNational: json['is_national'] as bool? ?? false,
      );
}

class PFilterParentPartnership {
  const PFilterParentPartnership({required this.id, required this.title});
  final int id;
  final String title;

  factory PFilterParentPartnership.fromJson(Map<String, dynamic> json) =>
      PFilterParentPartnership(
        id: json['id'] as int,
        title: (json['title'] ?? json['name'] ?? '') as String,
      );
}

class PartnershipFilterData {
  const PartnershipFilterData({
    required this.countries,
    required this.domains,
    required this.types,
    required this.objects,
    required this.partners,
    required this.partnerships,
  });

  final List<PFilterCountry> countries;
  final List<PFilterDomain> domains;
  final List<PFilterType> types;
  final List<PFilterObject> objects;
  final List<PFilterPartner> partners;
  final List<PFilterParentPartnership> partnerships;

  factory PartnershipFilterData.fromJson(Map<String, dynamic> json) =>
      PartnershipFilterData(
        countries: _list(json['countries'], PFilterCountry.fromJson),
        domains: _list(json['domains'], PFilterDomain.fromJson),
        types: _list(json['types'], PFilterType.fromJson),
        objects: _list(json['objects'], PFilterObject.fromJson),
        partners: _list(json['partners'], PFilterPartner.fromJson),
        partnerships: _list(json['partnerships'], PFilterParentPartnership.fromJson),
      );

  static List<T> _list<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) fromJson,
  ) =>
      (raw as List<dynamic>? ?? [])
          .map((e) => fromJson(e as Map<String, dynamic>))
          .toList();
}
