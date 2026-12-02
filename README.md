# TQQ Niri Rice

A lightweight, customizable Wayland desktop for Niri, inspired by *The Quintessential Quintuplets*. Built around Quickshell and Rust, with animated panels, wallpaper-driven colors and a compact interface designed with low-end laptops in mind.

**Niri · Quickshell / QML · Rust · GTK4 · Matugen · Dunst**

## Screenshots

<!-- Add real desktop screenshots here. Suggested paths:
screenshots/desktop.png
screenshots/control-center.png
screenshots/wallpaper-gallery.png
screenshots/launcher.png
screenshots/lockscreen.png
screenshots/window-switcher.png
-->

## Features

- **Native Quickshell bar** — island layout, workspaces, clock, launcher, system tray, optional CPU/RAM gauges and animated Matugen borders.
- **Volume & brightness** — compact animated sliders under the bar icons, without hover tooltips.
- **Control Center** — calendar, weather, media, system information, network and power controls, avatar and bar settings.
- **Application launcher** — animated search panel with real application icons.
- **Radial wallpaper gallery** — compact Rust/GTK4 gallery that rolls up from the bottom of the screen, with a larger selected preview and aspect-ratio-aware images.
- **Dynamic colors** — Matugen generates matching palettes when a wallpaper changes; awww/swww provides animated wallpaper transitions when available.
- **Radial Alt+Tab** — browse application icons in a ring and release Alt to switch windows.
- **Lock screen** — Quickshell session lock with PAM authentication, blurred wallpaper, profile avatar, weather and calendar.
- **Wi-Fi panel** — NetworkManager-powered network selection.
- **Terminal themes** — matching Kitty and Ghostty themes with optional native Niri Xray background blur.
- **Rust runtime core** — telemetry, keyboard layout events, bar settings and avatar helpers.
- **Fastfetch & Dunst** — compact system information and lightweight notifications.

The previous Waybar configuration remains available as a fallback. TQQ aims to keep resource usage low, but performance depends on your hardware and configuration.

## Installation

The project is developed primarily on Debian 13 (Trixie). Other distributions have dependency-installation recipes, but compatibility may vary.

```bash
git clone https://github.com/zadrotov7000/TQQ-Niri-rice.git
cd TQQ-Niri-rice
./install.sh
```

The installer checks dependencies and offers to install missing ones. It backs up affected configurations before making changes and does not uninstall system packages.

Use `./install.sh --install-deps` to explicitly install dependencies or `./install.sh --skip-deps` to skip dependency installation.

Core dependencies include Niri, Quickshell (with PAM and QtQuick.Effects), Matugen, Rust/Cargo, GTK4 and GTK4 Layer Shell, Dunst, NetworkManager, PipeWire/WirePlumber, brightnessctl and playerctl. See the [detailed setup guide](docs/legacy-setup.md#dependencies) for additional requirements.

## Keybindings

| Shortcut | Action |
| --- | --- |
| Super + Enter | Open Kitty or Ghostty |
| Super + B | Toggle wallpaper gallery |
| Super + D | Application launcher |
| Super + N | Wi-Fi panel |
| Super + Shift + Space | Control Center |
| Super + Alt + L | Lock screen |
| Alt + Tab | Radial window switcher |
| Super + 1–9 | Switch workspaces |
| Print | Screenshot selection |

These are the preferred shortcuts. The installer may choose alternatives for occupied bindings and preserves unrelated Niri settings.

## Updating

```bash
cd ~/TQQ-Niri-rice
git pull --ff-only
```

Run only the updater for the component you want to refresh:

| Component | Command |
| --- | --- |
| Quickshell bar and Rust core | `bash scripts/update-bar` |
| Wallpaper gallery | `bash scripts/update-wallpaper-gallery` |
| Lock screen and Control Center | `./scripts/update-lockscreen` |
| Kitty/Ghostty themes | `./scripts/setup-terminal-themes --all` |
| Native terminal blur | `bash scripts/apply-terminal-blur` |
| Optional window effects | `./scripts/apply-windowfx` |

Native terminal blur requires a compatible Niri build and blurs the wallpaper rather than other application windows.

For detailed migration commands, dependency troubleshooting and older configurations, see the [setup and migration reference](docs/legacy-setup.md).

## Project structure

| Directory | Purpose |
| --- | --- |
| `quickshell/` | Bar, panels, launcher, lock screen and switcher |
| `wallpaper-gallery/` | Native Rust/GTK4 wallpaper gallery |
| `config/` | Themes, Matugen templates, notifications and fallback Waybar |
| `scripts/` | Installation, updates and integration helpers |
| `wallpapers/` | Wallpaper collection |
| `docs/` | Setup and migration documentation |

## Contributing

Issues, suggestions and pull requests are welcome. If you report a bug, include your distribution, Niri version and relevant logs.

## Acknowledgements

Thanks to the Niri, Quickshell, Matugen, GTK, Dunst and wider Linux desktop communities. The project is inspired by *The Quintessential Quintuplets*; it is an unofficial fan project.
