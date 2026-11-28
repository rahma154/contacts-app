import 'package:flutter/foundation.dart';

import '../models/contact.dart';
import '../services/api_exception.dart';
import '../services/contact_service.dart';

/// État partagé de l'écran des contacts (Provider + ChangeNotifier, étape 14 du TP).
/// Les écrans écoutent ce modèle et se reconstruisent à chaque notifyListeners().
class ContactsModel extends ChangeNotifier {
  List<Contact> _contacts = [];
  bool _loading = false;
  String? _error;
  String _query = '';

  List<Contact> get contacts => _contacts;
  bool get loading => _loading;
  String? get error => _error;

  /// Charge la liste depuis le serveur et gère les 3 états : chargement, erreur, données.
  Future<void> charger() async {
    _loading = true;
    _error = null;
    notifyListeners(); // affiche le spinner
    try {
      _contacts = await ContactService.lister(q: _query);
    } on ApiException catch (e) {
      _error = e.message;
    }
    _loading = false;
    notifyListeners(); // affiche la liste ou l'erreur
  }

  /// Recherche : mémorise le texte puis recharge depuis le serveur.
  Future<void> rechercher(String q) {
    _query = q;
    return charger();
  }

  /// Ajoute un contact. Relance l'exception pour que le formulaire affiche le message
  /// (ex. « Ce numéro existe déjà »).
  Future<void> ajouter(Contact c) async {
    await ContactService.ajouter(c);
    await charger();
  }

  /// Modifie un contact existant puis rafraîchit la liste.
  Future<void> modifier(int id, Contact c) async {
    await ContactService.modifier(id, c);
    await charger();
  }

  /// Supprime un contact : retiré tout de suite de l'écran (réponse rapide),
  /// puis le serveur est appelé ; en cas d'échec on recharge la vraie liste.
  Future<void> supprimer(Contact c) async {
    _contacts = _contacts.where((x) => x.id != c.id).toList();
    notifyListeners();
    try {
      await ContactService.supprimer(c.id!);
    } on ApiException {
      await charger();
      rethrow;
    }
  }
}
