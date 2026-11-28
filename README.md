# Application de gestion de contacts — Flutter + FastAPI + SQLite

Projet complet : **connexion, création de compte, liste de contacts (ajouter / modifier / supprimer / rechercher)**,
relié à un backend **FastAPI** et à une base **SQLite**, exactement comme dans le cours.

```
contacts-app/
├── backend/                  FastAPI (Python) + SQLAlchemy + SQLite + JWT  -> http://localhost:8000
├── frontend/                 Flutter (Dart) : lib/ + pubspec.yaml
└── alternative-springboot/   même backend écrit en Spring Boot (facultatif, non utilisé par le cours)
```

---

## 1. Les choix techniques et leurs raisons

### Pourquoi Flutter (et pas votre code React) ?
Le cours que vous m'avez envoyé est un cours **Flutter** (18 étapes de TP, projet « Contacts »). Votre composant
React ne peut pas être réutilisé tel quel dans Flutter. J'ai donc **gardé votre logique** (mêmes règles : email au bon
format, mot de passe de 8 caractères minimum avec majuscule, chiffre et caractère spécial, mêmes messages d'erreur)
et je l'ai traduite en Dart dans `lib/utils/validators.dart`.

| Votre code React | Équivalent Flutter |
|---|---|
| `useState("")` | `TextEditingController` |
| `newErreur` / `erreur` | `validator:` de `TextFormField` |
| `handleSubmit(e)` | `_submit()` |
| `<form>`, `<input>` | `Form`, `TextFormField` |

### Pourquoi un backend ?
Une application mobile ne doit **jamais** parler directement à une base de données :
1. **Sécurité** : l'identifiant et le mot de passe de la base seraient dans l'application, que n'importe qui peut décompiler.
2. **Règles métier au même endroit** : vérifier le doublon de numéro, hacher les mots de passe, contrôler qui a le droit de voir quoi.
3. **Plusieurs clients** : le même backend peut servir Flutter, un site web, etc., et les données restent centralisées
   (le même compte retrouve ses contacts sur tous ses appareils).

C'est l'architecture client-serveur du cours (chapitre « API REST ») :

```
Flutter (écrans, Provider)  --HTTP + JSON + JWT-->  FastAPI (routes)  --SQLAlchemy-->  SQLite
```

### Pourquoi FastAPI ?
C'est le framework imposé par le cours (chapitre « API REST »). Il est adapté à ce projet car :
- **Peu de code** : une route = une fonction Python avec un décorateur (`@app.get`, `@app.post`...).
- **Validation automatique** avec Pydantic : un téléphone ou un email invalide est refusé avant même d'atteindre votre code.
- **Documentation et test intégrés** : la page `/docs` (Swagger) permet d'essayer chaque route dans le navigateur, sans écrire de client.
- Python est simple à lire et à exécuter (`uvicorn`), sans compilation.

Rôle de chaque fichier du backend :

| Fichier | Rôle | Équivalent du cours |
|---|---|---|
| `main.py` | Les routes (`/api/auth/*`, `/api/contacts`), CORS, gestion des erreurs | `main.py` |
| `schemas.py` | Validation des données reçues/envoyées | Pydantic `PersonCreate`, `PersonResponse` |
| `models.py` | Les tables `users` et `contacts` | SQLAlchemy `Person` |
| `database.py` | Connexion SQLite, session par requête | `database.py` |
| `auth.py` | Hash bcrypt, création/lecture du JWT, protection des routes | `creer_jeton`, `HTTPBearer` |

### Pourquoi la base de données SQLite ?
- C'est la base du cours (étapes 12 et 13), et une base **SQL** convient bien : un compte a plusieurs contacts, reliés par une clé étrangère `owner_id`, avec une contrainte d'unicité (même numéro interdit deux fois chez la même personne).
- **Zéro installation** : toute la base est un seul fichier, `contacts.db`, créé automatiquement. Les données survivent au redémarrage.
- Grâce à SQLAlchemy, passer à MySQL ou PostgreSQL pour une vraie production ne change qu'une ligne (§6).

### Pourquoi JWT ?
Le serveur est « sans session » : à la connexion il renvoie un **jeton signé** (identité + expiration). Flutter le range dans un
stockage chiffré (`flutter_secure_storage`) et l'envoie dans l'en-tête `Authorization: Bearer ...` à chaque requête.
Le serveur vérifie la signature et sait qui appelle, sans stocker de session. C'est l'étape 17 du cours.

