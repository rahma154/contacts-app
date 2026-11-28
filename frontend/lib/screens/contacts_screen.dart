import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/contact.dart';
import '../providers/contacts_model.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import 'contact_form_screen.dart';

/// Page principale : liste, recherche, ajout, modification et suppression des contacts.
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  Timer? _debounce; // évite d'appeler le serveur à chaque lettre tapée
  String _nom = '';

  /// Récupère le nom de l'utilisateur pour la barre du haut.
  @override
  void initState() {
    super.initState();
    AuthService.nom().then((n) {
      if (mounted) setState(() => _nom = n ?? '');
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// Recherche : attend 400 ms après la dernière frappe avant d'interroger le serveur.
  void _onSearchChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<ContactsModel>().rechercher(q);
    });
  }

  /// Affiche un message temporaire en bas de l'écran.
  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// CREATE : ouvre le formulaire vide ; si l'utilisateur valide, le contact est enregistré.
  Future<void> _ajouter() async {
    final model = context.read<ContactsModel>();
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ContactFormScreen(onSave: model.ajouter)),
    );
    if (ok == true) _snack('Contact ajouté');
  }

  /// UPDATE : ouvre le formulaire pré-rempli avec le contact choisi.
  Future<void> _modifier(Contact c) async {
    final model = context.read<ContactsModel>();
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ContactFormScreen(
          contact: c,
          onSave: (updated) => model.modifier(c.id!, updated),
        ),
      ),
    );
    if (ok == true) _snack('Contact modifié');
  }

  /// Boîte de dialogue de confirmation avant suppression.
  /// Renvoie true si l'utilisateur confirme (showDialog renvoie un Future<bool?>).
  Future<bool> _confirmer(Contact c) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce contact ?'),
        content: Text('${c.nomComplet} sera supprimé définitivement.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer')),
        ],
      ),
    );
    return res ?? false; // fermeture hors boîte = annulation
  }

  /// DELETE : supprime le contact côté modèle (donc côté serveur) et affiche le résultat.
  Future<void> _supprimer(Contact c) async {
    try {
      await context.read<ContactsModel>().supprimer(c);
      _snack('Contact supprimé');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  /// Déconnexion : efface le jeton puis retourne à l'écran de connexion (pile vidée).
  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    // watch : cet écran se reconstruit à chaque notifyListeners() du modèle
    final model = context.watch<ContactsModel>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_nom.isEmpty ? 'Mes contacts' : 'Contacts de $_nom'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), tooltip: 'Déconnexion', onPressed: _logout),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SearchBar(
              hintText: 'Rechercher (nom, prénom, téléphone)',
              leading: const Icon(Icons.search),
              onChanged: _onSearchChanged,
              elevation: const WidgetStatePropertyAll(0),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ajouter,
        icon: const Icon(Icons.person_add),
        label: const Text('Ajouter'),
      ),
      body: _buildBody(model),
    );
  }

  /// Choisit quoi afficher selon l'état : chargement, erreur, liste vide ou données.
  Widget _buildBody(ContactsModel model) {
    if (model.loading && model.contacts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (model.error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(model.error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: model.charger, child: const Text('Réessayer')),
        ]),
      );
    }
    if (model.contacts.isEmpty) {
      return const Center(child: Text('Aucun contact. Appuyez sur « Ajouter ».'));
    }

    // RefreshIndicator : tirer vers le bas recharge depuis le serveur
    return RefreshIndicator(
      onRefresh: model.charger,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 88), // laisse la place au bouton Ajouter
        itemCount: model.contacts.length,
        itemBuilder: (context, i) {
          final c = model.contacts[i];
          // Dismissible : glisser vers la gauche pour supprimer (avec confirmation)
          return Dismissible(
            key: ValueKey(c.id),
            direction: DismissDirection.endToStart,
            background: Container(
              color: Colors.red,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            confirmDismiss: (_) => _confirmer(c),
            onDismissed: (_) => _supprimer(c),
            child: ListTile(
              leading: CircleAvatar(child: Text(c.initiales)),
              title: Text(c.nomComplet),
              subtitle: Text(c.email == null ? c.telephone : '${c.telephone} · ${c.email}'),
              onTap: () => _modifier(c), // toucher = modifier
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Supprimer',
                onPressed: () async {
                  if (await _confirmer(c)) _supprimer(c);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
