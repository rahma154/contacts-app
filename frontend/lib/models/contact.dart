/// Modèle d'un contact (étape 1 du TP) : une ligne de la table contacts.
class Contact {
  final int? id; // null tant que le contact n'est pas enregistré côté serveur
  final String nom;
  final String prenom;
  final String telephone;
  final String? email;

  const Contact({
    this.id,
    required this.nom,
    required this.prenom,
    required this.telephone,
    this.email,
  });

  /// JSON reçu du serveur -> objet Dart.
  factory Contact.fromJson(Map<String, dynamic> json) => Contact(
        id: json['id'] as int?,
        nom: json['nom'] as String,
        prenom: json['prenom'] as String,
        telephone: json['telephone'] as String,
        email: json['email'] as String?,
      );

  /// Objet Dart -> JSON envoyé au serveur (l'id n'est pas envoyé : il est dans l'URL).
  Map<String, dynamic> toJson() => {
        'nom': nom,
        'prenom': prenom,
        'telephone': telephone,
        'email': email,
      };

  /// Nom complet affiché dans la liste.
  String get nomComplet => '$prenom $nom';

  /// Initiales pour l'avatar (ex. Sami Trabelsi -> ST).
  String get initiales {
    final p = prenom.isNotEmpty ? prenom[0] : '';
    final n = nom.isNotEmpty ? nom[0] : '';
    return (p + n).toUpperCase();
  }
}
