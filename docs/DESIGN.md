# Crestline design spec

The numbers every Crestline surface is checked against, in logical pixels at 100% scale. Since
16 November 2026 they come from the macOS 27 UI kit, measured symbol by symbol in `KIT-AUDIT.md`
(which also lists what Crestline keeps different, and why). When a surface disagrees with this
file, the surface is wrong.

## Type

| Use | Face | Size | Weight |
|---|---|---|---|
| UI text, menus, labels | Inter | 13px (10pt) | Regular 400 |
| Menu bar app name | Inter | 13px | Bold 700 |
| Menu bar titles, clock | Inter | 13px | Medium 500 |
| Window titles, alert and banner titles | Inter | 13px | Semibold 600 |

Inter renders about one weight heavier than SF Pro at the same nominal weight (checked on screen against a real macOS 26 menu), so each role is set one step lighter than the kit's SF Pro weight: Regular for Medium, Medium for Semibold, Semibold for Bold, Bold for Heavy.
| Secondary text, captions | Inter | 11px (8pt) | Regular, 70% opacity |
| Spotlight field | Inter | 22px | Regular |
| Launchpad labels | Inter | 13px | Regular, white with soft shadow |
| Terminal, code | JetBrains Mono | 11pt in Terminal, 10pt elsewhere | Regular |

Rendering: greyscale anti-aliasing, no hinting (`XftHintStyle=hintnone`, `XftSubPixel=none`).

## Spacing

A 4px grid. Common steps: 4, 8, 12, 16, 20, 24. Two rules from Apple's guidelines decide the rest:
group with space, not lines (related things sit on a shared platter, groups are 8px apart); and keep
corners concentric (a shape inset by *p* inside a corner of radius *R* gets radius *R − p*).

