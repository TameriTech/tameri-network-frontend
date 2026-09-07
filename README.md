# 🌟 Tameri Network - Frontend

A Flutter-based social network platform connecting orphanages with donors.

---

## 🐳 Docker Development Setup

### Prerequisites
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed and running

### Getting Started

#### 1. Build the Docker image (first time only)
```powershell
docker-compose build
```
> ⏱️ This takes **10-15 minutes** on first run (downloads Flutter SDK + Android SDK).

#### 2. Start the development container
```powershell
docker-compose up -d
```

#### 3. Enter the container
```powershell
docker exec -it tameri-network-dev bash
```

#### 4. Run the app (inside container)

**Flutter Web (recommended for development):**
```bash
flutter run -d web-server --web-port=3000 --web-hostname=0.0.0.0
```
Then open **http://localhost:3000** in your browser.

**Build Android APK:**
```bash
flutter build apk --release
```
The APK will be at `build/app/outputs/flutter-apk/app-release.apk`

---

## 📁 Project Structure

```
Tameri-Network-Frontend/
├── Dockerfile              # Flutter dev container definition
├── docker-compose.yml      # Container orchestration
├── entrypoint.sh           # Auto-initializes Flutter project
├── .dockerignore           # Files excluded from Docker context
├── lib/                    # 🎯 Main Flutter source code
│   ├── main.dart           # App entry point
│   ├── screens/            # Screen/page widgets
│   ├── widgets/            # Reusable UI components
│   ├── models/             # Data models
│   ├── services/           # API & business logic
│   ├── providers/          # State management
│   └── utils/              # Helpers & constants
├── assets/                 # Images, fonts, etc.
├── test/                   # Unit & widget tests
└── pubspec.yaml            # Dependencies
```

---

## 🛠️ Useful Commands (inside container)

| Command | Description |
|---------|-------------|
| `flutter pub get` | Install dependencies |
| `flutter run -d web-server --web-port=3000 --web-hostname=0.0.0.0` | Run web dev server |
| `flutter build apk` | Build Android APK |
| `flutter test` | Run tests |
| `flutter doctor` | Check environment |
| `flutter clean` | Clean build cache |

---

## 🛑 Stopping

```powershell
docker-compose down
```

To also remove cached volumes (pub-cache, gradle):
```powershell
docker-compose down -v
```
