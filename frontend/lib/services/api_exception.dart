/// Erreur renvoyée par l'API (ou réseau) avec un message prêt à afficher.
class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

/// Levée quand le serveur répond 401 : jeton absent, expiré ou falsifié.
class SessionExpiree extends ApiException {
  SessionExpiree() : super('Session expirée, veuillez vous reconnecter');
}
