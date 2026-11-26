# Crestline

**Reach the crest.** A macOS-inspired Linux desktop built on Fedora Atomic (KDE Plasma) with [BlueBuild](https://blue-build.org).

![Crestline desktop: a clear menu bar, a Files window with traffic-light buttons, the mountain-lake wallpaper and the dock](docs/screenshots/desktop.jpg)

| | |
|---|---|
| ![Dark mode with the night wallpaper and a notification banner](docs/screenshots/dark-mode.jpg) | ![Crestline Search, opened with Cmd+Space](docs/screenshots/search.jpg) |
| **Dark mode**: windows, menu bar, dock, wallpaper and banners switch together | **Search** on Cmd+Space, backed by KRunner |
| ![App Grid with plain app names](docs/screenshots/launchpad.jpg) | ![Quick Settings with Do Not Disturb, Dark Mode, Glass, Display and Sound](docs/screenshots/control-center.jpg) |
| **App Grid** with plain app names and a Utilities folder | **Quick Settings** from the menu bar |
| ![A translucent glass right-click menu](docs/screenshots/glass-menu.jpg) | ![The Crestline menu: About This Computer, System Settings, Sleep, Restart, Shut Down](docs/screenshots/crestline-menu.jpg) |
| **Crestline Glass** menus, dock and popups | **The Crestline menu** at the top left |
| ![The Shut Down alert over a blurred desktop](docs/screenshots/alert.jpg) | ![About This Computer window](docs/screenshots/about.jpg) |
| **Shut Down, Restart and Log Out** ask with a small alert | **About This Computer** |

![The five Crestline wallpapers: day, night, Dusk, Glacier and Graphite](docs/screenshots/wallpapers.jpg)

## Features

- A clear menu bar along the top, as in macOS Tahoe: the focused app's name and menus, status icons and the clock
  straight over the wallpaper (it turns solid while a window is maximised, so it stays readable)
- **Quick Settings** in the menu bar: Wi-Fi, Bluetooth, Do Not Disturb and Dark Mode tiles, the glass style,
  and display and sound sliders, grouped on platters with macOS-style pill sliders (anything the machine
  lacks is hidden)
- **Crestline menu** behind the logo, like the Apple menu: About This Computer, System Settings, Software,
  Force Quit, Sleep, Restart, Shut Down, Lock Screen, Log Out
- **Crestline Dock**: magnifying dock with running dots, launch bounce, tooltips, separator and Trash;
  right-click for New Window, Keep in Dock / Remove from Dock and Quit; drag icons to rearrange (saved);
  a pinned app keeps its place; right-click the Trash to open or empty it (a macOS-style alert that defaults to Cancel)
- Crestline Glass on the dock, menus (including every app's right-click menus) and popups, in two looks: **Glossy** (clear, refractive, bright rims;
  the default) and **Frosted** (soft, heavily blurred). Switch in the Crestline menu or with `crestline-glass`
- Mac-style windows drawn by Klassy: red/yellow/green traffic lights on the left (symbols on hover, grey when
  the window is inactive), 14px rounded corners, a title bar that matches the app, soft deep shadows; Inter font;
  titles name the document or place, not the app ("Home", not "Home — Dolphin"), and an app with nothing open
  shows its plain name ("Document Viewer", not "Okular")
- Files like Finder: an icon-only toolbar with no hamburger menu (the menus are in the menu bar), a sidebar wide
  enough for its names with Places inset from its edges, a full-width status bar with the item count and the free
  space in words, tabs that show their close button only under the pointer, and no outline around the "current"
  item (the selection shows where you are)
- Terminal like macOS Terminal: no toolbar, a padded light page (dark in Dark Mode, open windows included), JetBrains Mono
- **About This Computer** in the Crestline menu, like About This Mac: the computer's name, processor, memory,
  graphics, storage and Crestline version, with More Info… for the rest
- Plain app names, as on macOS: Files, Terminal, Software, Calculator, Screenshot... (old names still work in search)
- Image Viewer, Document Viewer and Calculator built in (Fedora Kinoite leaves them to Flatpaks), so pictures,
  PDFs and sums work out of the box, in the same style as everything else
- **Crestline App Grid**: full-screen app grid over the frosted desktop, with search and pages (dock button or Cmd+A);
  system and developer tools live in a Utilities folder, and search finds them too
- **Crestline Search** on Cmd+Space, like Spotlight: a glass bar with large type; results (apps, files, settings,
  sums, unit conversions...) come from KRunner's plugins. It stays running in the background, so it opens
  instantly; Cmd+Space again, Escape or a click outside hides it. The magnifier in the menu bar opens it too
- Overview on Meta+W (top-left hot corner configured, untested on hardware); windows are captioned
  by title alone there too
- The clock's calendar marks today with a filled blue circle, like macOS's
- Cmd+Tab app switcher like macOS's: one large icon per app in a row on glass, with the app's name
- Mac-style shortcuts (Cmd = the Meta/Windows key): Cmd+Q quit, Cmd+M minimise, Cmd+Tab switch,
  Cmd+Shift+3 / 4 / 5 screenshots
- Crestline wallpaper on the login and lock screens, and a Crestline loading splash after login
- Firefox uses the system title bar, so it has the same traffic-light buttons as every other window
- A Finder-like Files sidebar (your folders, Trash, devices) and a status area with only the items a Mac shows
- Notification banners like macOS's: the app's icon at the leading edge, the title and text beside it
- Shut Down, Restart and Log Out ask with a macOS-style alert (a small card over the blurred desktop);
  the lock screen's password field is a translucent pill with a round unlock button
- No update icon in the menu bar: the system stages OS updates and updates Flatpak apps by itself
  (Software > Updates lists anything pending)
- Light and dark appearance (Crestline / Crestline Dark global themes, paired for automatic switching)
- Crestline wallpapers, a mountain lake by day and by night, that switch with light and dark mode, plus
  Dusk, Glacier and Graphite scenes in the wallpaper picker; boot splash, accent colour and app icons
- Updates can be rolled back, like macOS updates

## Brand

| | |
|---|---|
| Name | Crestline (never "Crestline OS" in the logo, only in prose) |
| Tagline | Reach the crest. |
| Accent | `#5B8CFF` → `#A45BFF` gradient; `#5B8CFF` alone as the UI accent |
| Night | `#070B1D` (boot splash) |
| Font | Inter (UI), JetBrains Mono (code) |
| Logo | Two peaks on a gradient rounded square, `files/system/usr/share/pixmaps/crestline-logo.svg` |
| App icons | macOS 26's tile: a rounded square filling the icon with continuous corners, gradient and soft top sheen, white glyph (`files/system/usr/share/icons/Crestline/`), with darker gradients in Dark Mode (`Crestline-Dark`); other apps get their own art on a white Crestline tile of the same shape |
| Folders | Blue-to-violet folder with a white glyph per kind; glass Trash |
| Release codenames | Mountain peaks: 1.0 Everest, 1.1 K2, 2.0 Kangchenjunga… |

Brand sources (SVG) are in `files/system/usr/share/crestline/branding/`. PNGs are rendered at build time.

## Layout

| Path | Purpose |
|---|---|
| `recipes/recipe.yml` | What goes into the image |
| `docs/DESIGN.md`, `docs/KIT-AUDIT.md` | The spacing, size and colour spec every surface is checked against, and the audit against the macOS 27 UI kit it comes from (the kit itself is Apple's and isn't in the repo) |
| `files/system/` | Copied onto `/` in the image: KDE defaults, global theme, wallpapers, boot splash, icons, dock source |
| `files/system/usr/src/crestline-dock/` | Crestline Dock source (Qt Quick + LayerShellQt + KDE's task manager) |
| `files/system/usr/src/crestline-launchpad/` | Crestline App Grid source (Qt Quick + LayerShellQt + KService/KIO) |
| `files/system/usr/src/crestline-spotlight/` | Crestline Search source (Qt Quick + LayerShellQt + KRunner's results model) |
| `files/system/usr/src/crestline-about/` | About This Computer: the computer's name, processor, memory, graphics, storage and version |
| `files/scripts/build-glass.sh` | Builds the glass KWin effect against the image's exact KWin version |
| `files/system/usr/bin/crestline-glass` | Switches the glass between `glossy` and `frosted` for the current user |
| `files/system/usr/bin/crestline-control` | Quick Settings backend: status and on/off/level commands (also handy in a terminal) |
| `files/scripts/build-apps.sh` | Builds Crestline Dock, App Grid, Search and About This Computer |
| `files/scripts/install-themes.sh` | Installs WhiteSur's Plasma style and colours (not its icons, wallpapers, window decorations or global themes) and makes Crestline's Plasma styles from them, with a clear menu bar |
| `files/scripts/rename-apps.sh` | Gives everyday apps plain names ("Files", not "Dolphin"); the old name stays a search keyword |
| `files/system/etc/xdg/dolphinrc` | Files' defaults: the full-width status bar without the zoom slider, no selection-toggle square on hover |
| `files/system/usr/share/kxmlgui5/` | Toolbars for Files, Document Viewer, Image Viewer and Archive Manager without the hamburger menu, and Terminal without toolbars (copies of each app's 26.08 toolbar file with that one change; an update that bumps a file's version brings the app's own back until the copy is refreshed) |
| `files/scripts/build-klassy.sh` | Builds Klassy, the window decoration; its Crestline settings are in `files/system/etc/xdg/klassy/klassyrc` (made from `dev/klassy/Crestline.klpw`) |
| `files/scripts/install-session-screens.sh`, `install-calendar.sh`, `install-mission-control.sh` | Patch Plasma's and KWin's QML for the Shut Down / Restart / Log Out alert, the lock screen's password field, the calendar's today circle and Overview's window titles; each keeps KDE's if the upstream file has changed |
| `files/scripts/build-notifications.sh` | Rebuilds Plasma's notifications applet with Crestline's banner (`files/system/usr/share/crestline/notifications/DelegatePopup.qml`); keeps KDE's if Plasma's file has changed |
| `files/system/usr/libexec/crestline/generate-app-tiles.py` | Puts every app's own icon on a Crestline tile: built-in apps at build time, Flatpak apps via `crestline-app-tiles.path` whenever they're installed or removed |
| `dev/branding/make_wallpapers.py` | Generates the wallpaper SVGs (seeded, so it's reproducible); rerun after editing |
| `dev/icons/` | Sources for the hand-designed app, folder and Trash icons; rerun after editing |
| `files/scripts/render-branding.sh` | Renders wallpaper and boot-splash PNGs from the SVG sources |
| `files/scripts/set-os-release.sh` | Shows "Crestline" as the system name |
| `scripts/try-on-fedora.sh` | Applies everything to an ordinary Fedora KDE install |
| `dev/vm/` | Scripted Fedora test VM for Apple Silicon Macs (see below) |
| `.github/workflows/build.yml` | Builds the image and publishes it to `ghcr.io/<you>/crestline` |

## 1. Iterate in the dev VM (Apple Silicon Mac)

Needs `brew install qemu`. The VM lives in `~/VMs/crestline-dev` (user `crest`, password `crestline`).
It's a plain Fedora KDE install with Crestline applied on top, not the image itself, so its app set differs
(Kinoite leaves some apps to Flatpaks); the build log's `==>` lines show what the image actually did.

| Command | What it does |
|---|---|
| `dev/vm/create.sh` | One-time unattended Fedora KDE install (20–40 min) |
| `dev/vm/run.sh` | Boots the VM in the background; watch it at `vnc://localhost:5901` |
| `dev/vm/apply.sh` | Copies the repo in, applies Crestline, logs out and back in with fresh settings |
| `dev/vm/screenshot.sh out.png` | Saves the VM's screen |
| `dev/vm/launch.sh dolphin` | Starts an app in the VM's desktop |
| `dev/vm/click.sh X Y [move]` | Moves the pointer (and clicks) at screen pixel X,Y |
| `dev/vm/key.sh esc`, `dev/vm/key.sh --type "ls"` | Presses keys or types text in the VM (QEMU key names: `ret`, `meta_l-q`...) |
| `dev/vm/stop.sh` | Shuts the VM down |

`apply.sh` takes `SKIP_GLASS=1` / `SKIP_APPS=1` to skip recompiling the glass effect / dock and App Grid, and `SKIP_SYSTEM=1` to only re-login.
The VM has no GPU, so glass renders slowly in software and KWin turns animations such as the genie effect off;
judge those on real hardware. The VM's virtual mouse can open menus but not pick items in them; use the
keyboard instead (QEMU monitor `sendkey down` / `sendkey ret`).

## 2. Build the real image

1. Push this repo to GitHub.
2. Create a signing key: `brew install cosign && cosign generate-key-pair` (leave the password empty).
   Commit `cosign.pub` to the repo root. Add the contents of `cosign.key` as a repo secret called `SIGNING_SECRET`, and **never commit `cosign.key`**.
3. The **build-crestline** action runs on every push and publishes `ghcr.io/<you>/crestline:latest` (x86-64, on Universal Blue's Kinoite) and `ghcr.io/<you>/crestline-arm64:latest` (64-bit Arm, on Fedora's Kinoite, built natively on GitHub's Arm runner). Both come from the same module list, `recipes/modules.yml`.

## 3. Switch a Fedora Atomic machine to Crestline

```bash
sudo bootc switch ghcr.io/<you>/crestline:latest
systemctl reboot
```

On a 64-bit Arm machine the image is `ghcr.io/<you>/crestline-arm64:latest`; a Snapdragon X laptop
(Samsung Galaxy Book4 Edge 15) needs the device tree and firmware steps in `docs/SNAPDRAGON.md`.

An installable ISO comes later, generated with `bluebuild generate-iso`.

## Known gaps

- The 64-bit Arm image (`crestline-arm64`) builds on Fedora's own Kinoite, without Universal Blue's codecs, and has not yet booted on real hardware; the Snapdragon X laptop route in `docs/SNAPDRAGON.md` is untested.
- Flatpak apps installed per user (`flatpak install --user`) don't get tiles yet; system-wide installs (Discover's default) do.
- The login screen is still KDE's: its QML is compiled into Plasma Login Manager's greeter, unlike the lock screen's.
- The hamburger-free toolbars and Terminal's missing toolbar are copies of each app's 26.08 toolbar file; an app
  update that bumps the file's version brings the app's own back until the copy is refreshed (the build still passes).

## Legal

Don't ship Apple fonts, icons, wallpapers, logos or names. Crestline uses only WhiteSur's GPL-licensed Plasma style and colours, not its icons (many of which copy Apple's designs). App icons are Crestline's own, on top of KDE's Breeze icons; other apps keep their own artwork on a Crestline tile. Apple's app and feature names aren't used either (Files, not Finder; App Grid, not Launchpad); comments that say "like macOS" or "Spotlight-style" only describe the design reference. Before a public launch, clear the name in the USPTO, WIPO and local trademark registries (Class 9).

## Licence

Crestline is licensed under the [GNU General Public License v3.0 or later](LICENSE) (`GPL-3.0-or-later`).
Files with their own SPDX header keep that licence: the QML adapted from KDE Plasma and KWin
(`files/system/usr/share/crestline/logout/`, `files/system/usr/share/crestline/notifications/`,
`files/system/usr/share/kwin/tabbox/crestline/`) is GPL-2.0-or-later or GPL-2.0/3.0 and is distributed here under
GPL-3.0. The wallpapers are CC-BY-SA-4.0 (see each `metadata.json`). The Snapdragon device-tree blobs in
`files/system/usr/share/crestline/snapdragon/` are compiled from the BSD-3-Clause source in
`dev/snapdragon/0001-arm64-dts-qcom-Add-the-Samsung-Galaxy-Book4-Edge-15.patch` (Copyright (c) 2023 Qualcomm
Innovation Center, Inc. and the patch's authors), whose notice applies to them.
