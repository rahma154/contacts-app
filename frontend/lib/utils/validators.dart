/// Fonctions de validation des formulaires.
/// Elles reprennent exactement les règles de votre composant React Login :
/// chacune renvoie un message d'erreur, ou null si la valeur est correcte
/// (c'est le contrat attendu par le validator d'un TextFormField).
class Validators {
  /// Champ obligatoire (nom, prénom...).
  static String? required(String? v, String message) {
    if (v == null || v.trim().isEmpty) return message;
    return null;
  }

  /// Email : non vide puis format x@y.z (même regex que le code React).
  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Veuillez introduire un email';
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim())) {
      return 'Veuillez introduire un email valide';
    }
    return null;
  }

  /// Mot de passe : 8 caractères min., une majuscule, un chiffre, un caractère spécial.
  /// Utilisé à la CRÉATION de compte.
  static String? password(String? v) {
    if (v == null || v.trim().isEmpty) return 'Veuillez introduire le mot de passe';
    if (v.length < 8) return 'Le mot de passe doit contenir au moins 8 caractères';
    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Il doit contenir au moins une lettre majuscule';
    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Il doit contenir au moins un chiffre';
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(v)) return 'Il doit contenir au moins un caractère spécial';
    return null;
  }

  /// Mot de passe à la CONNEXION : on vérifie seulement qu'il n'est pas vide,
  /// c'est le serveur qui compare avec le hash enregistré.
  static String? passwordLogin(String? v) {
    if (v == null || v.isEmpty) return 'Veuillez introduire le mot de passe';
    return null;
  }

  /// Confirmation du mot de passe : doit être identique au premier champ.
  static String? confirm(String? v, String original) {
    if (v == null || v.isEmpty) return 'Veuillez confirmer le mot de passe';
    if (v != original) return 'Les mots de passe ne correspondent pas';
    return null;
  }

  /// Téléphone : 8 à 15 caractères parmi chiffres, espaces et +.
  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Le téléphone est obligatoire';
    if (!RegExp(r'^[0-9 +]{8,15}$').hasMatch(v.trim())) return 'Numéro de téléphone invalide';
    return null;
  }

  /// Email facultatif : vide accepté, sinon doit être valide.
  static String? optionalEmail(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return email(v);
  }
}
