import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import 'api_exception.dart';

/// Gère l'authentification : inscription, connexion, déconnexion, stockage du jeton JWT.
class AuthService {
  /// Stockage chiffré (Keystore Android / Keychain iOS). shared_preferences n'est PAS chiffré.
  static const _storage = FlutterSecureStorage();

  /// Crée un compte puis enregistre le jeton reçu (connexion automatique).
  /// Lève une [ApiException] avec le message du serveur en cas d'erreur (ex. email déjà utilisé).
  static Future<void> register(String nom, String email, String password) async {
    await _authenticate('/api/auth/register',
        {'nom': nom.trim(), 'email': email.trim(), 'password': password});
  }

  /// Connecte l'utilisateur : envoie email + mot de passe, stocke le jeton.
  static Future<void> login(String email, String password) async {
    await _authenticate('/api/auth/login', {'email': email.trim(), 'password': password});
  }

  /// Envoi commun à register et login : POST JSON puis lecture de la réponse.
  static Future<void> _authenticate(String path, Map<String, String> body) async {
    final http.Response r;
    try {
      r = await http
          .post(
            Uri.parse('${Config.baseUrl}$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // serveur éteint, mauvaise adresse, pas de réseau...
      throw ApiException('Impossible de joindre le serveur. Est-il démarré ?');
    }

    // utf8.decode(bodyBytes) conserve correctement les accents
    final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    if (r.statusCode >= 200 && r.statusCode < 300) {
      await _storage.write(key: 'jwt', value: data['token'] as String);
      await _storage.write(key: 'nom', value: data['nom'] as String);
    } else {
      throw ApiException(data['message'] as String? ?? 'Erreur ${r.statusCode}');
    }
  }

  /// Renvoie le jeton enregistré, ou null si personne n'est connecté.
  static Future<String?> token() => _storage.read(key: 'jwt');

  /// Nom de l'utilisateur connecté (affiché dans la barre du haut).
  static Future<String?> nom() => _storage.read(key: 'nom');

  /// Déconnexion : supprime le jeton et le nom stockés.
  static Future<void> logout() async {
    await _storage.delete(key: 'jwt');
    await _storage.delete(key: 'nom');
  }
}
