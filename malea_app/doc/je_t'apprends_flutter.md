# 📘 Maléa : Le Guide Pratique du Développeur Flutter & Firebase

Ce guide est la référence absolue pour comprendre comment l'application Maléa est construite. Il couvre tout, du schéma de données à l'interface utilisateur, en passant par l'architecture MVVM.

---

## 🏗️ Étape 1 : La Donnée (Le Cœur)
Avant d'écrire du code, on définit notre schéma de données dans **Cloud Firestore**.

### Pourquoi c'est crucial ?
- **Représentation** : Tout ce qui apparaît à l'écran n'est qu'un reflet de ta base de données.
- **Dénormalisation** : Pour la vitesse et le coût, on duplique certaines données. 
  - *Exemple* : On stocke le `pseudo` et la `photoUrl` de l'auteur directement dans le document d'un "Post". Cela évite une deuxième lecture et rend l'affichage instantané.

---

## 🏗️ Étape 2 : L'Architecture MVVM
Pour éviter le "code spaghetti", Maléa utilise l'architecture **MVVM** (Model-View-ViewModel).

### Les 4 Couches du Système
1.  **Model** (`lib/data/model/`) : Les traducteurs. Ils définissent la structure des objets.
2.  **Service** (`lib/data/service/`) : Les ouvriers. Eux seuls ont le droit de parler à **Firebase**.
3.  **ViewModel / Provider** (`lib/providers/`) : Le cerveau. Il prépare les données pour l'interface et gère la logique métier.
4.  **View** (`lib/ui/`) : La peau. Elle affiche les données et envoie les ordres au Provider.

> [!IMPORTANT]
> **Règle d'Or de l'Anonymat** : La View ne sait pas que Firebase existe. Elle ne connaît que son Provider.

---

## 📦 Étape 3 : Les Modèles (Translation)
Le modèle est le pont entre Firebase (qui parle en `Map`) et Flutter (qui parle en `Objets`).

### Anatomie d'un Modèle Parfait
Chaque modèle doit contenir :
- **Types stricts** : Pour éviter les erreurs de programmation.
- **`toMap()`** : Pour transformer l'objet Dart en dictionnaire pour Firebase.
- **`factory fromMap()`** : Pour reconstruire l'objet Dart depuis Firebase.

---

## ⚡ Étape 4 : La Navigation & Le Cycle de Vie
Comprendre comment l'utilisateur voyage entre les écrans.

### 1. La Pile d'écrans (Stack)
Flutter gère les pages comme une pile d'assiettes :
- **`Navigator.push`** : On pose un nouvel écran par-dessus l'autre.
- **`Navigator.pop`** : On enlève l'écran du dessus. L'utilisateur se retrouve sur l'écran qui était juste en dessous (le "Retour à l'envoyeur").

### 2. Le Rebuild Automatique
C'est le "secret" de Maléa : Lorsqu'on ferme un écran d'authentification (`pop`), l'écran qui était dessous se redessine automatiquement. S'il voit que l'utilisateur est maintenant connecté via le Provider, il met à jour son interface instantanément.

---

## 🎨 Étape 5 : Interface Utilisateur (Le Context)
Le **`context`** est la carte d'identité d'un élément. Il permet de :
1.  **Naviguer** : `Navigator.pop(context)`.
2.  **Chercher des infos** : `Provider.of<AuthProvider>(context)`.
3.  **Vérifier la validité** : `if (context.mounted)`. Toujours vérifier `mounted` avant de faire une action après un `await` Firebase pour éviter les crashs.

---

## 🗺️ Visualisation des Relations (ERD)

Voici comment tes collections Firestore sont liées entre elles :

```mermaid
erDiagram
    USERS ||--o{ DISCOVER_POSTS : "publie"
    USERS ||--o{ NOTIFICATIONS : "reçoit"
    USERS ||--o{ CHAT_ROOMS : "participe"
    DISCOVER_POSTS ||--o{ COMMENTS : "possède"
    CHAT_ROOMS ||--o{ MESSAGES : "contient"
    USERS }|--|{ FRIENDS : "sont liés"
```

---

## 📚 Glossaire du Développeur Maléa

| Terme | Définition technique | Image mentale |
| :--- | :--- | :--- |
| **Map** | `Map<String, dynamic>` | Un dictionnaire (Clé / Valeur). |
| **Factory** | `Model.fromMap()` | L'usine de fabrication d'objets Dart. |
| **Notify** | `notifyListeners()` | Le haut-parleur qui réveille l'interface. |
| **Provider** | Gestion d'état | Le chef d'orchestre de tes données. |
| **JSON** | Format de donnée | Le langage universel de la donnée sur le web. |

---
