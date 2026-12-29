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
cd malea_api
go run ./cmd
```

## Secrets

Aucune clé n'est versionnée. Les fichiers suivants sont ignorés par git et doivent être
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

## Web et conformité

L'app est accompagnée de pages publiques servies depuis `malea_app/` :
[`index.html`](malea_app/index.html) (landing), [`cgu.html`](malea_app/cgu.html) et
[`privacy_policy.html`](malea_app/privacy_policy.html) (RGPD, exigences Apple et Google).

---

© 2026 Malea
