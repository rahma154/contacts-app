import '../models/contact.dart';
import 'api_client.dart';

/// Dépôt (repository) des contacts : traduit les actions CRUD en appels REST.
/// Le reste de l'application ignore tout du réseau et du JSON.
class ContactService {
  /// READ : récupère les contacts (filtrés par [q] si renseigné).
  static Future<List<Contact>> lister({String q = ''}) async {
    final data = await ApiClient.get('/api/contacts?q=${Uri.encodeQueryComponent(q)}');
    return (data as List).map((e) => Contact.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// CREATE : ajoute un contact et renvoie celui créé (avec son id).
  static Future<Contact> ajouter(Contact c) async {
    final data = await ApiClient.post('/api/contacts', c.toJson());
    return Contact.fromJson(data as Map<String, dynamic>);
  }

  /// UPDATE : modifie le contact [id].
  static Future<Contact> modifier(int id, Contact c) async {
    final data = await ApiClient.put('/api/contacts/$id', c.toJson());
    return Contact.fromJson(data as Map<String, dynamic>);
  }

  /// DELETE : supprime le contact [id].
  static Future<void> supprimer(int id) async {
    await ApiClient.delete('/api/contacts/$id');
  }
}
