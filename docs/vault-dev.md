# Vault en local (dev) — fiche récapitulative

Testé le 2026-12-29 avec Vault **2.2.3** (image `hashicorp/vault:2.2.3`).

> ⚠️ Le mode `-dev` est réservé à la machine locale : stockage en mémoire,
> HTTP sans TLS, token root fixe. Il ne doit jamais être exposé ni déployé.

---

## Étape 1 — Lancer le conteneur

```bash
docker run --rm -d --name vault-dev \
  -p 8200:8200 \
  -e VAULT_DEV_ROOT_TOKEN_ID=dev-root-token \
  --cap-add=IPC_LOCK \
  hashicorp/vault:2.2.3
```

**Intérêt :** fournir un serveur Vault joignable sans aucune configuration.
L'image détecte une variable `VAULT_DEV_*` et lance `vault server -dev`, ce qui
active d'un coup : stockage en mémoire, initialisation et descellement
automatiques, et le montage d'un moteur KV v2 sur `secret/`.

| Champ | Rôle | Si on l'omet |
|---|---|---|
| `--rm` | Supprime le conteneur à l'arrêt | Coquille vide qui s'accumule (le stockage est en mémoire de toute façon) |
| `-d` | Détaché, rend la main au terminal | Les logs occupent le terminal (utile au 1er lancement) |
| `--name vault-dev` | Nom stable | Nom aléatoire : plus de `docker exec`/`stop` par nom |
| `-p 8200:8200` | Publie le port API sur la machine hôte | Le conteneur tourne mais reste injoignable |
| `VAULT_DEV_ROOT_TOKEN_ID` | Fixe le token root | Token aléatoire, à relire dans les logs à chaque démarrage |
| `--cap-add=IPC_LOCK` | Autorise `mlock` (clés hors du swap) | Démarre quand même, avec un avertissement |
| `:2.2.3` | Épingle la version | `latest` peut changer de version majeure sans prévenir |

**Vérification :**
```bash
docker ps --filter name=vault-dev
docker logs vault-dev | grep -E "unsealed|Root Token"
```
Attendu : `core: vault is unsealed`.

---

## Étape 2 — Installer la CLI

```bash
brew install hashicorp/tap/vault
hash -r   # vide le cache de chemins de zsh si "command not found" persiste
```

**Intérêt :** la CLI est *dans* le conteneur, pas sur la machine hôte. L'installer
localement évite de préfixer chaque commande par `docker exec`, et c'est la même
commande qu'en production.

**Alternative sans installation :**
```bash
docker exec -e VAULT_TOKEN=dev-root-token vault-dev vault status
```

---

## Étape 3 — Pointer la CLI vers le serveur

```bash
export VAULT_ADDR=http://127.0.0.1:8200
export VAULT_TOKEN=dev-root-token
```

**Intérêt :** la CLI n'est qu'un client HTTP. Elle lit ces deux variables dans son
propre environnement pour savoir **où** aller et **avec quelle identité**.

- `VAULT_ADDR` → l'URL de base. Son défaut est `https://` : sans cette ligne on
  obtient `server gave HTTP response to HTTPS client`, car le serveur dev est en HTTP clair.
- `VAULT_TOKEN` → envoyé comme en-tête `X-Vault-Token`. Sans lui, les lectures
  répondent `permission denied`.

⚠️ Ne pas utiliser le `http://0.0.0.0:8200` suggéré par les logs : `0.0.0.0` est une
adresse d'**écoute**, pas de **destination**. Depuis l'hôte, c'est `127.0.0.1`.

⚠️ Ces `export` ne valent que dans le terminal courant.

**Vérification :**
```bash
vault status   # attendu : Sealed=false, Storage Type=inmem
```

| Champ de `vault status` | Lecture |
|---|---|
| `Sealed false` | Descellé, Vault peut déchiffrer ses données |
| `Storage Type inmem` | En mémoire : tout disparaît au `docker stop` |
| `Total Shares 1` / `Threshold 1` | Une seule clé de descellement (prod : 5 dont 3 requises) |

