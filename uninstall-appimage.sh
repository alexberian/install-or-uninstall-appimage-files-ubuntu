#!/usr/bin/env bash
set -e

# ============================================================
# AppImage Uninstaller for Ubuntu / Linux
# ------------------------------------------------------------
# Usage:
#   ./uninstall-appimage.sh AppName
#
# Example:
#   ./uninstall-appimage.sh PrusaSlicer
# ============================================================

APP_NAME="$1"

if [[ -z "$APP_NAME" ]]; then
    echo "Usage: $0 AppName"
    echo "Example: $0 MyApp"
    exit 1
fi

BIN_DIR="$HOME/.local/bin"
DESKTOP_DIR="$HOME/.local/share/applications"

echo "🧹 Uninstalling '${APP_NAME}'..."

# Remove AppImage binary
if [[ -f "${BIN_DIR}/${APP_NAME}.AppImage" ]]; then
    rm -f "${BIN_DIR}/${APP_NAME}.AppImage"
    echo "✅ Removed ${BIN_DIR}/${APP_NAME}.AppImage"
fi

# Remove icons (.png or .svg)
if [[ -f "${BIN_DIR}/${APP_NAME}.png" ]]; then
    rm -f "${BIN_DIR}/${APP_NAME}.png"
    echo "✅ Removed ${BIN_DIR}/${APP_NAME}.png"
fi

if [[ -f "${BIN_DIR}/${APP_NAME}.svg" ]]; then
    rm -f "${BIN_DIR}/${APP_NAME}.svg"
    echo "✅ Removed ${BIN_DIR}/${APP_NAME}.svg"
fi

# Remove desktop entry
if [[ -f "${DESKTOP_DIR}/${APP_NAME}.desktop" ]]; then
    rm -f "${DESKTOP_DIR}/${APP_NAME}.desktop"
    echo "✅ Removed ${DESKTOP_DIR}/${APP_NAME}.desktop"
fi

# Update desktop database
update-desktop-database "${DESKTOP_DIR}" >/dev/null 2>&1 || true

echo "🎉 '${APP_NAME}' has been completely uninstalled."
echo "ℹ️  You may need to run 'nautilus -q' or log out/in to refresh the app menu."

