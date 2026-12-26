# IA PRONOSTIC

Pronostics football (5 championnats), sans serveur, sans clé API, sans abonnement.

## Installation
1. Décompresser le ZIP et ouvrir le dossier.
2. `flutter create --platforms=android,ios .`
3. `dart run tool/setup.dart`
4. `flutter pub get`
5. `flutter test`
6. `flutter run` ou `flutter build apk --release`

iOS demande un Mac avec Xcode : `flutter build ipa --release`.

## Fonctionnement
Données CSV de football-data.co.uk (3 saisons), gardées en cache pour le hors-ligne.
Modèle de Poisson pondéré par l'ancienneté des matchs.
Les agents 4 (compositions) et 5 (contexte) restent sans données.
Le bouton de test compare le modèle à une référence naïve et aux bookmakers sur le passé.

Ce sont des probabilités, pas des garanties. Vérifier les conditions d'utilisation de la source avant de publier l'application.
