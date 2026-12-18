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
├── demo_data.dart     # Positions GPS simulées
├── first_page.dart    # Connexion
├── account_page.dart  # Création de compte
├── home.dart          # Accueil
├── map_page.dart      # Carte (WebView)
├── list_page.dart     # Liste (à développer)
├── alert_page.dart    # Alertes (à développer)
├── settings_page.dart # Onglet Paramètres (langue et déconnexion)
├── localization.dart  # Gestion des langues
└── locales/           # Traductions (FR, EN, breton)
assets/html/map.html   # Carte Leaflet
```

## Mode démonstration

Sans `API_URL`, l'application fonctionne sans serveur :

- la connexion et la création de compte acceptent n'importe quelle saisie non vide, rien n'est enregistré ;
- la carte affiche 24 heures de positions simulées d'un animal près de Lannion (288 points, un toutes les 5 minutes).

Une connexion Internet reste nécessaire pour le fond de carte.

## Limites connues

- Les pages Liste et Alertes sont vides pour l'instant.
- Le formulaire de l'onglet Paramètres n'est pas relié au serveur.
- Les échanges avec le serveur se font en HTTP non chiffré.

## Dépendances principales

| Package | Rôle |
|---|---|
| `material_ui` | Composants Material (remplace `flutter/material.dart`) |
| `provider` | Gestion d'état |
| `http` | Requêtes vers l'API Django |
| `webview_flutter` | Affichage de la carte Leaflet (`assets/html/map.html`) |
