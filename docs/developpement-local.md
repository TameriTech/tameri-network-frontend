# Démarrage local et APK Android

## Préparer le backend

Démarrer d’abord le [backend Tameri Network](https://github.com/TameriTech/tameri-network-backend) et vérifier [la santé de la passerelle](http://localhost:8000/health) et [Swagger](http://localhost:8000/docs) depuis son poste. Le dépôt backend est privé et nécessite un accès GitHub.

## Préparer le frontend

Démarrer Docker Desktop. Depuis un terminal, cloner le frontend si nécessaire.

```bash
git clone https://github.com/TameriTech/tameri-network-frontend.git
cd tameri-network-frontend
```

Copier [`.env.example`](../.env.example) en `.env` sur un nouveau clone (`cp .env.example .env` sous Bash ou `Copy-Item .env.example .env` sous PowerShell). Sur un poste déjà configuré, éditer le fichier existant. Choisir l’hôte selon l’endroit où s’exécute le client.

| Client | Hôte du backend |
|---|---|
| Navigateur sur le poste backend | `localhost` |
| Émulateur Android standard sur le poste backend | `10.0.2.2` |
| Téléphone Android physique | IPv4 locale du poste backend, joignable depuis le téléphone |
| Client avec backend sur un autre poste | Adresse de ce poste joignable depuis le client |

Renseigner les trois URL. Remplacer `HOTE_BACKEND` par l’hôte choisi et conserver les ports et le chemin pour la configuration Compose fournie.

```dotenv
API_BASE_URL=http://HOTE_BACKEND:8000
WS_BASE_URL=ws://HOTE_BACKEND:8011
MEDIA_BASE_URL=http://HOTE_BACKEND:9000/tameri-media
```

Sous Windows, `ipconfig` affiche l’IPv4 de l’interface Wi-Fi ou Ethernet du poste backend. Depuis le téléphone, ouvrir `http://IP_DU_PC:8000/health` avant de compiler. En cas d’échec, vérifier le réseau, les ports publiés et le pare-feu. Le fichier `.env` est embarqué dans l’application. Utiliser uniquement des valeurs publiques pour le client et recompiler après un changement d’adresse.

## Démarrer le conteneur

Depuis la racine du frontend, exécuter ces commandes. Refaire le build de l’image après une modification du Dockerfile ou de ses dépendances. Le premier démarrage télécharge les outils et dépendances.

```bash
docker compose build
docker compose up -d
docker compose ps
docker exec -it tameri-network-dev bash
```

Si le conteneur s’arrête avant d’ouvrir le shell, examiner `docker compose logs --tail=100 tameri-app`. Sur une ancienne installation, la commande Compose peut s’écrire `docker-compose`.

## Lancer Flutter Web

Dans le conteneur, exécuter la commande suivante puis ouvrir [l’application Web](http://localhost:3000) depuis le poste.

```bash
flutter run -d web-server --web-port=3000 --web-hostname=0.0.0.0
```

## Compiler et retrouver l’APK

Dans le conteneur, exécuter les commandes suivantes.

```bash
flutter --version
flutter build apk --release
```

L’APK est disponible dans le dossier frontend sur le poste, à l’emplacement `build/app/outputs/flutter-apk/app-release.apk`. Ce chemin est accessible grâce au montage du projet dans le conteneur. La [configuration Android](../android/app/build.gradle.kts) utilise actuellement la clé de débogage pour le build `release`. Cet APK est destiné à la recette interne. Une distribution officielle exige une configuration de signature dédiée.

## Recette et dépannage

1. Vérifier la connectivité du téléphone via `/health`, puis installer et ouvrir l’APK.
2. Réaliser une inscription de test, se déconnecter, puis se reconnecter avec ce compte. Vérifier l’affichage du profil.
3. Selon le périmètre, vérifier un échange en temps réel et l’affichage d’un média de test. Le contrôle `/health` couvre uniquement la passerelle.
4. Noter dans l’issue les deux SHA Git, la version Flutter, le modèle et la version Android, l’artefact et les résultats. Stocker l’APK dans l’emplacement de recette convenu et joindre sa référence.

Si l’application ne parvient pas à se connecter, comparer les trois URL embarquées avec le poste ciblé, puis vérifier le service en cause. Si la compilation échoue, relever la première erreur et joindre le résultat de `flutter doctor -v` après avoir expurgé les données sensibles.

Exécuter `docker compose down` depuis le poste pour arrêter le frontend. L’option `-v` supprime ses volumes de cache.
