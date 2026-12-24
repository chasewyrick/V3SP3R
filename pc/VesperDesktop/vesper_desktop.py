#!/usr/bin/env python3
"""Vesper Desktop - Flipper Zero open-source projects and apps hub."""

from __future__ import annotations

import os
import sys
import webbrowser
import tkinter as tk
from dataclasses import dataclass
from typing import List


@dataclass(frozen=True)
class Project:
    name: str
    repo: str
    url: str
    category: str
    tag: str
    description: str


PROJECTS: List[Project] = [
    # Firmware
    Project("Flipper Zero Firmware (official)", "flipperdevices/flipperzero-firmware",
            "https://github.com/flipperdevices/flipperzero-firmware", "Firmware", "Official firmware",
            "Stock firmware source, documentation and release notes. The stable starting point for official apps."),
    Project("Momentum Firmware", "Next-Flip/Momentum-Firmware",
            "https://github.com/Next-Flip/Momentum-Firmware", "Firmware", "Custom firmware",
            "Feature-rich custom firmware with extra apps and stability improvements. Check app compatibility before flashing."),
    Project("Unleashed Firmware", "DarkFlippers/unleashed-firmware",
            "https://github.com/DarkFlippers/unleashed-firmware", "Firmware", "Custom firmware",
            "Popular custom firmware focused on unlocked features and broader app support. Read its warnings first."),
    Project("RogueMaster Firmware", "RogueMaster/flipperzero-firmware-wPlugins",
            "https://github.com/RogueMaster/flipperzero-firmware-wPlugins", "Firmware", "Custom firmware",
            "Community firmware fork bundling many plugins and apps. Review release notes before updating."),
    # Apps & plugins
    Project("Flipper Application Catalog", "flipperdevices/flipper-application-catalog",
            "https://github.com/flipperdevices/flipper-application-catalog", "Apps & plugins", "App catalog",
            "Official catalog metadata for Flipper apps. Browse and install reviewed apps from Flipper Lab or the official mobile app."),
    Project("Awesome Flipper Zero", "djsime1/awesome-flipperzero",
            "https://github.com/djsime1/awesome-flipperzero", "Apps & plugins", "Curated directory",
            "Huge curated directory of Flipper Zero apps, firmware, guides, hardware modules and developer resources."),
    Project("UberGuidoZ / Flipper", "UberGuidoZ/Flipper",
            "https://github.com/UberGuidoZ/Flipper", "Apps & plugins", "Community collection",
            "Community-maintained collection of Flipper files, apps, guides and Wi-Fi DevBoard notes."),
    Project("all-the-plugins", "xMasterX/all-the-plugins",
            "https://github.com/xMasterX/all-the-plugins", "Apps & plugins", "App pack",
            "Large community pack of Flipper apps and plugins with builds for popular custom firmware."),
    Project("Good FAPs (official apps)", "flipperdevices/flipperzero-good-faps",
            "https://github.com/flipperdevices/flipperzero-good-faps", "Apps & plugins", "Official apps",
            "Official quality Flipper applications maintained by the Flipper team and contributors."),
    Project("Flipper IRDB", "Lucaslhm/Flipper-IRDB",
            "https://github.com/Lucaslhm/Flipper-IRDB", "Apps & plugins", "IR library",
            "Community library of infrared remote files (.ir) for TVs, air conditioners, soundbars and more."),
    # Wi-Fi & ESP32
    Project("ESP32 Marauder", "justcallmekoko/ESP32Marauder",
            "https://github.com/justcallmekoko/ESP32Marauder", "Wi-Fi & ESP32", "ESP32 firmware",
            "Open-source Wi-Fi and BLE testing firmware for ESP32 boards including the Flipper Wi-Fi Dev Board. Flash the board separately; authorized testing only."),
    Project("WiFi Marauder companion app", "0xchocolate/flipperzero-wifi-marauder",
            "https://github.com/0xchocolate/flipperzero-wifi-marauder", "Wi-Fi & ESP32", "Flipper FAP",
            "Flipper-side companion app (FAP) that sends commands to a Marauder-flashed dev board over GPIO UART."),
    Project("Bruce firmware", "BruceDevices/firmware",
            "https://github.com/BruceDevices/firmware", "Wi-Fi & ESP32", "ESP32 firmware",
            "Multi-purpose ESP32 firmware with Wi-Fi, BLE and Sub-GHz features for several Flipper-compatible boards."),
    Project("Wifite2", "derv82/wifite2",
            "https://github.com/derv82/wifite2", "Wi-Fi & ESP32", "Linux desktop tool",
            "Automated Wi-Fi auditing tool for Linux used for authorized penetration tests. Needs a monitor-mode adapter; does not run on Flipper Zero."),
    Project("Aircrack-ng", "aircrack-ng/aircrack-ng",
            "https://github.com/aircrack-ng/aircrack-ng", "Wi-Fi & ESP32", "Desktop toolkit",
            "Suite for 802.11 capture, injection testing and audit workflows on desktop operating systems with monitor-mode hardware."),
    Project("hcxtools / hcxdumptool", "ZerBea/hcxtools",
            "https://github.com/ZerBea/hcxtools", "Wi-Fi & ESP32", "Capture analysis",
            "Utilities for converting and analyzing captured WPA/WPA2 material during authorized audits. Desktop only."),
    Project("Kismet", "kismetwireless/kismet",
            "https://github.com/kismetwireless/kismet", "Wi-Fi & ESP32", "Passive survey",
            "Passive wireless network detector, sniffer and intrusion-detection system for authorized site surveys."),
    Project("Bettercap", "bettercap/bettercap",
            "https://github.com/bettercap/bettercap", "Wi-Fi & ESP32", "Network testing",
            "Swiss-army network reconnaissance and MITM testing toolkit for your own lab environments."),
    Project("Airgeddon", "v1s1t0r1sh3r3/airgeddon",
            "https://github.com/v1s1t0r1sh3r3/airgeddon", "Wi-Fi & ESP32", "Linux auditing framework",
            "Bash multi-use Wi-Fi auditing framework for Linux aimed at authorized tests and training labs."),
    # Dev tools
    Project("ufbt - Micro Flipper Build Tool", "flipperdevices/flipperzero-ufbt",
            "https://github.com/flipperdevices/flipperzero-ufbt", "Dev tools", "Developer tool",
            "Command-line tool for building, linting and installing Flipper Zero applications from source."),
    Project("Flipper Zero Tutorials", "jamisonderek/flipper-zero-tutorials",
            "https://github.com/jamisonderek/flipper-zero-tutorials", "Dev tools", "Learn to build",
            "Community tutorials, example apps and wiki pages for learning Flipper Zero development."),
    Project("Flipper Plugin Tutorial", "DroomOne/Flipper-Plugin-Tutorial",
            "https://github.com/DroomOne/Flipper-Plugin-Tutorial", "Dev tools", "Developer starter",
            "Step-by-step starter project for writing and building your first Flipper Zero plugin."),
    Project("FlipperHero for iOS", "flipper-hero/ios-app",
            "https://github.com/flipper-hero/ios-app", "Dev tools", "BLE transport",
            "MIT-licensed iPhone agent with a hardware-tested BLE/RPC transport - the Bluetooth layer Vesper uses."),
    # Companion apps
    Project("qFlipper", "flipperdevices/qFlipper",
            "https://github.com/flipperdevices/qFlipper", "Companion apps", "Desktop app",
            "Official desktop application for Flipper firmware updates, file management and backups over USB."),
    Project("Flipper iOS App (official)", "flipperdevices/Flipper-iOS-App",
            "https://github.com/flipperdevices/Flipper-iOS-App", "Companion apps", "Reference app",
            "Official open-source iOS companion app - a useful reference for BLE pairing and file transfer."),
    Project("Flipper Android App (official)", "flipperdevices/Flipper-Android-App",
            "https://github.com/flipperdevices/Flipper-Android-App", "Companion apps", "Reference app",
            "Official Android companion app source; reference for BLE protocols and device flows."),
]

