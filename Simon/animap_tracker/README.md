# Animap Tracker : Application mobile Flutter

> Projet de fin d'étude : BTS CIEL (Cybersécurité, Informatique et réseaux, ELectronique)
> De janvier 2025 à juin 2025

Application mobile de suivi GPS d'animaux, développée avec Flutter. Elle constitue la partie interface utilisateur principale du projet Animap Tracker.

## Fonctionnalités

- Affichage des N dernières positions GPS et du trajet sur une carte OpenStreetMap
- Inscription et connexion via l'API Django
- Disponible en **français**, **anglais** et **breton**

## Prérequis

- Flutter 3.50+ (Dart 3.14+)
- Java 17+ pour Android
- Un émulateur Android/iOS ou un appareil physique connecté

## Installation et lancement

```bash
# Installer les dépendances
flutter pub get

# Lancer avec des données simulées, sans serveur
flutter run

# Lancer avec le vrai serveur Django
flutter run --dart-define=API_URL=http://192.168.1.10:8000

# Lancer les tests
flutter test

# Compiler un APK Android autonome, avec des données simulées
flutter build apk --release

# Compiler pour iOS (macOS requis)
flutter build ios --release
```

## Structure

```
lib/
├── main.dart          # Point d'entrée + navigation principale
├── config.dart        # Adresse du serveur (sans adresse : mode démonstration)
├── models.dart        # Animal, position, zone, alerte, compte
├── repository.dart    # Accès aux données (simulées ou serveur) et sauvegarde
├── demo_data.dart     # Animaux et déplacements simulés
├── app_state.dart     # État partagé : langue, compte, animaux, positions
├── theme.dart         # Couleurs et thème
├── widgets.dart       # Composants communs
├── first_page.dart    # Connexion
├── account_page.dart  # Création de compte
├── home.dart          # Accueil
├── map_page.dart      # Carte (flutter_map)
├── list_page.dart     # Liste des animaux
├── alert_page.dart    # Historique des alertes
├── zone_page.dart     # Réglage de la zone d'un animal
├── notifications.dart # Notifications Android
├── osm.dart           # Fond de carte OpenStreetMap
├── settings_page.dart # Compte, langue, notifications, déconnexion
├── form_dialog.dart   # Petit formulaire réutilisable
├── password.dart      # Empreinte du mot de passe (démo)
├── localization.dart  # Gestion des langues
└── locales/           # Traductions (FR, EN, breton)
```

## Mode démonstration

Sans `API_URL`, l'application fonctionne sans serveur :

- la connexion et la création de compte acceptent n'importe quelle saisie non vide. Un mot de passe choisi à l'inscription ou dans les paramètres est ensuite exigé pour cet e-mail. Seule son empreinte est enregistrée ;
- un chien, un chat et un lapin se déplacent près de Lannion : 24 heures d'historique (un point toutes les 5 minutes), puis une nouvelle position toutes les 10 secondes ;
- la carte montre les animaux en direct, leur zone et leur trajet sur 1, 6 ou 24 heures.

Une connexion Internet reste nécessaire pour le fond de carte.

## Limites connues

- Avec le serveur, le compte ne peut pas être modifié : il n'a pas encore de route pour cela.
- Les zones ne sont surveillées que quand l'application tourne.
- Les échanges avec le serveur se font en HTTP non chiffré.

## Dépendances principales

| Package | Rôle |
|---|---|
| `material_ui` | Composants Material (remplace `flutter/material.dart`) |
| `provider` | Gestion d'état |
| `shared_preferences` | Sauvegarde sur le téléphone |
| `crypto` | Empreinte du mot de passe |
| `http` | Requêtes vers l'API Django |
| `flutter_local_notifications` | Notifications Android |
| `flutter_map`, `latlong2` | Carte OpenStreetMap |
