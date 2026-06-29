#!/usr/bin/env bash
set -e

# ============================================================
# AppImage Installer for Ubuntu / Linux
# ------------------------------------------------------------
# Usage:
#   ./install-appimage.sh /path/to/AppImage [AppName] [/path/to/icon.(png|svg)]
#
# AppName and icon are optional: if omitted, the script tries to
# read them from the .desktop file embedded inside the AppImage.
#
# Example:
#   ./install-appimage.sh ~/Downloads/PrusaSlicer.AppImage
#   ./install-appimage.sh ~/Downloads/PrusaSlicer.AppImage PrusaSlicer ~/Downloads/prusa.svg
# ============================================================

APPIMAGE_PATH="$1"
APP_NAME="$2"
CUSTOM_ICON="$3"

# --- Basic checks ---
if [[ -z "$APPIMAGE_PATH" ]]; then
    echo "Usage: $0 /path/to/appimage [AppName] [/path/to/icon.png|.svg]"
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

# --- Extract the AppImage once, up front (for name + icon detection) ---
# Run extraction from an executable copy so we don't alter the source file's
# permissions, and so a non-executable source still works.
TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

SQUASHFS=""
echo "🔍 Inspecting AppImage contents..."
cp "$APPIMAGE_PATH" "$TEMP_DIR/app.AppImage"
chmod +x "$TEMP_DIR/app.AppImage"
(cd "$TEMP_DIR" && ./app.AppImage --appimage-extract >/dev/null 2>&1 || true)
if [[ -d "$TEMP_DIR/squashfs-root" ]]; then
    SQUASHFS="$TEMP_DIR/squashfs-root"
else
    echo "⚠️  Could not extract the AppImage to read its name/icon."
fi

# Locate the embedded .desktop file (if any)
DESKTOP_SRC=""
if [[ -n "$SQUASHFS" ]]; then
    DESKTOP_SRC=$(find "$SQUASHFS" -maxdepth 2 -name "*.desktop" 2>/dev/null | head -n 1)
fi

# --- Resolve the application name ---
if [[ -z "$APP_NAME" && -n "$DESKTOP_SRC" ]]; then
    APP_NAME=$(grep -m1 '^Name=' "$DESKTOP_SRC" | cut -d= -f2- | sed 's/[[:space:]]*$//')
    [[ -n "$APP_NAME" ]] && echo "✅ Detected app name: $APP_NAME"
fi

# --- Read StartupWMClass so the running window groups under the launcher ---
# Without this, the desktop shows a second, generic icon for the running app
# instead of reusing the launcher's icon.
WM_CLASS=""
if [[ -n "$DESKTOP_SRC" ]]; then
    WM_CLASS=$(grep -m1 '^StartupWMClass=' "$DESKTOP_SRC" | cut -d= -f2- | sed 's/[[:space:]]*$//')
    [[ -n "$WM_CLASS" ]] && echo "✅ Detected window class: $WM_CLASS"
fi

# --- Read the MIME types the app declares it can open ---
DETECTED_MIME=""
if [[ -n "$DESKTOP_SRC" ]]; then
    DETECTED_MIME=$(grep -m1 '^MimeType=' "$DESKTOP_SRC" | cut -d= -f2- | sed 's/[[:space:]]*$//')
    [[ -n "$DETECTED_MIME" ]] && echo "✅ Detected MIME types: $DETECTED_MIME"
fi

while [[ -z "$APP_NAME" ]]; do
    echo "⚠️  No application name was provided or found inside the AppImage."
    read -rp "❓ Enter a name for the app, or leave blank to cancel: " APP_NAME
    if [[ -z "$APP_NAME" ]]; then
        echo "❌ Installation cancelled by user."
        exit 1
    fi
done

# Sanitize the name for use in filenames (strip spaces)
SAFE_NAME=$(echo "$APP_NAME" | tr -s ' ' '_')

# --- Copy AppImage ---
TARGET_APPIMAGE="$BIN_DIR/${SAFE_NAME}.AppImage"
cp "$APPIMAGE_PATH" "$TARGET_APPIMAGE"
chmod +x "$TARGET_APPIMAGE"
echo "✅ Installed AppImage to: $TARGET_APPIMAGE"

# --- Resolve the icon (PNG or SVG) ---
ICON_PATH=""
install_icon() {
    # $1 = source icon file -> copies into BIN_DIR and sets ICON_PATH
    local src="$1"
    local ext="${src##*.}"
    cp "$src" "$BIN_DIR/${SAFE_NAME}.${ext}"
    ICON_PATH="$BIN_DIR/${SAFE_NAME}.${ext}"
}

if [[ -n "$CUSTOM_ICON" && -f "$CUSTOM_ICON" ]]; then
    install_icon "$CUSTOM_ICON"
    echo "✅ Using custom icon: $ICON_PATH"
