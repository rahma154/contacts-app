import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/contacts_model.dart';
import 'screens/contacts_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';

/// Clé globale du Navigator : permet de naviguer depuis du code sans BuildContext
/// (utile quand le serveur répond 401 depuis ApiClient).
final navigatorKey = GlobalKey<NavigatorState>();

/// Point d'entrée Flutter : lance l'application.
void main() {
  // Si la session expire : on vide la pile d'écrans et on retourne sur /login
  ApiClient.onSessionExpired = () {
    navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
  };
  runApp(const ContactsApp());
}

/// Widget racine : thème, routes nommées et écran de démarrage.
class ContactsApp extends StatelessWidget {
  const ContactsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Contacts',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const AuthGate(), // décide entre connexion et liste
      routes: {
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        // Le ContactsModel est créé ICI, à chaque ouverture de /contacts :
        // un nouvel utilisateur ne voit donc jamais les données du précédent.
        '/contacts': (_) => ChangeNotifierProvider(
              create: (_) => ContactsModel()..charger(),
              child: const ContactsScreen(),
            ),
      },
    );
  }
}

/// Écran de démarrage : si un jeton est déjà stocké, on va directement aux contacts
/// (l'utilisateur reste connecté après fermeture de l'application).
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: AuthService.token(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.data == null) return const LoginScreen();
        return ChangeNotifierProvider(
          create: (_) => ContactsModel()..charger(),
          child: const ContactsScreen(),
        );
      },
    );
  }
}
