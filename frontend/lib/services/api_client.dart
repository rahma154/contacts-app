import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'api_exception.dart';
import 'auth_service.dart';

/// Client HTTP commun : ajoute le jeton JWT à chaque requête et traduit les erreurs.
class ApiClient {
  /// Appelée quand le serveur répond 401 (définie dans main.dart : retour à l'écran de connexion).
  static void Function()? onSessionExpired;

  /// En-têtes communs : JSON + jeton "Authorization: Bearer ...".
  static Future<Map<String, String>> _headers() async => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await AuthService.token()}',
      };

  /// GET : lecture. [path] ex. '/api/contacts?q=sami'.
  static Future<dynamic> get(String path) =>
      _send(() async => http.get(Uri.parse('${Config.baseUrl}$path'), headers: await _headers()));

  /// POST : création.
  static Future<dynamic> post(String path, Map<String, dynamic> body) => _send(() async =>
      http.post(Uri.parse('${Config.baseUrl}$path'),
          headers: await _headers(), body: jsonEncode(body)));

  /// PUT : modification.
  static Future<dynamic> put(String path, Map<String, dynamic> body) => _send(() async =>
      http.put(Uri.parse('${Config.baseUrl}$path'),
          headers: await _headers(), body: jsonEncode(body)));

  /// DELETE : suppression.
  static Future<dynamic> delete(String path) => _send(
      () async => http.delete(Uri.parse('${Config.baseUrl}$path'), headers: await _headers()));

  /// Exécute la requête puis gère de façon centralisée :
  ///  - réseau coupé / serveur éteint -> ApiException
  ///  - 401 -> déconnexion + SessionExpiree
  ///  - 4xx/5xx -> ApiException avec le "message" JSON du serveur
  ///  - succès -> JSON décodé (ou null si 204 sans contenu)
  static Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response r;
    try {
      r = await request().timeout(const Duration(seconds: 10));
    } catch (_) {
      throw ApiException('Impossible de joindre le serveur. Est-il démarré ?');
    }

    if (r.statusCode == 401) {
      await AuthService.logout();
      onSessionExpired?.call();
      throw SessionExpiree();
    }

    final text = utf8.decode(r.bodyBytes);
    final data = text.isEmpty ? null : jsonDecode(text);

    if (r.statusCode >= 200 && r.statusCode < 300) return data;

    final message = (data is Map && data['message'] != null)
        ? data['message'] as String
        : 'Erreur ${r.statusCode}';
    throw ApiException(message);
  }
}