### Pourquoi `Provider` ?
Le cours (étape 14) l'utilise pour séparer l'état (liste, chargement, erreur) de l'affichage. Les écrans se reconstruisent
tout seuls dès que `ContactsModel` appelle `notifyListeners()`.

---

## 2. Étapes à suivre (alignées sur les 18 étapes du TP du cours)

| Étape du cours | Où dans le projet |
|---|---|
| 1 Modéliser un contact | `frontend/lib/models/contact.dart` |
| 2 Créer le projet | §4 ci-dessous |
| 3–4 Thème, arborescence | `lib/main.dart`, dossiers `screens/ services/ providers/ models/ utils/` |
| 5–8 Carte contact, écran liste, formulaire validé | `contacts_screen.dart`, `contact_form_screen.dart`, `validators.dart` |
| 9 Relier liste / ajout / détail (`Navigator.pop(context, true)`) | `contacts_screen.dart` (`_ajouter`, `_modifier`) |
| 10–11 Dépôt en couches, liste interactive | `services/contact_service.dart`, `Dismissible` + confirmation |
| 12 Persistance | côté serveur (SQLite) : `backend/models.py`, `backend/database.py` |
| 13 Brancher sur l'API | `services/api_client.dart`, `contact_service.dart` |
| 14 Provider | `providers/contacts_model.dart` |
| 17 Connexion JWT, API protégée | backend `auth.py`, `main.py` ; frontend `auth_service.dart` |

Ordre de travail recommandé :
1. **Backend d'abord** : le lancer et le tester avec curl (§3) avant d'écrire une seule ligne de Flutter.
2. Créer le projet Flutter, copier `lib/` (§4).
3. Écrans de connexion / inscription → vérifier la création d'un compte.
4. Écran contacts : liste → ajout → modification → suppression.
5. Tester les erreurs : serveur éteint, numéro en double, jeton expiré.

---

## 3. Lancer le backend

Prérequis : **Python 3.10+**.