CATEGORIES = ["All", "Firmware", "Apps & plugins", "Wi-Fi & ESP32", "Dev tools", "Companion apps"]

# Palette
BG = "#0F0D0B"
CARD = "#1B1815"
CARD_ALT = "#221E1A"
STROKE = "#342C25"
ACCENT = "#FF7A1A"
ACCENT_DEEP = "#D9540A"
ACCENT_SOFT = "#3A2414"
TEXT = "#FFF8F1"
MUTED = "#B9A99B"
DANGER = "#E0594F"

QUICK_LINKS = [
    ("Flipper Lab apps", "https://lab.flipper.net/apps"),
    ("qFlipper releases", "https://github.com/flipperdevices/qFlipper/releases"),
    ("Flipper docs", "https://docs.flipper.net/zero"),
    ("OpenRouter keys", "https://openrouter.ai/keys"),
]


class VesperDesktop(tk.Tk):
    def __init__(self) -> None:
        super().__init__()
        self.title("Vesper Desktop - Flipper Zero Open-Source Hub")
        self.geometry("1120x780")
        self.minsize(900, 640)
        self.configure(bg=BG)
        try:
            base = getattr(sys, "_MEIPASS", os.path.dirname(os.path.abspath(__file__)))
            icon = os.path.join(base, "app.ico")
            if os.path.exists(icon):
                self.iconbitmap(icon)
        except Exception:
            pass

        self.category = "All"
        self.query = tk.StringVar()
        self.query.trace_add("write", lambda *_: self.refresh())
        self.category_buttons = {}

        self._build_header()
        self._build_controls()
        self._build_list()
        self._build_footer()
        self.refresh()

    def _build_header(self) -> None:
        header = tk.Frame(self, bg=BG)
        header.pack(fill="x", padx=28, pady=(22, 8))
        tk.Label(header, text="VESPER", font=("Segoe UI", 26, "bold"), fg=ACCENT, bg=BG).pack(side="left")
        titles = tk.Frame(header, bg=BG)
        titles.pack(side="left", padx=(14, 0), pady=(8, 0))
        tk.Label(titles, text="Flipper Zero Community Hub", font=("Segoe UI", 13, "bold"),
                 fg=TEXT, bg=BG).pack(anchor="w")
        tk.Label(titles, text="Open-source firmware, apps, plugins, signal libraries and tools", font=("Segoe UI", 10),
                 fg=MUTED, bg=BG).pack(anchor="w")

    def _build_controls(self) -> None:
        controls = tk.Frame(self, bg=BG)
        controls.pack(fill="x", padx=28, pady=(8, 4))

        search_frame = tk.Frame(controls, bg=CARD, highlightbackground=STROKE, highlightthickness=1)
        search_frame.pack(side="left", fill="x", expand=True, ipady=4)
        tk.Label(search_frame, text="Search", font=("Segoe UI", 9, "bold"), fg=ACCENT, bg=CARD).pack(side="left", padx=(12, 8))
        entry = tk.Entry(search_frame, textvariable=self.query, font=("Segoe UI", 11), fg=TEXT, bg=CARD,
                         insertbackground=ACCENT, relief="flat", bd=0)
        entry.pack(side="left", fill="x", expand=True, padx=(0, 12))
        self.search_entry = entry

        cats = tk.Frame(self, bg=BG)
        cats.pack(fill="x", padx=28, pady=(8, 6))
        for name in CATEGORIES:
            b = tk.Button(cats, text=name, font=("Segoe UI", 9, "bold"), relief="flat", bd=0,
                          padx=12, pady=7, cursor="hand2",
                          command=lambda n=name: self.set_category(n))
            b.pack(side="left", padx=(0, 8))
            self.category_buttons[name] = b

        self.count_label = tk.Label(cats, text="", font=("Segoe UI", 9), fg=MUTED, bg=BG)
        self.count_label.pack(side="right")

    def _build_list(self) -> None:
        outer = tk.Frame(self, bg=BG)
        outer.pack(fill="both", expand=True, padx=28, pady=(2, 6))

        self.canvas = tk.Canvas(outer, bg=BG, highlightthickness=0, bd=0)
        scrollbar = tk.Scrollbar(outer, orient="vertical", command=self.canvas.yview)
        self.canvas.configure(yscrollcommand=scrollbar.set)
        scrollbar.pack(side="right", fill="y")
        self.canvas.pack(side="left", fill="both", expand=True)

        self.list_frame = tk.Frame(self.canvas, bg=BG)
        self.window_id = self.canvas.create_window((0, 0), window=self.list_frame, anchor="nw")
        self.list_frame.bind("<Configure>", lambda e: self.canvas.configure(scrollregion=self.canvas.bbox("all")))
        self.canvas.bind("<Configure>", lambda e: self.canvas.itemconfigure(self.window_id, width=e.width))
        self.canvas.bind_all("<MouseWheel>", self._on_mousewheel)

    def _build_footer(self) -> None:
        footer = tk.Frame(self, bg=CARD, highlightbackground=STROKE, highlightthickness=1)
        footer.pack(fill="x", padx=28, pady=(2, 18))
        left = tk.Frame(footer, bg=CARD)
        left.pack(side="left", padx=14, pady=10)
        tk.Label(left, text="Use only on devices and networks you own or have explicit written authorization to test.",
                 font=("Segoe UI", 9), fg=MUTED, bg=CARD).pack(anchor="w")
        tk.Label(left, text="Third-party firmware and apps are not audited by Vesper. Review source before flashing.",
                 font=("Segoe UI", 8), fg=MUTED, bg=CARD).pack(anchor="w")
        right = tk.Frame(footer, bg=CARD)
        right.pack(side="right", padx=10, pady=8)
        for label, url in QUICK_LINKS:
            tk.Button(right, text=label, font=("Segoe UI", 9, "bold"), fg=ACCENT, bg=CARD_ALT,
                      activebackground=ACCENT, activeforeground="#0F0D0B", relief="flat", bd=0,
                      padx=10, pady=6, cursor="hand2",
                      command=lambda u=url: webbrowser.open(u)).pack(side="left", padx=3)

    def _on_mousewheel(self, event) -> None:
        try:
            self.canvas.yview_scroll(int(-1 * (event.delta / 120)), "units")
        except Exception:
            pass

    def set_category(self, name: str) -> None:
        self.category = name
        self.canvas.yview_moveto(0)
        self.refresh()

    def refresh(self) -> None:
        for child in self.list_frame.winfo_children():
            child.destroy()

        for name, button in self.category_buttons.items():
            active = name == self.category
            button.configure(bg=ACCENT if active else CARD_ALT, fg="#0F0D0B" if active else TEXT,
                             activebackground=ACCENT, activeforeground="#0F0D0B")

        q = self.query.get().strip().lower()
        items = []
        for p in PROJECTS:
            if self.category != "All" and p.category != self.category:
                continue
            haystack = f"{p.name} {p.repo} {p.tag} {p.description} {p.category}".lower()
            if q and q not in haystack:
                continue
            items.append(p)

        count = len(items)
        self.count_label.configure(text=f"{count} project{'s' if count != 1 else ''}")

        if not items:
            empty = tk.Frame(self.list_frame, bg=BG)
            empty.pack(fill="x", pady=50)
            tk.Label(empty, text="No projects match your search.", font=("Segoe UI", 12, "bold"),
                     fg=TEXT, bg=BG).pack()
            tk.Label(empty, text="Try another keyword or category.", font=("Segoe UI", 10),
                     fg=MUTED, bg=BG).pack(pady=(4, 0))
            return

        for index, project in enumerate(items):
            self._render_card(project, alternate=(index % 2 == 1))

    def _render_card(self, p: Project, alternate: bool) -> None:
        card_bg = CARD_ALT if alternate else CARD
        card = tk.Frame(self.list_frame, bg=card_bg, highlightbackground=STROKE, highlightthickness=1)
        card.pack(fill="x", pady=5)

        body = tk.Frame(card, bg=card_bg)
        body.pack(fill="x", padx=16, pady=12)

        top = tk.Frame(body, bg=card_bg)
        top.pack(fill="x")
        tk.Label(top, text=p.name, font=("Segoe UI", 12, "bold"), fg=TEXT, bg=card_bg).pack(side="left")
        tk.Label(top, text="  " + p.tag, font=("Segoe UI", 8, "bold"), fg=ACCENT, bg=ACCENT_SOFT,
                 padx=8, pady=2).pack(side="left", padx=(8, 0))
        tk.Label(top, text=p.category, font=("Segoe UI", 8), fg=MUTED, bg=card_bg).pack(side="right")

        tk.Label(body, text=p.repo, font=("Consolas", 9), fg=MUTED, bg=card_bg, anchor="w").pack(fill="x", pady=(4, 3))
        tk.Label(body, text=p.description, font=("Segoe UI", 10), fg=TEXT, bg=card_bg,
                 wraplength=900, justify="left", anchor="w").pack(fill="x")

        actions = tk.Frame(body, bg=card_bg)
        actions.pack(fill="x", pady=(10, 0))
        tk.Button(actions, text="Open on GitHub", font=("Segoe UI", 9, "bold"), fg="#0F0D0B", bg=ACCENT,
                  activebackground="#FFB36B", activeforeground="#0F0D0B", relief="flat", bd=0,
                  padx=14, pady=6, cursor="hand2",
                  command=lambda u=p.url: webbrowser.open(u)).pack(side="left")
        tk.Button(actions, text="Copy URL", font=("Segoe UI", 9, "bold"), fg=TEXT, bg=BG,
                  activebackground=STROKE, activeforeground=TEXT, relief="flat", bd=0,
                  padx=12, pady=6, cursor="hand2",
                  command=lambda u=p.url: self.copy_url(u)).pack(side="left", padx=(8, 0))

    def copy_url(self, url: str) -> None:
        self.clipboard_clear()
        self.clipboard_append(url)
        self.update_idletasks()


def main() -> None:
    try:
        if sys.platform == "win32":
            import ctypes
            ctypes.windll.shcore.SetProcessDpiAwareness(1)
    except Exception:
        pass
    app = VesperDesktop()
    app.mainloop()


if __name__ == "__main__":
    main()