elif [[ -n "$SQUASHFS" ]]; then
    echo "🔍 Looking for an icon inside the AppImage..."
    FOUND_ICON=""

    # 1. Prefer the icon named in the .desktop file
    if [[ -n "$DESKTOP_SRC" ]]; then
        ICON_NAME=$(grep -m1 '^Icon=' "$DESKTOP_SRC" | cut -d= -f2- | sed 's/[[:space:]]*$//')
        if [[ -n "$ICON_NAME" ]]; then
            FOUND_ICON=$(find "$SQUASHFS" -type f \
                \( -name "${ICON_NAME}.png" -o -name "${ICON_NAME}.svg" -o -name "${ICON_NAME}" \) \
                2>/dev/null | head -n 1)
        fi
    fi

    # 2. Fall back to the top-level .DirIcon (resolve if it's a symlink)
    if [[ -z "$FOUND_ICON" && -e "$SQUASHFS/.DirIcon" ]]; then
        FOUND_ICON=$(readlink -f "$SQUASHFS/.DirIcon")
    fi

    # 3. Last resort: the first image we can find
    if [[ -z "$FOUND_ICON" ]]; then
        FOUND_ICON=$(find "$SQUASHFS" -type f \( -name "*.png" -o -name "*.svg" \) 2>/dev/null | head -n 1)
    fi

    if [[ -n "$FOUND_ICON" && -f "$FOUND_ICON" ]]; then
        install_icon "$FOUND_ICON"
        echo "✅ Extracted icon from AppImage: $ICON_PATH"
    fi
fi

# --- If still no icon, let the user supply one or cancel ---
while [[ -z "$ICON_PATH" ]]; do
    echo "⚠️  No icon was provided or found inside the AppImage."
    read -rp "❓ Enter a path to an icon (.png/.svg), 's' to use the default icon, or leave blank to cancel: " ICON_ANSWER
    if [[ -z "$ICON_ANSWER" ]]; then
        echo "❌ Installation cancelled by user."
        rm -f "$TARGET_APPIMAGE"
        exit 1
    elif [[ "$ICON_ANSWER" == "s" ]]; then
        echo "ℹ️  Using the default system icon."
        break
    elif [[ -f "$ICON_ANSWER" ]]; then
        install_icon "$ICON_ANSWER"
        echo "✅ Using icon: $ICON_PATH"
    else
        echo "❌ No file found at '$ICON_ANSWER' — try again."
    fi
done

# --- Check for FUSE (type-2 AppImages need libfuse2 to mount themselves) ---
# If it's missing the app won't launch normally, so offer the runtime's
# built-in fallback that extracts-and-runs without FUSE.
EXEC_FLAG=""
if ! ldconfig -p 2>/dev/null | grep -q 'libfuse\.so\.2'; then
    echo
    echo "⚠️  libfuse2 (FUSE) was not found on this system."
    echo "    AppImages need it to launch normally — without it, clicking the"
    echo "    app in your menu/dock will silently do nothing."
    echo "    A fallback exists: '--appimage-extract-and-run' unpacks and runs"
    echo "    the app without FUSE (slightly slower startup, but it works)."
    echo "    Tip: 'sudo apt install libfuse2' is the faster long-term fix."
    read -rp "❓ Use the no-FUSE fallback so the app launches? [Y/n]: " USE_FALLBACK
    if [[ "$USE_FALLBACK" =~ ^[Nn]$ ]]; then
        echo "ℹ️  Not using the fallback. The app may not launch until you install libfuse2."
    else
        EXEC_FLAG="--appimage-extract-and-run "
        echo "✅ Using the no-FUSE fallback in the desktop launcher."
    fi
fi

# --- Resolve MIME types (detected defaults + any the user adds) ---
MIME_TYPES=""
if [[ -n "$DETECTED_MIME" ]]; then
    read -rp "❓ Use the MIME types the app declares ($DETECTED_MIME)? [Y/n]: " USE_MIME
    if [[ ! "$USE_MIME" =~ ^[Nn]$ ]]; then
        MIME_TYPES="$DETECTED_MIME"
    fi
else
    echo "ℹ️  The app does not declare any MIME types."
fi

read -rp "💬 Enter any additional MIME types this app should open (e.g. text/plain;application/pdf;), or leave blank: " EXTRA_MIME
if [[ -n "$EXTRA_MIME" ]]; then
    # join with a ';' if we already have detected types
    if [[ -n "$MIME_TYPES" && "${MIME_TYPES: -1}" != ";" ]]; then
        MIME_TYPES="${MIME_TYPES};"
    fi
    MIME_TYPES="${MIME_TYPES}${EXTRA_MIME}"
fi

# --- Create Desktop Entry ---
DESKTOP_FILE="$DESKTOP_DIR/${SAFE_NAME}.desktop"
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Name=${APP_NAME}
Exec=${TARGET_APPIMAGE} ${EXEC_FLAG}%f
Icon=${ICON_PATH:-application-x-executable}
Type=Application
Categories=Utility;
StartupNotify=true
Terminal=false
MimeType=${MIME_TYPES}
EOF

# Add StartupWMClass only if we detected one (empty value would break matching)
if [[ -n "$WM_CLASS" ]]; then
    echo "StartupWMClass=${WM_CLASS}" >> "$DESKTOP_FILE"
fi

chmod +x "$DESKTOP_FILE"
update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true

echo
echo "🎉 Done! '${APP_NAME}' is now installed and visible in your Applications menu."
if [[ -n "$MIME_TYPES" ]]; then
    echo "📂 It will appear as an 'Open With' option for: $MIME_TYPES"
else
    echo "ℹ️ You can later edit ${DESKTOP_FILE} to add MIME types."
fi
