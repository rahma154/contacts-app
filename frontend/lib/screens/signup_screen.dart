import 'package:flutter/material.dart';

import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../utils/validators.dart';

/// Écran de création de compte : nom, email, mot de passe + confirmation.
/// Les règles du mot de passe sont celles de votre code React (8 car., majuscule, chiffre, spécial).
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidePassword = true;
  bool _loading = false;
  String? _serverError;

  @override
  void dispose() {
    _nom.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Valide, crée le compte côté serveur, puis ouvre directement la liste des contacts
  /// (le serveur renvoie un jeton dès l'inscription).
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _serverError = null;
    });
    try {
      await AuthService.register(_nom.text, _email.text, _password.text);
      if (!mounted) return;
      // vide la pile (login + signup) et ouvre les contacts
      Navigator.pushNamedAndRemoveUntil(context, '/contacts', (route) => false);
    } on ApiException catch (e) {
      setState(() => _serverError = e.message); // ex. « Cet email est déjà utilisé »
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un compte')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nom,
                    decoration: const InputDecoration(labelText: 'Nom', prefixIcon: Icon(Icons.person)),
                    validator: (v) => Validators.required(v, 'Veuillez introduire votre nom'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email)),
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: _hidePassword,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _hidePassword = !_hidePassword),
                      ),
                    ),
                    validator: Validators.password,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirm,
                    obscureText: _hidePassword,
                    decoration: const InputDecoration(
                        labelText: 'Confirmer le mot de passe', prefixIcon: Icon(Icons.lock_outline)),
                    // compare avec le champ précédent
                    validator: (v) => Validators.confirm(v, _password.text),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  if (_serverError != null) ...[
                    const SizedBox(height: 12),
                    Text(_serverError!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Créer mon compte'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context), // retour au login
                    child: const Text('J\'ai déjà un compte'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
