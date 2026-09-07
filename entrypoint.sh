#!/bin/bash
# ============================================
# Tameri Network - Container Entrypoint
# Initializes Flutter project on first run
# ============================================

set -e

PROJECT_NAME="tameri_network"
APP_DIR="/app"

# Check if Flutter project already exists
if [ ! -f "${APP_DIR}/pubspec.yaml" ]; then
    echo "========================================"
    echo "  🚀 Initializing Tameri Network..."
    echo "========================================"
    
    # Create Flutter project in current directory
    flutter create \
        --org com.tamerinetwork \
        --project-name ${PROJECT_NAME} \
        --platforms android,web \
        --template app \
        .
    
    echo ""
    echo "========================================"
    echo "  ✅ Project initialized successfully!"
    echo "========================================"
else
    echo "========================================"
    echo "  📱 Tameri Network project found."
    echo "  Skipping initialization."
    echo "========================================"
fi

# Get dependencies
echo "📦 Getting dependencies..."
flutter pub get

echo ""
echo "========================================"
echo "  🎯 Ready! Available commands:"
echo "  ─────────────────────────────────────"
echo "  flutter run -d web-server --web-port=3000 --web-hostname=0.0.0.0"
echo "  flutter build apk"
echo "  flutter test"
echo "========================================"
echo ""

# Execute the passed command (default: bash)
exec "$@"
