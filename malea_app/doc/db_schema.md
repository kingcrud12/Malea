# Schéma de Base de Données : Maléa (Firestore)

Ce document détaille la structure NoSQL de l'application. Chaque collection est optimisée pour la performance mobile et la sécurité.

---

## 📂 Collections Principales

### 1. `users` (Profils Utilisateurs)
Stocke les informations d’identité de chaque utilisateur.
| Champ | Type | Description |
| :--- | :--- | :--- |
| `uid` | String | ID unique (issu de Firebase Auth) |
| `email` | String | Adresse email |
| `firstname` | String | Prénom |
| `lastname` | String | Nom |
| `pseudo` | String? | Identifiant unique choisi par l'utilisateur |
| `photoUrl` | String? | Lien vers l'image de profil (Storage) |
| `phoneNumber`| String? | Numéro de téléphone |
| `age` | Int? | Âge de l'utilisateur |
| `gender` | String? | Genre (M/F/O) |

### 2. `friends` (Relations Amicales)
Gère les liens entre deux utilisateurs.
| Champ | Type | Description |
| :--- | :--- | :--- |
| `uids` | List<String> | Contient les 2 UIDs des amis |
| `createdAt` | Timestamp | Date de début d'amitié |

### 3. `discover_posts` (Fil d'Actualité)
Publications partagées par la communauté.
| Champ | Type | Description |
| :--- | :--- | :--- |
| `userId` | String | UID de l'auteur |
| `userName` | String | Nom affiché (dénormalisé pour lecture rapide) |
| `userAvatar` | String? | Image de l'auteur (dénormalisé) |
| `spotName` | String | Nom du lieu partagé |
| `review` | String | Avis textuel |
| `rating` | Double | Note de 1 à 5 |
| `imageUrls` | List<String> | Liste des photos de la publication |
| `timestamp` | Timestamp | Date de création |

---

## 📂 Collections de Communication

### 4. `chat_rooms` (Salons de Chat)
| Champ | Type | Description |
| :--- | :--- | :--- |
| `userUids` | List<String> | Les 2 participants |
| `lastMessage` | String | Aperçu du dernier message (chiffré AES) |
| `lastMessageTime`| Timestamp | Utilisé pour le tri de la liste |
| `isBlocked` | Boolean | État de sécurité du salon |

### 5. `notifications` (Centre d'alertes)
| Champ | Type | Description |
| :--- | :--- | :--- |
| `toUid` | String | Destinataire |
| `fromUid` | String? | Expéditeur (si applicable) |
| `fromName` | String? | Nom de l'expéditeur (dénormalisé) |
| `message` | String | Texte affiché |
| `type` | String | `friend_request`, `chat_message`, `post_approved`... |
| `read` | Boolean | État de lecture |
| `createdAt` | Timestamp | Date d'envoi |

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
