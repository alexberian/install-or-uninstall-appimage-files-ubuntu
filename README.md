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

### MIME types ("Open With" support)
The installer reads the `MimeType=` field from the embedded `.desktop` file so
the app shows up as an "Open With" option for those filetypes. It then:
- If the app declares MIME types → asks whether to use them as defaults
  (**defaults to yes**).
- Always asks if you want to add any *additional* MIME types
  (e.g. `text/plain;application/pdf;`), which are appended to the defaults.

If the app declares none, you can still add your own at the prompt.

### Window grouping (correct dock/menu icon)
The installer copies the `StartupWMClass=` value from the embedded `.desktop`
file into the launcher. This lets the desktop match the running window to the
launcher, so it reuses the right icon instead of showing a second, generic
icon for the running app. (Apps that don't declare one are simply left as-is.)

### Icon detection
When no custom icon is given, the script looks inside the AppImage in this order:
1. The icon named in the embedded `.desktop` file's `Icon=` entry
2. The top-level `.DirIcon`
3. The first `.png` or `.svg` it can find

If nothing is found, it warns you and lets you supply an icon path, fall back
to the default system icon, or cancel.

### FUSE check (so the app actually launches)
Most AppImages need **FUSE 2 (`libfuse2`)** to run. Ubuntu 22.04 doesn't ship
it by default, and without it the app fails *silently* when clicked from the
menu or dock.

The installer checks whether `libfuse2` is present:
- **Present** → a normal launcher is written (fastest startup).
- **Missing** → it warns you and asks whether to use the built-in
  `--appimage-extract-and-run` fallback, which unpacks and runs the app without
  FUSE. This prompt **defaults to yes**, so pressing Enter keeps the app
  working. (Startup is slightly slower, since it extracts on each launch.)

For the best experience you can install FUSE 2 once and it benefits every
AppImage:
```
sudo apt install libfuse2
```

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
