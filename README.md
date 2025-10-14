 Two scrips for installing or uninstalling app image files on Ubuntu. Only tested with Ubuntu 22,04 jammy. Allows to option of custom icon file and opening specific filetypes. Written with ChatGPT. 


# AppImage Installer for Ubuntu / Linux
Usage:
```
./install-appimage.sh /path/to/AppImage AppName [/path/to/icon.(png|svg)]
```
Example:
```
./install-appimage.sh ~/Downloads/PrusaSlicer.AppImage PrusaSlicer ~/Downloads/prusa.svg
```

# AppImage Uninstaller for Ubuntu / Linux
Usage:
```
./uninstall-appimage.sh AppName
```

Example:
```
./uninstall-appimage.sh PrusaSlicer
```

