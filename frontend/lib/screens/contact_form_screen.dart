import 'package:flutter/material.dart';

import '../models/contact.dart';
import '../services/api_exception.dart';
import '../utils/validators.dart';

/// Formulaire unique pour AJOUTER (contact == null) et MODIFIER (contact fourni).
/// [onSave] est une fonction fournie par l'écran liste : elle appelle le serveur.
/// Le formulaire affiche lui-même l'erreur du serveur (ex. numéro en double).
class ContactFormScreen extends StatefulWidget {
  final Contact? contact;
  final Future<void> Function(Contact) onSave;

  const ContactFormScreen({super.key, this.contact, required this.onSave});

  @override
  State<ContactFormScreen> createState() => _ContactFormScreenState();
}

class _ContactFormScreenState extends State<ContactFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nom;
  late final TextEditingController _prenom;
  late final TextEditingController _tel;
  late final TextEditingController _email;
  bool _saving = false;
  String? _serverError;

  bool get _isEdit => widget.contact != null;

  /// Pré-remplit les champs en mode modification.
  @override
  void initState() {
    super.initState();
    final c = widget.contact;
    _nom = TextEditingController(text: c?.nom ?? '');
    _prenom = TextEditingController(text: c?.prenom ?? '');
    _tel = TextEditingController(text: c?.telephone ?? '');
    _email = TextEditingController(text: c?.email ?? '');
  }

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    _tel.dispose();
    _email.dispose();
    super.dispose();
  }

  /// Valide, construit le Contact, l'envoie via onSave, puis ferme l'écran.
  /// Navigator.pop(context, true) renvoie « succès » à l'écran liste (étape 9 du TP).
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _serverError = null;
    });
    try {
      await widget.onSave(Contact(
        nom: _nom.text.trim(),
        prenom: _prenom.text.trim(),
        telephone: _tel.text.trim(),
        email: _email.text.trim().isEmpty ? null : _email.text.trim(),
      ));
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _serverError = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Modifier le contact' : 'Nouveau contact')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _prenom,
                    decoration: const InputDecoration(labelText: 'Prénom', prefixIcon: Icon(Icons.person)),
                    validator: (v) => Validators.required(v, 'Le prénom est obligatoire'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nom,
                    decoration:
                        const InputDecoration(labelText: 'Nom', prefixIcon: Icon(Icons.person_outline)),
                    validator: (v) => Validators.required(v, 'Le nom est obligatoire'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _tel,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Téléphone', prefixIcon: Icon(Icons.phone)),
                    validator: Validators.phone,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        const InputDecoration(labelText: 'Email (facultatif)', prefixIcon: Icon(Icons.email)),
                    validator: Validators.optionalEmail,
                  ),
                  if (_serverError != null) ...[
                    const SizedBox(height: 12),
                    Text(_serverError!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_isEdit ? 'Enregistrer les modifications' : 'Ajouter'),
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