---

## Étape 4 — Écrire le secret

```bash
vault kv put secret/malea PORT=8082
```

**Intérêt :** stocker la valeur chiffrée au repos, hors du dépôt Git.

Décomposition du chemin :
- `secret/` → le moteur KV v2 monté par le mode dev
- `malea` → le chemin libre que tu choisis (ex. `secret/malea/dev` pour séparer les environnements)
- `secret/data/malea` affiché en retour → le `data/` est l'enveloppe interne de KV v2.
  Jamais écrit avec `vault kv`, mais nécessaire via l'API HTTP ou le SDK Go.

⚠️ **`put` remplace tout le secret.** Ajouter un champ plus tard sans rappeler les
autres les efface. Pour ajouter sans écraser :
```bash
vault kv patch secret/malea MONGO_URI="mongodb://..."
```

---

## Étape 5 — Relire le secret

```bash
vault kv get secret/malea              # tableau complet + métadonnées
vault kv get -field=PORT secret/malea  # la valeur brute : 8082
```

**Intérêt :** `-field` est la forme exploitable en script — pas d'habillage,
juste la valeur sur la sortie standard.

KV v2 versionne : chaque `put` incrémente `version`. Relire une version passée :
```bash
vault kv get -version=1 secret/malea
```

**Équivalent HTTP brut** (montre que la CLI n'est qu'une façade) :
```bash
curl -s -H "X-Vault-Token: dev-root-token" \
  http://127.0.0.1:8200/v1/secret/data/malea | python3 -m json.tool
```

---

## Étape 6 — Injecter dans l'application Go

```bash
export PORT=$(vault kv get -field=PORT secret/malea)
go run ./cmd
```

**Intérêt :** l'application ne dépend pas de Vault. Elle lit `os.Getenv("PORT")`
comme toujours ; Vault reste un détail d'infrastructure, remplaçable.

Ce que fait la ligne, dans l'ordre :
1. `vault kv get -field=PORT` écrit `8082` sur stdout
2. `$(...)` capture cette sortie → la ligne devient `export PORT=8082`
3. `export` marque la variable comme héritable par les processus enfants
4. `go run` démarre : l'OS **copie** l'environnement dans le nouveau processus
5. `os.Getenv("PORT")` y fait une recherche par clé

Sans `export`, la variable reste interne au shell et Go lit `""`.

Deux conséquences :
- **Les valeurs sont des chaînes.** Vault stocke `"8082"`, d'où `":" + port` en Go.
- **L'héritage est figé au démarrage.** Modifier le secret ensuite n'affecte pas
  le processus en cours : il faut le relancer. Les secrets dynamiques exigent le SDK Go.

Code correspondant :
```go
port := os.Getenv("PORT")
if port == "" {
    port = "8082" // repli : sinon Run(":") écoute sur un port aléatoire
}
if err := router.Run(":" + port); err != nil {
    log.Fatalf("server failed to start: %v", err)
}
```

---

## Remonter après un `docker stop`

Le stockage étant en mémoire, **les secrets sont perdus**. Il faut rejouer
étape 1, puis 3, puis 4 — d'où l'intérêt d'un script d'amorçage.

---

## Deux réserves honnêtes

1. **`PORT` n'est pas un secret.** Rien de grave s'il fuite : c'est de la
   configuration. Très bien pour apprendre, mais en pratique on garde ce type de
   valeur dans les variables d'environnement du conteneur et on réserve Vault aux
   URI de base, clés JWT et jetons d'API. Sinon on rend le démarrage de
   l'application dépendant de Vault pour une valeur publique.

2. **Le mode dev ne prépare pas à la production.** Il restera à traiter : stockage
   persistant (Raft), gestion du descellement, politiques dédiées au lieu du token
   root, méthode d'authentification (AppRole pour la CI, JWT pour GitHub Actions)
   et sauvegardes. C'est là que se trouve le vrai travail.
