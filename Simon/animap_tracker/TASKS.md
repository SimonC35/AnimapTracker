# Animap Tracker : plan de la V2

Périmètre : uniquement `Simon/animap_tracker`. Les parties de Matts, Mateo et Fabien ne sont pas modifiées.

`[ ]` à faire, `[x]` fait. Une tâche est cochée quand `flutter analyze` et `flutter test` passent.

## Choix retenus

| Sujet | Choix |
|---|---|
| Données | Simulées et sauvegardées sur le téléphone, avec un code prêt à recevoir une API |
| Alertes | Dans l'app et en notification Android, pendant que l'app tourne |
| Zone | Une par animal : centre placé sur la carte, rayon réglé au curseur |
| Accueil | Mini-carte, mes animaux, dernières alertes, statistiques du jour |

### Confirmés par Simon

- [x] **Animaux** : 3 animaux simulés (un chien, un chat et un lapin), que l'on peut ajouter, renommer et supprimer.
- [x] **Design** : on garde le vert, le logo et les 5 onglets actuels, en plus propre.
- [x] **Carte** : passage de la page web (WebView) à `flutter_map`, voir étape 2.
- [x] **Compte** : nom, e-mail et mot de passe modifiables.

## Étape 0 : bugs

- [x] **Clavier absent à la connexion** : vérifié sur le téléphone avec l'APK du 18/12/2026.
- [x] **Retour Android** : depuis l'accueil, le bouton retour ramène à la connexion.
- [x] **Pas de déconnexion** dans l'app.
- [x] **Langue oubliée** à chaque redémarrage.
- [x] **Messages d'erreur** uniquement en français, quelle que soit la langue.
- [x] **Icônes inversées** sur la création de compte (nom et e-mail).
- [x] **Connexion sans contrôle** : en démo, les champs vides sont acceptés.
- [x] **Onglet Paramètres** : il affiche un second formulaire de connexion qui ne fait rien (remplacé par la langue et la déconnexion, complété à l'étape 6).

## Étape 1 : fondations

- [x] Modèles `Animal`, `Position`, `Zone`, `Alerte`, `Compte`.
- [x] Une interface d'accès aux données, avec une version locale simulée. Les pages ne savent pas d'où viennent les données.
- [x] Conserver les appels existants au serveur (connexion, inscription, dernières positions).
- [x] Sauvegarde sur le téléphone avec `shared_preferences` : animaux, zones, alertes, compte, langue.
- [x] Simulation de 3 animaux (chien, chat, lapin), dont un qui sort régulièrement de sa zone.
- [x] Simulation du direct : nouvelles positions pendant l'utilisation, en accéléré pour la démo.
- [x] Remplacer la variable globale `lang` par un état partagé avec `provider`.
- [x] Thème commun et composants réutilisables (cartes, titres, état vide).

**Terminé quand** : les animaux et leurs positions survivent à un redémarrage.

## Étape 2 : carte

- [x] Remplacer la WebView par `flutter_map`. La zone et le choix d'animal sont plus simples à faire, et l'app ne dépend plus de scripts chargés depuis Internet.
- [x] Identifier l'app auprès d'OpenStreetMap et afficher l'attribution obligatoire.
- [x] Sélecteur pour passer d'un animal à l'autre, ou tous les afficher.
- [x] Trajet de l'animal choisi, avec sa période (1 h, 6 h, 24 h) à la place du nombre de points.
- [x] Appui sur un point : date, heure et coordonnées.
- [x] Affichage du cercle de la zone.
- [x] Message clair sans connexion Internet.

**Terminé quand** : on change d'animal et la carte suit, avec son trajet et sa zone.

## Étape 3 : liste des animaux

- [x] Une ligne par animal : nom, espèce, état (dans la zone, sorti), dernière position.
- [x] Appui sur un animal : ouvre sa carte.
- [x] Ajouter, renommer et supprimer un animal, avec confirmation avant suppression.
- [x] Recherche par nom.

**Terminé quand** : choisir un animal dans la liste ouvre la bonne carte.

## Étape 4 : zones et alertes

- [x] Éditeur de zone : appui pour le centre, curseur pour le rayon, enregistrement.
- [x] Calcul de la distance entre la position et le centre.
- [x] Alerte à la sortie de zone, et une seule tant que l'animal reste dehors.
- [x] Information au retour dans la zone.
- [x] Marge de tolérance, pour éviter les fausses alertes dues à l'imprécision du GPS.
- [x] Page Alertes : historique, lues et non lues, filtre par animal, suppression.
- [x] Nombre d'alertes non lues sur l'onglet.
- [x] Notification Android avec `flutter_local_notifications`, et demande d'autorisation (Android 13 et plus).
- [x] Appui sur une alerte : ouvre la carte à l'endroit de la sortie.

**Terminé quand** : un animal simulé sort de son rayon, et l'alerte arrive dans l'app et en notification.

**Limite** : pas de surveillance quand l'app est fermée. Il faudrait un serveur ou une tâche de fond.

## Étape 5 : accueil

- [x] Mini-carte avec la dernière position de tous les animaux.
- [x] Mes animaux, avec leur état.
- [x] Dernières alertes et nombre de non lues.
- [x] Statistiques du jour : distance parcourue et temps hors zone.
- [x] Chaque widget ouvre la page correspondante.
- [x] Bandeau discret « Données simulées » en démo.

**Terminé quand** : l'accueil se met à jour seul quand une position arrive.

## Étape 6 : paramètres et compte

- [x] Afficher et modifier le nom et l'e-mail.
- [x] Changer le mot de passe, en demandant l'ancien.
- [x] Ne jamais enregistrer le mot de passe en clair.
- [x] Choix de la langue dans une liste.
- [x] Activer ou couper les notifications.
- [x] Déconnexion.
- [x] Réinitialiser les données de démo.

**Terminé quand** : un nom modifié reste après un redémarrage.

## Étape 7 : finitions

- [x] Traduire tous les nouveaux textes en français, anglais et breton. Le breton est à faire relire.
- [x] Vérifier petits écrans, grands écrans et grande taille de texte.
- [x] Tests : zones, alertes, sauvegarde et chaque page.
- [x] Remplacer l'identifiant `com.example.animap_tracker` (l'app sera vue comme une nouvelle app).
- [ ] Créer une vraie clé de signature, à ne jamais mettre dans git (configuration prête, commande dans le README).
- [x] Vérifier l'icône de l'app.
- [x] Mettre à jour le README.
- [ ] Ajouter des captures d'écran au README.
- [x] Passer en version 2.0.0.
- [ ] Tester l'APK 2.0.0 sur le téléphone.
- [ ] Faire relire les textes en breton.
- [x] Préparer l'iPhone : icône, notifications, iOS 15.
- [ ] Compiler et tester sur l'iPhone, depuis le Mac.

## Plus tard, avec un serveur

Le serveur actuel ne fournit que la connexion, l'inscription et les positions GPS, sans distinguer le compte. Il faudrait ajouter :

- la liste des animaux d'un compte et leurs positions ;
- la modification du compte ;
- les zones et les alertes, calculées par le serveur pour fonctionner app fermée ;
- l'envoi du jeton de connexion et le HTTPS.

## Ordre de travail

Étapes 0 et 1, puis 2, 3, 4, 5, 6 et 7. L'accueil vient après les alertes, car il les affiche. Un ou plusieurs commits par étape, faits par Simon.