| Element | Value |
|---|---|
| Gap between menu titles | 20px (10px padding each side), and from the logo to the app name |
| Menu bar status icons | 16px glyphs, 10–12px apart (tray, Search, Control Center and the clock alike) |
| Popup padding (Control Center, calendar, banners, Cmd+Tab) | 12px around the content |
| Menus (Crestline menu and app menus) | 24px rows; the row under the pointer is a blue 8px-radius highlight with white text and icons, 5px from the menu's edge, text 30px inside it (macOS reserves a check-mark column); 6px above the first row, 5px below the last; separators 11px tall with a 7% hairline centred, from 16px in to 16px in |
| Control Center | 8px between groups; platters with 10px padding; toggles 52px tall with a 28px round button |
| Notification banners | 12px padding; 32px icon 14px from the leading edge, centred on the text, 12px to the text; title, then body 2px below |
| Traffic lights | 14px buttons, centres 23px apart, the first 16px from the window's left edge; title bar 33px tall with a bold title |
| Calendar (clock popup) | today a filled accent circle, 80% of the cell's short side, with a white number; the chosen or hovered day a grey circle at 14% / 8%; months and years a pill half the cell's height |
| Alerts (Shut Down, Restart, Log Out, Empty Trash) | 260px card, 16px padding (text inset a further 6), 26px corners; 64px icon, bold question 14px below, detail 6px below; 28px pill buttons 6px apart, the preferred one blue and first, Cancel last; screen dimmed 30% |
| Sidebars (Files' Places) | at least 210px wide; rows inset 10px from the sidebar's edges; Devices in the same blue as the folders (Crestline's own drive, disc and removable icons at every size) |
| Files' views | no outline around the current item and nothing under the pointer; the selection shows where you are. A full-width status bar with the count and free space as text only (no disk bar, no zoom slider), no hamburger button, Split as an icon |
| Dock icon spacing | 13px |
| Dock padding | 12px at the sides, 16px above and below; 4px to the screen's edge |

## Sizes and radii

| Element | Size | Corner radius |
|---|---|---|
| Menu bar | 24px tall, full width, clear: no fill, blur or line (solid while a window is maximised); first item 16px from the left edge; titles Semibold with 9px padding each side; the open title on a 12px-radius pill (black 8%, white 20% in dark), its text unchanged, and nothing on hover. Status area: network and battery only, then Search, Control Center and the clock; under the tray's arrow only Notifications, Audio Volume, Brightness & Colour and Power Management (no Display Configuration, Clipboard or Disks & Devices: macOS has none in the bar) | — |
| Dock | 52px icons at rest, 1.75× magnified | 22px |
| Dock icon shadow | black 28% (dark mode 45%), 2px down, ~6px blur | — |
| Dock running dot | 4–5px, 2px above the dock's bottom edge | round |
| Windows | — | 16px (10px when maximised: square) |
| Menus, popups | no icons in items; shortcuts at least 32px clear of the label | 12px (Plasma popups and app menus); app menus 82% opaque glass |
| Tooltips | 19px tall, Medium 11px, 6px side padding; `#e7e7e7` with `#4c4c4c` text (dark `#262626`, white) | square |
| Buttons, pop-ups | flat fill of the text colour at 8% (16% pressed, 5% disabled), no outline or shadow, nothing on hover; the default button solid accent with white text; a toggle that's on, accent 6% with accent text | 6px |
| Text fields | Base fill under a 6% hairline; a 2px accent ring at 50% while focused | 6px |
| Checkboxes, radio buttons | 16px; text colour at 10% when off (16% pressed), solid accent with a white mark when on; no outline, nothing on hover | 5.5px / round |
| Sliders | 6px track at 10% (accent for the filled part); 20×16 white capsule knob (`#dedede` in dark) with a soft shadow, no outline | pill |
| Progress bars | 6px, 8% trough, accent bar | pill |
| Tab bars in dialogs | a segmented control: text colour at 8%, the chosen segment solid accent with white text, 1px 10% separators; document tabs (Files, Terminal) keep Klassy's, with a plain × close button on the tab under the pointer only | 6px |
| List selections | — | 8px |
| Pointers | Crestline's own cursor theme to the kit's metrics: 32px canvas, arrow 11×17 black with a white outline, I-beam, white pointing hand, double-headed resize arrows, a six-colour beachball for waiting; Breeze fills in the rest | — |
| Scrollbars | 6px capsule, 3px from the edge, no arrows; text colour at 50% (70% under the pointer) | pill |
| Control Center platters and toggles | toggles 52px tall | 10px |
| Control Center sliders, segmented controls | 24px tall | pill |
| App icons | rounded square filling the canvas (macOS 26: no margin; the kit's Dock holds 36px icons edge to edge); in Dark Mode the hand-made tiles' gradients drop to 55% lightness (`Crestline-Dark`) | 22.37% of the side with continuous corners (Sketch smoothing 0.6; `dev/icons/squircle.py`) |
| Launchpad icons | 80px | as app icons |
| Launchpad search field | 260×32px, white 16% fill (22% focused), white 30% edge | pill |
| Search panel | 680px wide, 52px field, 40px result rows, 22% down the screen | 20px (as the dock); result rows 12px (concentric: 20 − 8px inset) |
| Cmd+Tab switcher | 96px icons in 120px cells; the panel hugs the icons; the label is the app's name (Files, Terminal), from the window class | highlight 20px |

## Colour

| Token | Light | Dark |
|---|---|---|
| Accent | `#5B8CFF` | `#7FA6FF` |
| Selection (rows, text), white text | `#3468EB` | `#315BEF` |
| Night (splash, dark sky) | — | `#070B1D` |
| Glass fill (dock) | white 10% (glossy) / 28% (frosted) | night 16% / 35% |
| Glass edge | white 80% (glossy) / 55% (frosted) | white 32% / 18% |

## Motion

| Interaction | Duration | Easing |
|---|---|---|
| Dock magnify in/out | 180ms | OutCubic |
| Launch bounce | 280ms up, 280ms down | OutQuad / InQuad |
| Launchpad open / close | 260ms / 180ms | OutCubic / InCubic |
| Popover appear | 200ms | OutCubic |
