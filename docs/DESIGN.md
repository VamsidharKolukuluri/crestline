# Crestline design spec

The numbers every Crestline surface is checked against. They follow macOS (Tahoe) proportions in
logical pixels at 100% scale. When a surface disagrees with this file, the surface is wrong.

## Type

| Use | Face | Size | Weight |
|---|---|---|---|
| UI text, menus, labels | Inter | 13px (10pt) | Regular 400 |
| Menu bar app name | Inter | 13px | Bold 700 |
| Window titles | Inter | 13px | Semibold 600 |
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
| Menus (Crestline menu and app menus) | 24px rows; the row under the pointer is a blue pill with white text and icons, 5px from the menu's edge, text 12px inside it; 5px above and below separators |
| Control Center | 8px between groups; platters with 10px padding; toggles 52px tall with a 28px round button |
| Notification banners | 12px padding; 40px icon at the leading edge, 12px to the text; title, then body 2px below |
| Traffic lights | 12px buttons, centres 20px apart, the first 20px from the window's left edge |
| Calendar (clock popup) | today a filled accent circle, 80% of the cell's short side, with a white number; the chosen or hovered day a grey circle at 14% / 8%; months and years a pill half the cell's height |
| Alerts (Shut Down, Restart, Log Out, Empty Trash) | 280px card, 20px padding, 16px corners; 64px icon, bold question 14px below, detail 6px below; 28px pill buttons 8px apart, the default one blue and last; screen dimmed 30% |
| Sidebars (Files' Places) | rows inset 8px from the sidebar's edges |
| Files' views | no outline around the current item; the selection shows where you are. A full-width status bar, no hamburger button, Split as an icon |
| Dock icon spacing | 6px |
| Dock padding | 8px around the icons |

## Sizes and radii

| Element | Size | Corner radius |
|---|---|---|
| Menu bar | 24px tall, full width, clear: no fill, blur or line (solid while a window is maximised); first item 16px from the left edge | — |
| Dock | 52px icons at rest, 1.75× magnified | 20px |
| Dock icon shadow | black 28% (dark mode 45%), 2px down, ~6px blur | — |
| Dock running dot | 4–5px, 2px above the dock's bottom edge | round |
| Windows | — | 14px (10px when maximised: square) |
| Menus, popups, tooltips | — | 12px (Plasma popups), 10px (app menus); app menus 82% opaque glass |
| Buttons, fields, list selections | — | 10px |
| Control Center platters and toggles | toggles 52px tall | 10px |
| Control Center sliders, segmented controls | 24px tall | pill |
| App icons | rounded square, 56/64 of the canvas | ~23% of the side (13/56) |
| Launchpad icons | 80px | as app icons |
| Launchpad search field | 260×32px, white 16% fill (22% focused), white 30% edge | pill |
| Search panel | 680px wide, 52px field, 40px result rows, 22% down the screen | 20px (as the dock); result rows 12px (concentric: 20 − 8px inset) |
| Cmd+Tab switcher | 96px icons in 120px cells | highlight 20px |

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
