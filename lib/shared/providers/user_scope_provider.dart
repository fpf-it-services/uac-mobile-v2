import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

/// Provider qui retourne le cooperation scope de l'utilisateur connecté
/// - 'national' pour charge_cooperation_national
/// - 'international' pour charge_cooperation_international
/// - null pour super_admin et admin (voient tout)
final userCooperationScopeProvider = Provider<String?>((ref) {
  final user = ref.watch(authProvider).valueOrNull?.user;
  if (user == null) return null;

  final role = user.role;

  // Super admin et admin voient tout
  if (role == 'super_admin' || role == 'admin') {
    return null;
  }

  // Admins et chargés nationaux
  if (role == 'admin_national' || role == 'charge_cooperation_national') {
    return 'national';
  }

  // Admins et chargés internationaux
  if (role == 'admin_international' ||
      role == 'charge_cooperation_international') {
    return 'international';
  }

  // ENTITE : scope both (national + international) → pas de restriction de scope
  if (role == 'charge_cooperation_entite') {
    return null;
  }

  // Autres rôles : retourner null par défaut
  return null;
});

/// Helper pour vérifier si l'utilisateur a un rôle admin-like
final isAdminLikeProvider = Provider<bool>((ref) {
  final user = ref.watch(authProvider).valueOrNull?.user;
  if (user == null) return false;

  final role = user.role;
  return role == 'super_admin' ||
      role == 'admin' ||
      role == 'charge_cooperation_national' ||
      role == 'charge_cooperation_international';
});

/// Helper pour vérifier si l'utilisateur peut voir les données d'un scope donné
bool canViewScope(String? userScope, String? dataScope) {
  // Super admin et admin (userScope == null) voient tout
  if (userScope == null) return true;

  // Si la donnée n'a pas de scope ou est "both", tout le monde la voit
  if (dataScope == null || dataScope.isEmpty) return true;

  // Si le scope de la donnée correspond au scope de l'utilisateur
  if (dataScope == userScope) return true;

  // Cas spécial: si la donnée est marquée "both", tout le monde la voit
  if (dataScope == 'both') return true;

  return false;
}
