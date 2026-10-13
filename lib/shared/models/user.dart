class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.username,
    required this.role,
    this.firstName,
    this.lastName,
    this.phoneNumber,
    this.profilePicture,
    this.bio,
    this.entityId,
    this.entityName,
    this.entitySlug,
    this.cooperationScope = '',
    this.emailOtpEnabled = false,
    this.isActive = true,
  });

  final int id;
  final String email;
  final String username;
  final String role;
  final String? firstName;
  final String? lastName;
  final String? phoneNumber;
  final String? profilePicture;
  final String? bio;
  final int? entityId;
  final String? entityName;
  final String? entitySlug;
  final String cooperationScope;
  final bool emailOtpEnabled;
  final bool isActive;

  // ─── Derived ────────────────────────────────────────────────────────────────

  String get fullName {
    final parts = [firstName, lastName].whereType<String>().join(' ').trim();
    return parts.isNotEmpty ? parts : username;
  }

  String get initials {
    if (firstName != null && firstName!.isNotEmpty) {
      final last = lastName?.isNotEmpty == true ? lastName![0] : '';
      return '${firstName![0]}$last'.toUpperCase();
    }
    return username.isNotEmpty ? username[0].toUpperCase() : 'U';
  }

  bool get isSuperAdmin => role == 'super_admin';
  bool get isAdminNational => role == 'admin_national';
  bool get isAdminInternational => role == 'admin_international';
  // Legacy — gardé pour rétrocompat
  bool get isAdmin => role == 'admin';
  bool get isAdminOrAbove => isSuperAdmin || isAdminNational || isAdminInternational || isAdmin;
  bool get hasNationalScope => isSuperAdmin || isAdminNational || isAdmin ||
      role == 'charge_cooperation_national';
  bool get hasInternationalScope => isSuperAdmin || isAdminInternational || isAdmin ||
      role == 'charge_cooperation_international' || role == 'charge_cooperation_entite';
  bool get isChargeCooperation => role == 'charge_cooperation_national' ||
      role == 'charge_cooperation_international' ||
      role == 'charge_cooperation_entite';
  bool get isPorteurProjets => role == 'porteur_projets';
  bool get isPartenaireNational => role == 'partenaire_national';
  bool get isNational => cooperationScope == 'national';
  bool get isInternational => cooperationScope == 'international';
  bool get isEntite => role == 'charge_cooperation_entite';

  // Visibilité des fonctionnalités par rôle
  // Projets : visibles pour tous sauf scope national et rôles sans gestion de projets
  bool get canSeeProjects =>
      isSuperAdmin ||
      isAdmin ||
      isAdminInternational ||
      role == 'charge_cooperation_international' ||
      role == 'charge_cooperation_entite' ||
      isPorteurProjets;
  // Collections : scope national uniquement (admin_nat + charge_coop_nat)
  bool get canSeeCollections =>
      isSuperAdmin || isAdminNational || isAdmin || role == 'charge_cooperation_national';
  // Rapports annuels : scope international uniquement
  bool get canSeeAnnualReports =>
      isSuperAdmin ||
      isAdminInternational ||
      isAdmin ||
      role == 'charge_cooperation_international' ||
      role == 'charge_cooperation_entite';
  bool get canSeeNationalPartners => isSuperAdmin || isAdminNational || isAdmin ||
      role == 'charge_cooperation_national' || role == 'charge_cooperation_entite';

  String get roleDisplay => switch (role) {
        'super_admin' => 'Super Administrateur',
        'admin_national' => 'Admin National',
        'admin_international' => 'Admin International',
        'admin' => 'Administrateur',
        'charge_cooperation_national' => 'Chargé Coopération Nationale',
        'charge_cooperation_international' => 'Chargé Coopération Internationale',
        'charge_cooperation_entite' => 'Chargé Coopération Entité',
        'porteur_projets' => 'Porteur de Projets',
        'partenaire_national' => 'Partenaire National',
        _ => role,
      };

  // ─── Serialization ──────────────────────────────────────────────────────────

  factory AppUser.fromJwt(Map<String, dynamic> payload) {
    int userId = 0;
    final rawId = payload['user_id'];
    if (rawId is int) {
      userId = rawId;
    } else if (rawId is String) {
      userId = int.tryParse(rawId) ?? 0;
    }
    return AppUser(
      id: userId,
      email: payload['email']?.toString() ?? '',
      username: payload['username']?.toString() ?? '',
      role: payload['role']?.toString() ?? 'porteur_projets',
      entityId: payload['entity_id'] as int?,
      cooperationScope: payload['cooperation_scope']?.toString() ?? '',
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int? ?? 0,
      email: json['email']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      role: json['role']?.toString() ?? 'porteur_projets',
      firstName: json['first_name']?.toString(),
      lastName: json['last_name']?.toString(),
      phoneNumber: json['phone_number']?.toString(),
      profilePicture: json['profile_picture']?.toString(),
      bio: json['bio']?.toString(),
      entityId: json['entity'] as int?,
      entityName: json['entity_name']?.toString(),
      entitySlug: json['entitySlug']?.toString() ?? json['entity_slug']?.toString(),
      cooperationScope: json['cooperation_scope']?.toString() ?? '',
      emailOtpEnabled: json['email_otp_enabled'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'username': username,
        'role': role,
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        if (phoneNumber != null) 'phone_number': phoneNumber,
        if (profilePicture != null) 'profile_picture': profilePicture,
        if (bio != null) 'bio': bio,
        if (entityId != null) 'entity': entityId,
        if (entityName != null) 'entity_name': entityName,
        'cooperation_scope': cooperationScope,
        'email_otp_enabled': emailOtpEnabled,
        'is_active': isActive,
      };

  AppUser copyWith({
    int? id,
    String? email,
    String? username,
    String? role,
    String? firstName,
    String? lastName,
    String? phoneNumber,
    String? profilePicture,
    String? bio,
    int? entityId,
    String? entityName,
    String? entitySlug,
    String? cooperationScope,
    bool? emailOtpEnabled,
    bool? isActive,
  }) =>
      AppUser(
        id: id ?? this.id,
        email: email ?? this.email,
        username: username ?? this.username,
        role: role ?? this.role,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        profilePicture: profilePicture ?? this.profilePicture,
        bio: bio ?? this.bio,
        entityId: entityId ?? this.entityId,
        entityName: entityName ?? this.entityName,
        entitySlug: entitySlug ?? this.entitySlug,
        cooperationScope: cooperationScope ?? this.cooperationScope,
        emailOtpEnabled: emailOtpEnabled ?? this.emailOtpEnabled,
        isActive: isActive ?? this.isActive,
      );
}
