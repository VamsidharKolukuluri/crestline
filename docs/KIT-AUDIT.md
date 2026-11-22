# Crestline against the macOS 27 UI kit

Measured from the "Apple macOS 27 UI Kit" Sketch document (version 196, 4,683 symbols) on
16 November 2026, symbol by symbol, in points at 1× (the kit's example screens are 1512×982, a 13"
MacBook Air). The kit itself is Apple's and is not in this repository; only the measurements are.
Where Crestline differs, the kit's number wins. Icons and artwork are Crestline's own throughout.

Status: **done** = shipped and checked in the VM · **next** = being changed · **kept** = a deliberate
difference, with the reason.

## Type

The kit sets everything in SF Pro; Crestline uses Inter (open licence) at the same sizes. Inter renders
about one weight heavier than SF Pro at the same nominal weight (compared on screen against a real
macOS 26 menu on 17 November), so every weight below is applied one step lighter than the kit's:
Regular for the kit's Medium, Medium for Semibold, Semibold for Bold, Bold for Heavy.

The kit's text styles (document.json): Body 13 Regular / Emphasized Semibold, Headline 13 Bold /
Heavy, Callout 12, Subheadline 11, Footnote and Captions 10, Title3 15, Title2 17, Title1 22, Large
Title 26 (Regular / Bold); all `#000` 85%, line heights 13–32.

| Role | Kit | Crestline | Status |
|---|---|---|---|
| Body, menus, buttons | 13pt Regular / Medium (buttons, menu items are Medium) | Inter 10pt (13.3px); menu items Regular, alert buttons Medium | done |
| Menu bar titles | 13pt Semibold | Medium | done |
| Menu bar app name | 13pt Heavy | Bold | kept (Inter has no Heavy; Bold reads the same at 13px) |
| Window title | 13pt Bold, `#363636`; inactive `#b2b2b2` | Inter Semibold `#363636` (set for the window manager; it had fallen back to Noto Sans); inactive stays `#363636`: Klassy draws the inactive caption in the active colour even with `#b2b2b2` in the scheme's inactive header colours | done / kept |
| Alert title / body | 13pt Bold / 13pt Regular `#363636`, 16px line | Semibold / Regular | done |
| Notification title / body | 13pt Bold / Regular `#363636`; time 11pt `#737373` | Semibold / Regular | done |
| Sidebar rows / section header | 13pt Regular / 11pt Bold `#b2b2b2` | Regular / Bold | done |
| Menu header, disabled item | 13pt Bold `#737373` / `#b2b2b2` | 70% text | done |

## Menus (kit: Menus/Light & Dark/Regular)

| | Kit | Crestline before | After |
|---|---|---|---|
| Row height | 24 | 24 | 24 |
| Highlight | fills the row, **radius 8**, 5px from the menu's edge, `#0069f9` with white text | pill (radius 12), 5px from the edge, Crestline blue | radius 8, Crestline blue |
| Text from the highlight's edge | 30 (an 11px check column at 5, 8px gap, text at 30) | 12 | 30; a bare check mark (no box) in the column when an item is checked |
| Shortcut from the right edge of the highlight | 11 | 27 (an arrow column in every row) | 11 (the arrow column only on submenu rows) |
| Top / bottom padding | 6 / 5 | 5 / 5 | 6 / 5 |
| Separator | 11px tall, 1px line centred, `#000` 7% (dark: `#fff` 8%), spanning from 16px in to 16px in | 1px at 12%, aligned with the text | as the kit |
| Icons in items | none in the kit's symbols; macOS 26 shows monochrome glyphs 14px in | monochrome Breeze glyphs 16px in, text at 35 (buttons carry none) | done |
| Label to shortcut | shortcut right-aligned, well clear of the label | at least 32px between them (Klassy: 16) | done |
| Menu corner radius | 12 | 12 | 12 |
| Menu fill | `#e6e6e6` 55% over blur (dark `#5a5a5a` 50%); shadow 0 4 24 at 30%; ½px edge at 20% | Klassy at 65% over KWin's blur (the kit's Regular material is 63%; it was 82%) | done |

## Menu bar (kit: Menu Bar/Item)

