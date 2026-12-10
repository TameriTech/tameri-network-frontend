# Tameri Network — Frontend

Application Flutter de Tameri Network, le réseau social qui met en relation les orphelinats et les donateurs.

## Reprendre le projet

- [Démarrer en local, configurer les URL et compiler l’APK](docs/developpement-local.md).
- [Retrouver le backend, son architecture et les routes API](https://github.com/TameriTech/tameri-network-backend).
- [Contribuer, organiser la recette et passer le relais](CONTRIBUTING.md).

## Repères dans le dépôt

| Emplacement | Rôle |
|---|---|
| `lib/main.dart` | Point d’entrée Flutter |
| `lib/core/`, `lib/features/`, `lib/shared/` | Configuration et composants transverses, fonctionnalités et composants partagés |
| `android/`, `web/` | Configuration des plateformes |
| `assets/`, `pubspec.yaml` | Ressources et dépendances |
| `test/` | Tests Flutter |
| `Dockerfile`, `docker-compose.yml`, `entrypoint.sh` | Environnement de développement |

## Vérifier une modification

Dans le conteneur de développement, depuis la racine du projet.

```bash
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
```

Le [workflow Flutter CI](.github/workflows/flutter-ci.yml) lance l’analyse et les tests. Suivre le [guide de développement](docs/developpement-local.md) pour produire et tester un APK.
