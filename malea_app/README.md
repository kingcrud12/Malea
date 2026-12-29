# MALEA - Recherche de Commerces et Freelances

Malea est une application mobile premium conçue pour permettre aux utilisateurs de découvrir des commerces, des restaurants et des freelances autour d'eux avec une expérience utilisateur fluide et sans friction. Le projet inclut également un écosystème web complet (Landing Page, CGU, Politique de Confidentialité).

## Fonctionnalités Avancées

- **Accueil Dynamique** : Interface moderne avec bannière promotionnelle et portail de découverte via un carrousel de cartes interactives.
- **Portails de Recherche Spécialisés** :
  - Alimentaire : Localisation de supermarchés et boulangeries.
  - High-Tech : Recherche précise de boutiques Fnac, Darty, Apple, etc.
  - Mode : Univers dédié aux vêtements, chaussures et bijouteries.
  - Beauté et Santé : Salons de coiffure, spas et pharmacies.
  - Professionnel : Annuaire interactif de médecins, avocats, photographes et développeurs.
  - **Restaurants** : Découverte gastronomique complète.
- **Messagerie Sécurisée en Temps Réel** : 
  - Chat privé fluide entre amis via Firestore.
  - **Chiffrement de bout en bout (AES-256)** : Les messages sont chiffrés sur l'appareil avant l'envoi, garantissant une confidentialité totale (illisibles même dans la console Firebase).
  - Politique de "Non-Suppression" pour garantir l'intégrité des échanges.
- **Système Social & Sécurité** :
  - Gestion de liste d'amis et invitations par email.
  - Système de signalement et blocage automatique avec redirection vers le support.
  - Notifications in-app pour les nouveaux messages, demandes d'amis et partages de lieux.
- **Profil Utilisateur** : Gestion des avatars avec upload sécurisé sur Firebase Storage.
- **Intégration Google Maps Temps Réel** : Visualisation précise avec gestion intelligente des permissions et bouton "Rechercher dans cette zone".
- **Système d'Aide et Support** :
  - Centre d'assistance personnalisé avec message de bienvenue dynamique.
  - FAQ multi-niveaux structurée pour répondre aux questions fréquentes.
  - Formulaire de signalement de problème et d'avis connecté au support par email.
- **Conformité et Web** :
  - Landing page premium en mode sombre avec effets de glassmorphism.
  - Documents légaux (CGU et Politique de Confidentialité) conformes RGPD et aux exigences d'Apple et Google.

## Architecture

L'application utilise une architecture MVVM (Model-View-ViewModel) simplifiée et organisée de manière fonctionnelle :

- **lib/data/** : Couche de données globale.
  - providers/ : Gestion d'état centralisée (Auth, Chat, Social, Favorites).
  - repository/ : Services Firebase (Firestore, Auth, Storage, Chat, Social).
  - utils/ : Utilitaires de **Chiffrement AES** et gestion des types.
- **lib/ui/** : Interface utilisateur.
  - components/ : Widgets réutilisables (Cartes vedettes, barres de recherche, fiches de détails).
  - screens/ : Ecrans spécialisés connectés à la cartographie et à l'authentification.
  - theme/ : Design system (Couleurs, Typographie Outfit).
- **lib/viewModel/** : Logique métier (Providers) et gestion d'état centralisée via Provider.

## Configuration et Sécurité

Pour des raisons de sécurité, les clés API ne sont pas incluses dans ce dépôt. Vous devez créer vos propres fichiers de configuration locaux :

### Android
Créez un fichier android/local.properties :
MAPS_API_KEY=VOTRE_CLE_GOOGLE_MAPS

### iOS
Créez un fichier ios/Flutter/Keys.xcconfig :
MAPS_API_KEY=VOTRE_CLE_GOOGLE_MAPS

## Installation

1. S'assurer d'avoir Flutter installé (Version stable).
2. Cloner le projet.
3. Exécuter flutter pub get.
4. Pour iOS, exécuter cd ios && pod install.
5. Lancer l'application : flutter run.

## Design System

- **Police** : Outfit (Google Fonts) pour une lisibilité moderne.
- **Esthétique** : Style épuré, haut contraste, bords arrondis.
- **Feedback** : Micro-animations lors des interactions et gestion des erreurs réseau pour une stabilité maximale.

---
© 2026 Malea App - L'excellence au service de la proximité.