```bash
cd backend
python -m venv venv
source venv/bin/activate          # Windows : venv\Scripts\activate
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Le serveur démarre sur `http://localhost:8000`. Le fichier `contacts.db` est créé automatiquement.
**Ouvrez `http://localhost:8000/docs`** : vous pouvez y créer un compte, cliquer sur « Authorize » avec le jeton reçu, puis tester toutes les routes.
(Dans /docs, `--host 0.0.0.0` rend le serveur joignable depuis l'émulateur et le téléphone.)

### Routes de l'API

| Méthode | URL | Rôle | Jeton | Codes |
|---|---|---|---|---|
| POST | `/api/auth/register` | Créer un compte | non | 201, 400, 409 (email pris) |
| POST | `/api/auth/login` | Se connecter | non | 200, 401 |
| GET | `/api/contacts?q=` | Lister / rechercher | oui | 200, 401 |
| POST | `/api/contacts` | Ajouter | oui | 201, 400, 409 (numéro en double) |
| PUT | `/api/contacts/{id}` | Modifier | oui | 200, 404, 409 |
| DELETE | `/api/contacts/{id}` | Supprimer | oui | 204, 404 |

### Test rapide avec curl

```bash
# 1. Créer un compte (le mot de passe doit avoir 8 car., une majuscule, un chiffre, un caractère spécial)
curl -X POST localhost:8000/api/auth/register -H "Content-Type: application/json" \
  -d '{"nom":"Sami","email":"sami@mail.com","password":"Azerty123!"}'
# -> {"token":"eyJ...","nom":"Sami","email":"sami@mail.com"}

# 2. Utiliser le jeton reçu
TOKEN=eyJ...
curl -X POST localhost:8000/api/contacts -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"nom":"Trabelsi","prenom":"Sami","telephone":"98123456"}'
curl localhost:8000/api/contacts -H "Authorization: Bearer $TOKEN"
curl localhost:8000/api/contacts                       # sans jeton -> 401
```

Pour voir le contenu de la base : extension « SQLite Viewer » de VS Code, ou l'application gratuite *DB Browser for SQLite*, en ouvrant `backend/contacts.db`.

---

## 4. Créer et lancer l'application Flutter

Prérequis : Flutter SDK installé (`flutter doctor` sans erreur), voir chapitre 2 du cours.

```bash
# 1. Créer le projet (génère les dossiers android/ ios/ web/)
flutter create contacts_app
cd contacts_app

# 2. Ajouter les dépendances
flutter pub add http provider flutter_secure_storage

# 3. Remplacer le code
#    - supprimer le dossier lib/ et le fichier test/widget_test.dart générés
#    - copier le dossier frontend/lib/ de ce projet à la place
rm -rf lib test/widget_test.dart
cp -r /chemin/vers/contacts-app/frontend/lib ./lib

# 4. Lancer (backend déjà démarré)
flutter run                 # émulateur Android / appareil
flutter run -d chrome       # navigateur
```

### Réglages Android (obligatoires pour parler à un serveur en HTTP)

Dans `android/app/src/main/AndroidManifest.xml` :

```xml
<uses-permission android:name="android.permission.INTERNET"/>   <!-- avant <application> -->
<application
    android:usesCleartextTraffic="true"    <!-- autorise http:// pendant le développement -->
    ...>
```

Pour `flutter_secure_storage`, vérifier dans `android/app/build.gradle(.kts)` : `minSdk = 23` (ou plus).
En production, utiliser **HTTPS** et retirer `usesCleartextTraffic`.

### Quelle adresse pour le serveur ? (`lib/config.dart`)

| Où tourne l'app | Adresse utilisée |
|---|---|
| Émulateur Android | `http://10.0.2.2:8000` (alias du PC) |
| Chrome / Windows / simulateur iOS | `http://localhost:8000` |
| Vrai téléphone (même Wi-Fi) | `http://IP_DU_PC:8000` : modifier `Config.baseUrl` |

---

## 5. Comment ça fonctionne (parcours d'une action)

**Ajout d'un contact**
1. `ContactFormScreen` valide les champs (`validators.dart`) puis appelle `onSave`.
2. `ContactsModel.ajouter` → `ContactService.ajouter` → `ApiClient.post` (ajoute `Authorization: Bearer <jeton>`).
3. FastAPI : `get_current_user` (auth.py) lit le jeton → `create_contact` (main.py) vérifie le doublon → SQLAlchemy écrit dans SQLite.
4. Le serveur renvoie le contact créé ; le modèle recharge la liste et `notifyListeners()` met l'écran à jour.
5. En cas d'erreur (ex. 409), le message `{"message": "..."}` remonte jusqu'au formulaire.

**Sécurité intégrée**
- Mot de passe stocké en **hash BCrypt**, jamais en clair.
- Chaque requête de contact est filtrée par propriétaire : un utilisateur ne peut ni voir ni modifier les contacts d'un autre (il obtient un 404).
- Jeton expiré / falsifié → 401 → l'app supprime le jeton et revient à l'écran de connexion.
- Requêtes SQL paramétrées (pas d'injection SQL).

---

## 6. Passer à MySQL ou PostgreSQL (production)

1. `pip install pymysql` (ou `psycopg2-binary` pour PostgreSQL).
2. Dans `database.py`, changer l'URL et retirer `connect_args` :
```python
DATABASE_URL = "mysql+pymysql://root:MOT_DE_PASSE@localhost:3306/contacts_db"
engine = create_engine(DATABASE_URL)
```
3. Définir la variable d'environnement `JWT_SECRET` avec une longue valeur aléatoire. **Ne jamais la publier sur Git.**
   (Linux/macOS : `export JWT_SECRET=...` ; Windows : `set JWT_SECRET=...`)

---

## 7. Problèmes fréquents

| Symptôme | Cause / solution |
|---|---|
| « Impossible de joindre le serveur » | Backend non démarré (ou lancé sans `--host 0.0.0.0`), ou mauvaise adresse (`10.0.2.2` seulement sur émulateur Android) |
| Rien ne se passe sur Android en HTTP | `usesCleartextTraffic` et `INTERNET` manquants (§4) |
| Erreur CORS dans Chrome | Le backend doit tourner ; CORS est déjà configuré dans `main.py` |
| `address already in use` | Changer `--port` dans la commande uvicorn et `Config.baseUrl` dans `lib/config.dart` |
| `ModuleNotFoundError` | Environnement virtuel non activé, ou `pip install -r requirements.txt` oublié |
| 401 sur tous les appels | Jeton expiré (24 h) ou `JWT_SECRET` changé : se reconnecter |

## 8. Pistes d'amélioration (étapes 15, 16, 18 du cours)
Tests unitaires et de widgets, interface bilingue FR-AR (sens droite-gauche), signature et publication de l'application.

## 9. Version Spring Boot
Le dossier `alternative-springboot/` contient le même backend en Spring Boot (mêmes routes, même format JSON) : l'application Flutter fonctionne avec l'un ou l'autre (Spring Boot écoute sur le port 8080 : adapter `lib/config.dart`). Il n'est pas nécessaire pour suivre le cours.