| | Kit | Crestline | Status |
|---|---|---|---|
| Bar / item height | items 24 | 24 | done |
| Logo item | 33 wide, from 10 | logo button | done |
| App name | Heavy 13, 11px padding each side (19 from the logo's glyph, 18 to the first title) | Bold, 19 and 18 (measured at 1:1) | done |
| Menu titles | Semibold 13, 9px padding each side (18 between titles) | Semibold, 9px | done (the app-menu applet is rebuilt with the weight) |
| Open title | pill radius 13, 25 tall (1px taller than the item), `#000` 8% (dark `#fff` 20%), text unchanged; on a real macOS 26 screen the pill reaches 9px past the title on each side | 12px pill, 24 tall, same fills, 9px past the title on each side; the text keeps its colour (Plasma turned it white under the pointer and while open, and the white stayed after the menu closed) | done |
| Clock | Semibold 13.1 | Semibold | done |

## Windows (kit: Windows, Titlebars and Toolbars)

| | Kit | Crestline | Status |
|---|---|---|---|
| Corner radius | **16** | 16 | done |
| Traffic lights | **14px**, centres 23 apart, first centre 16 from the edge, 10 from the top; inactive: `#6c7680` 5% | 14px, 23 apart, 16 in (measured at 1:1) | done |
| Light colours | close `#fa9891`, minimise `#ffda66`, zoom `#ade392` (soft, with inner shading) | `#ff5c60` / `#fac800` / `#35c759`, measured from a real macOS 26 screen on 17 November (the kit's soft set is the rendered look with its inner shading) | done |
| Title bar, no toolbar | 33 tall, title Bold 13 centred | 33, Bold | done |
| Title bar with toolbar | 52 tall (XL toolbar buttons 36, capsule) or 40 (medium, 24px buttons) | Klassy + app toolbar | kept: toolbars are each app's |
| Window shadow | 0 36 100 at 40% + 1px edge at 80% (dark: `#1e1e1e`, 1px white 20% inside) | Klassy very large, 160 | done |
| Sidebar pane | 256 wide, `#fafafa` 80% | at least 210 wide (Dolphin opened its panel at about 140 and cut device names short); KDE's fill | done / kept |

## Sidebars (kit: Sidebars/Light/Medium)

| | Kit | Crestline | Status |
|---|---|---|---|
| Row height | 32 (medium) | 32 (24px place icons; 22 gave 28) | done |
| Selection | radius 8, **10px from the sidebar's edge**, `#000` 11% at 50% (dark `#fff` 11% at 50%) | 10px in, text colour at 11% over the background, text unchanged | done |
| Icon / text from the edge | 28 / 52 | KDE's | kept |
| Section header | Bold 11 `#b2b2b2`, 18 tall | KDE's | kept |
| Status bar | "11 items, 27.7 GB available" in words | count at the left, free space in words at the right (Dolphin's capacity bar beside it is hidden) | done |

## Alerts (kit: Alerts/Light/Stacked)

| | Kit | Crestline before | After |
|---|---|---|---|
| Width | **260** | 280 | 260 |
| Corner radius | **26** | 16 | 26 |
| Padding | 16; text inset 22 | 20 | 16 / 22 |
| Buttons | 228×28 capsule, **6 apart**, **preferred first (top)**, Cancel last; preferred `#0088ff` white Medium 13, others `#000` 7% | 28 capsule, 8 apart, primary last | 6 apart, primary first |
| Fill | `#fff` 70% + `#bfbfbf` 10% over blur; shadow 0 18 46 at 25% (dark `#1a1a1a`) | window colour 96% | kept |
| Icon | 72px when shown (hidden in the kit's examples) | 64 | 64 kept |

## Notifications (kit: Notifications/Light/Single, 344×78)

| | Kit | Crestline before | After |
|---|---|---|---|
| Corner radius | **20** | 20 (the popup frame is generated) | done |
| App icon | **32px**, 14 from the left, vertically centred | 40, 12 in | 32, 14 |
| Text | from 58 (12 after the icon); title at 12 from the top, body right below (16px lines) | 12 after a 40px icon | 58 / 12 |
| Time | 11pt `#737373`, right-aligned 14 in, top row | KDE's age text | done |
| Shadow | 0 4 16 at 10% | Plasma's | kept |

## App icons (kit: Menu Bar and Dock/App Icons, 72×72; Dock/Icon, 36×47)

The kit's icons are Apple's bitmaps and stay out of the repo; only their frame is measured.

| | Kit | Crestline | Status |
|---|---|---|---|
| Tile | fills the whole icon: a 72px bitmap on a 72px symbol, no margin, no edge or shadow of its own (the Dock draws 36px icons edge to edge) | was a 56px rounded square inset 4 on a 64px canvas, with a hairline edge on generated tiles; now fills the canvas, no edge, glyphs scaled up by 64/56 to keep their share (`dev/icons/make_app_icons.py`, `generate-app-tiles.py`) | done |
| Corners | Sketch "smooth corners" at 0.6 throughout the kit, the iOS/macOS 26 continuous curve; Apple's icon grid puts the radius at 22.37% of the side | continuous corners at 22.37% from Figma's smoothing algorithm (`dev/icons/squircle.py`, smoothing 0.6) | done |
| Dock running dot | 4px, 3 below the icon's bottom edge | 6px, 4 below the icon box; with the tile now reaching the box's edge the visual gap matches (it was 7 with the inset tile) | done |
| Third-party art | — (the kit shows only Apple's apps) | the app's own icon at 62% of the tile (40 of 64) on a white-to-`#e6e9f3` tile | kept |
| Dark Mode | every app icon has a Dark variant (App Icons/*/Dark): the same glyph on a darker, richer background | `Crestline-Dark` icon theme, chosen by the dark look-and-feel: the hand-made tiles' gradients at 55% lightness and 108% saturation (`dev/icons/make_dark_icons.py`); generated third-party tiles stay white, as macOS leaves third-party icons alone; the dock reloads its icons on the switch (it kept the loaded set before) | done |

## Forms and sheets (kit: Forms/Example Forms, Dialogs/Save Dialog)

| | Kit | Crestline | Status |
|---|---|---|---|
| Form window | radius 26, the form inset 20 | KDE's System Settings pages are Kirigami's own (list pages, FormCards where a module uses them) | kept: no style hook short of patching Kirigami |
| Form group | `#000` 3% fill, radius 12; rows 40 tall (48 with a 24px control), 1px `#000` 5% separators; label Medium 13 at 85% left, control right-aligned; subtitle Medium 11 at 50% | — | kept, see above |
| Save sheet | 390 wide, radius 26, 20 padding; title Bold 14, text Medium 11; label column 92 wide Regular 13 at 50%; 230×24 fields 36 apart; 76×24 buttons bottom-right, default right-most, destructive at the left | KDE's file dialog is a full window with its own layout | kept |
| Scroll edge effect | the title bar/toolbar area is white 85% with a blur over scrolling content, ⅔px `#000` 5% bottom edge | toolbars are opaque window colour; Klassy's unified title bar hides the seam at rest | kept |

## HIG cross-check (developer.apple.com/design/human-interface-guidelines, read 18 November 2026)

The guidelines are read for anything the kit does not draw. Numbers they give for macOS, and what Crestline does:

| Guideline | HIG | Crestline |
|---|---|---|
| Menu bar height | 24pt | 24 (kit: Menu Bar/Item) |
| Default / minimum type size | 13pt / 10pt | 10pt Inter (13.3px) / 8pt smallest readable (10.7px), toolbars 9pt |
| Text styles | Large Title 26/32, Title 1 22/26, Title 2 17/22, Title 3 15/20, Headline 13 Bold, Body 13/16, Callout 12/15, Subheadline 11/14, Footnote and Captions 10/13 | body, menus, sidebars at 13.3px; Kirigami's heading scale (1.35/1.2/1.15/1.1 × body) stands in for the titles |
| Pointer hit regions | about 12pt of padding around controls with a bezel, 24pt without | KDE's controls are 24–30 tall with Qt's own spacing; nothing added |
| App menu | app name in bold, one-word menu titles | the app's name in Bold, titles as the app names them |
| Window controls | colour only on the key window; inactive windows grey | key window coloured, inactive `#6c7680` 5% (kit) |
| App icon | square 1024px layout, system-masked rounded rectangle; no custom shadows or bevels | the tile above, no shadow of its own (the Dock adds one) |
| Materials | Liquid Glass for controls and navigation (dock, sidebars, toolbars), standard materials in content; do not use glass in the content layer | glass on the dock, Launchpad, Search, Control Center and the menu bar; windows and content opaque |

## Dock (kit: Dock/Light Dock, 1107×58 at 36px icons)

Proportions scaled to Crestline's 52px icons (×1.44).

| | Kit (36px icons) | Scaled | Crestline before | After |
|---|---|---|---|---|
| Gap between icons | 9 | 13 | 6 | 13 |
| Side padding / top-bottom | 8 / 11 | 12 / 16 | 8 / 8 | 12 / 16 |
| Corner radius | 15 | 22 | 20 | 22 |
| Running dot | 4px `#707070`, 3 below the icon | 6px, 4 below | 5px | 6 / 4 |
| Separator | 1px `#404040`, taller than the icon (41 on 36) | 1px, 60 on 52 | 1px | as scaled |
| Gap to the screen's bottom | 4 | 4 | 8 | 4 |
| Fill | `#4d4d4d` 30% + `#1a1a1a` 10% + `#fff` 8%, ½px edge at 25% (dark `#454545` 50%) | | glass | kept |

## Controls (kit, regular size)

| Control | Kit | Crestline | Status |
|---|---|---|---|
| Push button | 24 tall, radius 6, `#000` 8% (dark `#fff` 7%), clicked 16%, disabled 4%; default `#0088ff` white Medium; toggle on `#0088ff` 6% with accent text; no icon, no outline, no hover state | flat 8% (16% pressed, 5% disabled), radius 6, no outline or shadow, nothing on hover; default solid accent, white text; toggle on accent 6%, accent text; icons off | done |
| Toolbar button | 36 (XL) / 24 (medium), capsule, glass | app toolbars | kept |
| Search field | 24 tall, capsule, white, 1px `#000` 5% outside; glyph at 8 | capsule (a field with a clear button, which KDE's search lines have), hairline and focus ring as the text field | done |
| Group box | `#000` 3% fill, radius 12, no outline | text colour at 3%, radius 12, no outline | done |
| Text field | 24 tall, radius 6, white (dark `#1e1e1e`), 1px `#000` 5% outside; focused: `#0088ff` ring 3.5px outside at 50% | Base fill, 6% hairline, radius 6, nothing on hover; focused: 2px accent ring at 50% (inside the widget, Qt gives no room outside) | done |
| Segmented control | 24 tall, radius 6, `#000` 8%; selected segment `#0088ff` white, 10px side margins | radius 6, 8% fill; the chosen segment lifted white (Control Center's own look) | done |
| Checkbox | 16px, radius 5.5; off `#000` 10% (dark `#fff` 10%), on `#0088ff` with a 9px white check; label Medium 5px after; no outline, no hover state | 16px, 5.5, text colour 10% (16% pressed) / accent with white check; no outline, nothing on hover | done |
| Radio button | 16px circle, same fills; on: 5px white dot | as the checkbox, 5px white dot | done |
| Tab bar in a dialog (kit: Segmented Controls/Light/Content Area/Trio) | 24 tall, `#000` 8% with 6px corners; the chosen segment `#0088ff` with white Medium text, 6px corners; 1px `#e6e6e6` separators 14 tall between the rest | tabs that are neither closable nor movable (Files' and Terminal's document tabs are): 8% bar with 6px outer corners, the chosen segment solid accent with white text, 1px 10% separators; 30 tall (Klassy's) | done |
| Document tabs' close button (Finder, Safari) | an × on the tab under the pointer, none otherwise | Klassy painted its decoration's round button in every tab (a grey disc); now a plain × of the text colour, on the hovered tab only (90% when the button itself is hovered, else 55%) | done |
| Switch | 54×24 capsule `#0088ff`; knob 32×20 white, 2 in | Control Center's 52px tiles with a round button, as macOS's Control Center modules | kept |
| Slider | track 6px capsule `#000` 10%, filled part `#0088ff`; knob 20×16 white capsule (dark `#dedede`), shadow 0 0.5 6 at 12%, no outline | track 6px at 10% / accent; knob 20×16 white (`#dedede` dark) capsule with Klassy's soft shadow, no outline | done |
| Progress bar | 10 tall capsule, `#000` 6% + ½px 7% edge; bar `#0088ff` | 6 tall (Klassy's), 8% trough, accent bar, no outline | done (height kept) |
| Stepper | 20×24, two 20×12 halves at 8%, 1px `#d9d9d9` between | Klassy's arrows inside the field | kept |
| Popover | radius 20, `#fff` 70% + `#bfbfbf` 10%, shadow 0 18 46 at 25% | 20, `#f7f7f7` 72% (dark `#1e1e1e` 85%), WhiteSur's shadow | done |
| Tooltip | 19 tall, Medium 11 `#4c4c4c`, `#e7e7e7` 85% (dark `#262626` 80%, white 15% edge), 6px side padding, square | dock tooltips as the kit (seen on screen once a dock click gave the VM pointer hover); app tooltips `#e7e7e7` with `#4c4c4c` text (dark `#262626`, white) through the colour schemes, Klassy's rounded corners | done |
| Scrollbar | 6px capsule, 3px in, `#000` 50% (dark `#fff` 55%), no arrows | 6px capsule, 3px in, text colour 50% (70% hovered), no arrows, focused or not (Klassy turned the slider accent-blue whenever its view had focus, as Files' always does) | done |

## Materials (kit: Materials page)

| Material | Light | Dark | Crestline |
|---|---|---|---|
| Ultra thin / thin | `#ececec` 38% / 50% | `#292929` 40% / 49% | — |
| Regular (menus) | `#ececec` 63% | `#2c2c2c` 61% | app menus: Klassy at 65% over KWin's blur (was 82%) |
| Thick / ultra thick | `#ececec` 76% / 88% | `#2c2c2c` 71% / 82% | popovers `#f7f7f7` 72% (dark `#1e1e1e` 85%) |
| Liquid Glass, large UI | `#fff` 70% + `#bfbfbf` 10%; shadow 0 18 48 at 25%, 1px rim | `#1a1a1a` 50% + 50%; shadow 0 18 48 at 45% | Crestline's glass effect (dock, Launchpad) |
| Liquid Glass, small UI (toolbar buttons) | `#000` 25% + `#fff` 25% + `#444` 60% + `#f8f8f8` 20%, rim shadows | `#999` 17% | toolbars as each app draws them |

## Pointers (kit: Pointers page, 22 symbols on a 32px canvas)

| | Kit | Crestline |
|---|---|---|
| Canvas | 32×32 | 32×32, rendered at 24/32/48/64 for scaling; cursor size 32 |
| Arrow | 10.4×14.1, black with a white outline | 11×17 at the same place, Crestline's own drawing (the kit's shapes are Apple's artwork and stay out of the repo) |
| I-beam | 8×19, black with a white outline | 8×20 |
| Pointing hand | 15×19, white with a black outline | 17×20 |
| Beachball | 21px, six segments, soft shadow | 20px, six segments in macOS 26's system colours, rotating (6 frames); the progress pointer is the arrow with a small beachball |
| Resize, move, crosshair, zoom, not-allowed | present | drawn in the same black-on-white style; anything not drawn falls back to Breeze |

## Colour (kit swatches)

| | Light | Dark |
|---|---|---|
| System blue | `#0088ff` | `#0091ff` |
| Primary label | `#000` 85% | `#fff` |
| Secondary label | `#000` 50% | `#fff` 55% |
| Separator | `#3c3c43` 29% | — |
| Fills, primary → quinary | `#000` 10 / 8 / 5 / 3 / 2% | `#fff` 10 / 8 / 5 / 3 / 2% |
| Window background | `#fff` | `#1e1e1e` |

Crestline keeps its own accent (`#5B8CFF`, selection `#3468EB`) and night colour: those are the brand,
and the kit's blue is Apple's.
