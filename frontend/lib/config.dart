import 'package:flutter/foundation.dart';

/// Configuration réseau de l'application.
class Config {
  /// Adresse du serveur FastAPI selon la plateforme.
  ///  - Émulateur Android : 10.0.2.2 est l'alias du PC (localhost désigne l'émulateur lui-même).
  ///  - Web / Windows / iOS simulateur : localhost.
  ///  - Vrai téléphone : remplacer par l'IP du PC, ex. http://192.168.1.20:8000
  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }
}
