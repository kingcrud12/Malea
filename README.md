# Malea

Écosystème Malea : découvrir les commerces, restaurants et freelances autour de soi.

Ce dépôt est un monorepo qui regroupe l'application grand public, l'API et l'espace
professionnel.

## Composants

| Dossier | Stack | Rôle | État |
| --- | --- | --- | --- |
| [`malea_app/`](malea_app/) | Flutter 3.11 / Dart, Firebase | Application mobile grand public (iOS, Android) | En production — version 1.0.0+6 |
| [`malea_api/`](malea_api/) | Go 1.27 | API backend | Squelette initialisé, pas encore implémenté |
| [`malea_pro/`](malea_pro/) | — | Espace professionnel (commerçants, freelances) | Non démarré |

Chaque composant a son propre README avec le détail de ses fonctionnalités, de son
architecture et de sa configuration. Commencez par
[`malea_app/README.md`](malea_app/README.md), qui est le plus complet.

## Démarrage rapide

### Application mobile

```bash
cd malea_app
flutter pub get
cd ios && pod install && cd ..   # iOS uniquement
flutter run
```

L'app ne démarre pas sans ses fichiers de configuration locaux (clés API, Firebase) :
voir la section *Configuration et Sécurité* du README de `malea_app`.

### API

```bash
docker compose up --build -d
```

C'est tout : l'API répond sur <http://localhost:8081>.

```bash
curl http://localhost:8081
# {"message":"server is up"}
```

Le port d'écoute est fourni par [`docker-compose.yml`](docker-compose.yml) (`PORT=8082`
dans le conteneur, publié sur `127.0.0.1:8081`). **Utilisez 8081 depuis la machine** :
8082 n'existe qu'à l'intérieur du conteneur.

| Commande | Effet |
| --- | --- |
| `docker compose up --build -d` | Construit l'image et démarre en arrière-plan |
| `docker compose logs -f` | Suit les logs |
| `docker compose down` | Arrête et supprime le conteneur |

#### Sans Docker

Le code lit `os.Getenv("PORT")` et n'a aucune dépendance à Docker ni à Vault :

```bash
cd malea_api
PORT=8082 go run ./cmd
```

Sans `PORT`, Gin écoute sur un port aléatoire au lieu d'échouer — pensez à la définir.
Pour servir cette valeur depuis un Vault local, voir [Vault en local](#vault-en-local-api).

## Secrets

Aucune clé n'est versionnée.

Côté **API**, aucune valeur sensible n'est requise pour démarrer : le port vient de
[`docker-compose.yml`](docker-compose.yml). Pour les secrets à venir (URI MongoDB, clé
JWT), un Vault local sert les valeurs sans qu'elles touchent le disque :
voir [Vault en local](#vault-en-local-api).

Côté **application mobile**, les fichiers suivants sont ignorés par git et doivent être
créés localement :

- `malea_app/lib/config/secrets.dart` — clés Google Places et Firebase, clé de
  chiffrement du chat
- `malea_app/lib/firebase_options.dart` — généré par `flutterfire configure`
- `malea_app/android/local.properties` — `MAPS_API_KEY`
- `malea_app/ios/Flutter/Keys.xcconfig` — `MAPS_API_KEY`
- `malea_app/android/app/google-services.json` et
  `malea_app/ios/Runner/GoogleService-Info.plist`
- `malea_app/android/key.properties` et le keystore de signature

Demandez-les à un mainteneur plutôt que de les régénérer : les clés Firebase sont liées
au projet existant.

## Vault en local (API)

L'API ne lit aucun fichier de configuration : elle attend ses valeurs dans
l'environnement. En local, celles-ci proviennent d'un serveur
[HashiCorp Vault](https://developer.hashicorp.com/vault) lancé en conteneur.

Prérequis : Docker, et la CLI Vault (`brew install hashicorp/tap/vault`).

### 1. Lancer le serveur

```bash
docker run --rm -d --name vault-dev \
  -p 8200:8200 \
  -e VAULT_DEV_ROOT_TOKEN_ID=dev-root-token \
  --cap-add=IPC_LOCK \
  hashicorp/vault:2.2.3
```

Le mode `-dev` s'initialise et se descelle seul, et monte un moteur KV v2 sur
`secret/`. Choisissez la valeur de `VAULT_DEV_ROOT_TOKEN_ID` librement : c'est le
jeton d'accès de ce serveur éphémère.

> ⚠️ Mode développement : stockage **en mémoire**, HTTP sans TLS, jeton root fixe.
> Réservé à la machine locale, jamais exposé ni déployé. Les secrets sont perdus
> à chaque `docker stop` — l'étape 3 est à rejouer après chaque redémarrage.

### 2. Pointer la CLI vers le serveur

```bash
export VAULT_ADDR=http://127.0.0.1:8200
export VAULT_TOKEN=dev-root-token   # la valeur choisie à l'étape 1
vault status                        # attendu : Sealed  false
```

`VAULT_ADDR` est indispensable : la CLI utilise `https://` par défaut et échouerait
sur `server gave HTTP response to HTTPS client`. N'utilisez pas le
`http://0.0.0.0:8200` suggéré par les logs du conteneur — `0.0.0.0` est une adresse
d'écoute, pas de destination.

Ces `export` ne valent que dans le terminal courant.

### 3. Écrire le secret

```bash
vault kv put secret/malea PORT=8082
vault kv get secret/malea            # vérification
```

`vault kv put` **remplace** l'intégralité du secret. Pour ajouter une clé sans
effacer les autres, utilisez `vault kv patch secret/malea MONGO_URI=...`.

### 4. Lancer l'API

```bash
cd malea_api
export PORT=$(vault kv get -field=PORT secret/malea)
go run ./cmd
```

L'API écoute alors sur `http://localhost:8082`.

Le `export` est ce qui rend la variable héritable par le processus Go : sans lui,
elle resterait interne au shell et `os.Getenv("PORT")` renverrait une chaîne vide.
L'application elle-même ignore l'existence de Vault — elle lit son environnement,
ce qui permet d'alimenter la production par tout autre moyen.

### Dépannage

| Symptôme | Cause | Correctif |
| --- | --- | --- |
| `zsh: command not found: vault` | CLI absente, ou cache de chemins de zsh | `brew install hashicorp/tap/vault` puis `hash -r` |
| `server gave HTTP response to HTTPS client` | `VAULT_ADDR` non défini | Refaire l'export de l'étape 2 |
| `permission denied` | `VAULT_TOKEN` non défini ou erroné | Vérifier qu'il correspond à l'étape 1 |
| `connection refused` | Conteneur arrêté | `docker ps --filter name=vault-dev`, relancer l'étape 1 |
| `No value found at secret/malea` | Secrets perdus au redémarrage | Rejouer l'étape 3 |

Fiche détaillée, champ par champ : [`docs/vault-dev.md`](docs/vault-dev.md).

## Web et conformité

L'app est accompagnée de pages publiques servies depuis `malea_app/` :
[`index.html`](malea_app/index.html) (landing), [`cgu.html`](malea_app/cgu.html) et
[`privacy_policy.html`](malea_app/privacy_policy.html) (RGPD, exigences Apple et Google).

---

© 2026 Malea
