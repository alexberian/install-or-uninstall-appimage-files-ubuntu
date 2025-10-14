#!/usr/bin/env bash
set -e

# ============================================================
# AppImage Installer for Ubuntu / Linux
# ------------------------------------------------------------
# Usage:
#   ./install-appimage.sh /path/to/AppImage AppName [/path/to/icon.(png|svg)]
#
# Example:
#   ./install-appimage.sh ~/Downloads/PrusaSlicer.AppImage PrusaSlicer ~/Downloads/prusa.svg
# ============================================================

APPIMAGE_PATH="$1"
APP_NAME="$2"
CUSTOM_ICON="$3"

# --- Basic checks ---
if [[ -z "$APPIMAGE_PATH" || -z "$APP_NAME" ]]; then
    echo "Usage: $0 /path/to/appimage AppName [/path/to/icon.png|.svg]"
    exit 1
fi

if [[ ! -f "$APPIMAGE_PATH" ]]; then
    echo "❌ Error: AppImage not found at '$APPIMAGE_PATH'"
    exit 1
fi

# --- Directories ---
BIN_DIR="$HOME/.local/bin"
DESKTOP_DIR="$HOME/.local/share/applications"
mkdir -p "$BIN_DIR" "$DESKTOP_DIR"

# --- Copy AppImage ---
TARGET_APPIMAGE="$BIN_DIR/${APP_NAME}.AppImage"
cp "$APPIMAGE_PATH" "$TARGET_APPIMAGE"
chmod +x "$TARGET_APPIMAGE"
echo "✅ Installed AppImage to: $TARGET_APPIMAGE"

# --- Handle Icon (supports PNG or SVG) ---
ICON_PATH=""
if [[ -n "$CUSTOM_ICON" && -f "$CUSTOM_ICON" ]]; then
    ICON_EXT="${CUSTOM_ICON##*.}"
    cp "$CUSTOM_ICON" "$BIN_DIR/${APP_NAME}.${ICON_EXT}"
    ICON_PATH="$BIN_DIR/${APP_NAME}.${ICON_EXT}"
    echo "✅ Using custom icon: $ICON_PATH"
else
    echo "🔍 No valid custom icon provided — trying to extract from AppImage..."
    TEMP_DIR=$(mktemp -d)
    (cd "$TEMP_DIR" && "$APPIMAGE_PATH" --appimage-extract >/dev/null 2>&1 || true)
    if [[ -d "$TEMP_DIR/squashfs-root" ]]; then
        FOUND_ICON=$(find "$TEMP_DIR/squashfs-root" -type f \( -name "*.png" -o -name "*.svg" \) | head -n 1)
        if [[ -n "$FOUND_ICON" ]]; then
            ICON_EXT="${FOUND_ICON##*.}"
            cp "$FOUND_ICON" "$BIN_DIR/${APP_NAME}.${ICON_EXT}"
            ICON_PATH="$BIN_DIR/${APP_NAME}.${ICON_EXT}"
            echo "✅ Extracted icon from AppImage: $ICON_PATH"
        else
            echo "⚠️  No icon found in AppImage."
        fi
        rm -rf "$TEMP_DIR"
    fi
fi

# --- Ask for MIME types ---
read -rp "💬 Enter MIME types this app should open (e.g. text/plain;application/pdf;), or leave blank: " MIME_TYPES

# --- Create Desktop Entry ---
DESKTOP_FILE="$DESKTOP_DIR/${APP_NAME}.desktop"
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Name=${APP_NAME}
Exec=${TARGET_APPIMAGE} %f
Icon=${ICON_PATH:-application-x-executable}
Type=Application
Categories=Utility;
StartupNotify=true
Terminal=false
MimeType=${MIME_TYPES}
EOF

chmod +x "$DESKTOP_FILE"
update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true

echo
echo "🎉 Done! '${APP_NAME}' is now installed and visible in your Applications menu."
if [[ -n "$MIME_TYPES" ]]; then
    echo "📂 It will appear as an 'Open With' option for: $MIME_TYPES"
else
    echo "ℹ️ You can later edit ~/.local/share/applications/${APP_NAME}.desktop to add MIME types."
fi

