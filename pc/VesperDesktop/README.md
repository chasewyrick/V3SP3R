# Vesper Desktop (PC)

A lightweight Windows companion app that curates open-source Flipper Zero projects and apps from GitHub.

## Features

- **26 verified open-source projects** across firmware, apps & plugins, Wi-Fi & ESP32, developer tools and companion apps
- **Live search** across names, repos, tags and descriptions
- **Category filters** (All, Firmware, Apps & plugins, Wi-Fi & ESP32, Dev tools, Companion apps)
- **One-click Open on GitHub** and **Copy URL**
- **Quick links** to Flipper Lab, qFlipper releases, Flipper docs and OpenRouter keys
- Orange/dark Vesper theme, no internet needed to browse the catalog (only to open links)

Wi-Fi tools such as Wifite2, Aircrack-ng, Kismet, Bettercap, hcxtools and Airgeddon need a
desktop/Linux environment with a monitor-mode adapter; they do not run on Flipper Zero itself.
Flipper Wi-Fi features need an ESP32 board (such as the Wi-Fi Developer Board) flashed separately.
Use only on devices and networks you own or have explicit written authorization to test.

## Run from source

Requires Python 3.10+ with Tkinter (included with the standard Windows Python installer).

```powershell
python pc\VesperDesktop\vesper_desktop.py
```

## Build the standalone .exe

```powershell
python -m pip install pyinstaller pillow
python -c "from PIL import Image; Image.open(r'ios/Vesper/Vesper/Assets.xcassets/AppIcon.appiconset/AppIcon.png').save(r'pc/VesperDesktop/app.ico', sizes=[(16,16),(32,32),(48,48),(64,64),(128,128),(256,256)])"
cd pc\VesperDesktop
python -m PyInstaller --noconfirm --clean --onefile --windowed --name VesperDesktop --icon app.ico --add-data "app.ico;." vesper_desktop.py
```

Output: `pc\VesperDesktop\dist\VesperDesktop.exe`.

## Notes

- The catalog is a curated static list of public GitHub repositories. It does not download or execute code.
- Third-party firmware/apps are not audited by Vesper; review source and firmware compatibility before flashing.
- Inspired by the V3SP3R project; orange Vesper theme.
