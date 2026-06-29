Two scripts for installing or uninstalling AppImage files on Ubuntu. Only tested with Ubuntu 22.04 jammy. Supports a custom icon file and registering the app to open specific filetypes. Originally written with ChatGPT.


# AppImage Installer for Ubuntu / Linux

Installs an AppImage into `~/.local/bin`, creates a desktop entry in
`~/.local/share/applications`, and adds it to your Applications menu.

`AppName` and the icon are **optional**. If you omit them, the script reads
them from the `.desktop` file embedded inside the AppImage. If neither can be
found, the script warns you and lets you type one in or cancel.

Usage:
```
./install-appimage.sh /path/to/AppImage [AppName] [/path/to/icon.(png|svg)]
```
Examples:
```
# Auto-detect name and icon from inside the AppImage
./install-appimage.sh ~/Downloads/PrusaSlicer.AppImage

# Provide an explicit name and a custom icon
./install-appimage.sh ~/Downloads/PrusaSlicer.AppImage PrusaSlicer ~/Downloads/prusa.svg
```

During install you'll also be prompted for any MIME types the app should open
(e.g. `text/plain;application/pdf;`), so it shows up as an "Open With" option.

### Icon detection
When no custom icon is given, the script looks inside the AppImage in this order:
1. The icon named in the embedded `.desktop` file's `Icon=` entry
2. The top-level `.DirIcon`
3. The first `.png` or `.svg` it can find

If nothing is found, it warns you and lets you supply an icon path, fall back
to the default system icon, or cancel.

### A note on names with spaces
Spaces in the app name are converted to underscores for the installed
filenames (e.g. `Image Editor` → `Image_Editor.AppImage`). The original name
is still shown in the Applications menu.

# AppImage Uninstaller for Ubuntu / Linux

Removes the installed AppImage, its icon, and its desktop entry.

Usage:
```
./uninstall-appimage.sh AppName
```

Example:
```
./uninstall-appimage.sh PrusaSlicer
```

The uninstaller applies the same name sanitization as the installer, so a name
with spaces can be passed either way (`"Image Editor"` or `Image_Editor`).
