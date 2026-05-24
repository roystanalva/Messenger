#!/bin/bash
# ============================================================================
# SecureChat Build Script
# Company: Klixa
# Builds: Windows Server EXE, Android APK
# ============================================================================

set -e

echo ""
echo "=== SecureChat Build Script ==="
echo ""

# ---- 1. Build Windows Server EXE ----
echo "[1/3] Building Windows Server EXE..."
cd "$(dirname "$0")/../backend"

npm install
npx pkg src/server.js --targets node18-win-x64 --output "../build/SecureChat-Server.exe" --compress GZip
echo "[OK] Server EXE built"

# ---- 2. Build Android APK ----
echo "[2/3] Building Android APK..."
cd "$(dirname "$0")/../mobile/android"

if command -v java &> /dev/null; then
    if [ -n "$ANDROID_HOME" ]; then
        ./gradlew assembleDebug --no-daemon
        echo "[OK] APK built"
    else
        echo "[WARN] ANDROID_HOME not set. Skipping APK build."
    fi
else
    echo "[SKIP] Java not found. APK build skipped."
fi

# ---- 3. Verify ----
echo "[3/3] Verifying..."
cd "$(dirname "$0")/.."
if [ -f "build/SecureChat-Server.exe" ]; then
    ls -lh build/SecureChat-Server.exe
fi

echo ""
echo "=== Build complete ==="
