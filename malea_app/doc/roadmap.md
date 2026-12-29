# Roadmap Master : Maléa v1.0 - MVP Store

Ce document définit l'enchaînement logique de la construction de Maléa pour sa sortie publique.

---

## 🟦 Epic 0 : Spécifications & Conception
**Objectif** : Zéro ambiguïté technique ou visuelle.
- [ ] **Specs 0.1** : Cadrage fonctionnel complet (Règles métier).
- [ ] **Specs 0.2** : Rédaction des User Stories (Critères d'acceptation).
- [ ] **Design 0.3** : Maquettage UX/UI intégral (Figma).
- [ ] **Data 0.4** : Architecture Firestore (Schémas, Relations, Index).

## 🟧 Epic 1 : Authentification
**Objectif** : Un accès fluide et conforme à la Guideline 4.8 d'Apple.
- [x] **Dev 1.1** : Intégration Firebase Auth (Apple, Google, Email).
- [x] **Logic 1.2** : Provider d'état d'authentification (Persistent State).
- [x] **UI 1.3** : Écrans de Login, Signup et Récupération de mot de passe.

## 🟪 Epic 2 : Cartes & Recherche Dynamique
**Objectif** : La meilleure expérience d'exploration urbaine.
- [ ] **Infra 2.1** : Configuration Maps SDK (clés API, permissions).
- [ ] **Dev 2.2** : Moteur de recherche dynamique (Places API).
- [ ] **Logic 2.3** : Système de filtrage par catégories (Catégories Firestore).
- [ ] **UI 2.4** : Marqueurs personnalisés (Pins violets) et fiches détails.

## 🟩 Epic 3 : Fonctionnalités Sociales
**Objectif** : Créer de la rétention utilisateur.
- [ ] **Post 3.1** : Création et affichage du flux "Discover" (Photos/Comptes).
- [ ] **Chat 3.2** : Messagerie temps réel (Firestore Streams).
- [ ] **Social 3.3** : Système de partage de favoris et invitations d'amis.

## 🟥 Epic 4 : Phase de QA & Soumission
**Objectif** : Zéro crash en production.
- [ ] **Bug 4.1** : Bug bash (Nettoyage des erreurs logs, performance).
- [ ] **Hardware 4.2** : Tests sur iPhone physique (Release Mode).
- [ ] **Compliance 4.3** : Validation RGPD/Apple (Suppression de compte, Privacy Policy).
- [ ] **Store 4.4** : Préparation des captures d'écran et métadonnées pour le Store.
