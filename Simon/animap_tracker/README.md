# Animap Tracker — Application mobile Flutter

> Projet de fin d'étude — BTS CIEL (Cybersécurité, Informatique et réseaux, ELectronique)
> Janvier 2025 — Juin 2025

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

# Lancer en indiquant l'adresse du serveur Django
flutter run --dart-define=API_URL=http://192.168.1.10:8000

# Lancer en démonstration, sans serveur ni connexion
flutter run --dart-define=DEMO=true

# Lancer les tests
flutter test

# Compiler un APK Android (release)
flutter build apk --release

# Compiler pour iOS (macOS requis)
flutter build ios --release
```

## Structure

```
lib/
├── main.dart          # Point d'entrée + navigation principale
├── config.dart        # Adresse du serveur et mode démonstration
├── first_page.dart    # Connexion
├── account_page.dart  # Création de compte
├── home.dart          # Accueil
├── map_page.dart      # Carte (WebView)
├── list_page.dart     # Liste (à développer)
├── alert_page.dart    # Alertes (à développer)
├── login_page.dart    # Onglet Paramètres (choix de la langue)
├── localization.dart  # Gestion des langues
└── locales/           # Traductions (FR, EN, breton)
assets/html/map.html   # Carte Leaflet
```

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
