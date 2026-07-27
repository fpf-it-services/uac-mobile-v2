abstract final class Validators {
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'L\'email est requis.';
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!regex.hasMatch(value.trim())) return 'Email invalide.';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Le mot de passe est requis.';
    if (value.length < 6) return 'Au moins 6 caractères.';
    if (!RegExp(r'[A-Z]').hasMatch(value)) return 'Au moins une majuscule.';
    if (!RegExp(r'[a-z]').hasMatch(value)) return 'Au moins une minuscule.';
    if (!RegExp(r'[0-9]').hasMatch(value)) return 'Au moins un chiffre.';
    return null;
  }

  /// Validation permissive pour le champ mot de passe sur l'écran de connexion.
  /// Ne valide que la présence du champ (la rigueur est gérée côté serveur).
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Le mot de passe est requis.';
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Confirmez le mot de passe.';
    if (value != password) return 'Les mots de passe ne correspondent pas.';
    return null;
  }

  static String? otp(String? value) {
    if (value == null || value.trim().isEmpty) return 'Le code OTP est requis.';
    if (value.trim().length != 6 || !RegExp(r'^\d{6}$').hasMatch(value.trim())) {
      return 'Le code OTP doit contenir 6 chiffres.';
    }
    return null;
  }

  static String? required(String? value, {String field = 'Ce champ'}) {
    if (value == null || value.trim().isEmpty) return '$field est requis.';
    return null;
  }
}
