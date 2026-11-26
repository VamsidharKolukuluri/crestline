// Crestline default layout: a menu bar along the top. The dock is a separate app (Crestline Dock).
// Runs once per user on first login (or when "Crestline" is applied in System Settings > Global Theme).

// ---- Menu bar ----
var bar = new Panel;
bar.location = "top";
bar.height = 24; // docs/DESIGN.md: menu bar 24px
bar.floating = false;

// Plasma caps a thin bar's padding at about 2px; a fixed spacer insets the logo like macOS's
var inset = bar.addWidget("org.kde.plasma.panelspacer"); // 10px + the bar's own 2px = 12px
inset.currentConfigGroup = ["General"];
inset.writeConfig("expanding", false);
inset.writeConfig("length", 10);

bar.addWidget("org.crestline.menu"); // logo menu: about, settings, sleep, restart, shut down

bar.addWidget("org.crestline.appname"); // the focused app's name in bold
bar.addWidget("org.kde.plasma.appmenu"); // global menu for the focused app
bar.addWidget("org.kde.plasma.panelspacer");
// Status icons: like macOS, sound, brightness and Bluetooth live in Quick Settings rather than the bar.
// (They stay loaded, so their keyboard shortcuts work, and are listed under the tray's arrow.)
var tray = bar.addWidget("org.kde.plasma.systemtray");
tray.currentConfigGroup = ["General"];
tray.writeConfig("hiddenItems", ["org.kde.plasma.volume", "org.kde.plasma.brightness", "org.kde.plasma.bluetooth"]);
// Only status items a Mac user would expect, so the list under the arrow stays short. Display
// Configuration, Clipboard, Disks & Devices (macOS has none of these in the bar: displays are in
// System Settings, disks appear in Files' sidebar), KDE Connect, Vaults, Input Method, Dwell Click
// and an unconfigured Weather Report are left out; marking them known keeps the tray from adding
// them back. They can still be turned on in the tray's settings.
var trayItems = ["org.kde.plasma.networkmanagement", "org.kde.plasma.battery", "org.kde.plasma.brightness",
    "org.kde.plasma.cameraindicator", "org.kde.plasma.mediacontroller", "org.kde.plasma.notifications",
    "org.kde.plasma.keyboardlayout", "org.kde.plasma.printmanager", "org.kde.plasma.bluetooth",
    "org.kde.plasma.volume", "org.kde.plasma.keyboardindicator"];
tray.writeConfig("extraItems", trayItems);
tray.writeConfig("knownItems", trayItems.concat(["org.kde.kscreen", "org.kde.plasma.clipboard",
    "org.kde.plasma.devicenotifier", "org.kde.kdeconnect", "org.kde.plasma.vault",
    "org.kde.plasma.manage-inputmethod", "org.kde.plasma.dwellclicker", "org.kde.plasma.weather"]));
tray.writeConfig("iconSpacing", 1); // "small": the same gap as between Search, Quick Settings and the clock
bar.addWidget("org.crestline.search"); // magnifier: opens Crestline Search
bar.addWidget("org.crestline.controlcenter"); // quick settings, between the status icons and the clock

// The clock's text starts flush with its cell; a little space makes its gap match the icons' gaps.
var gap = bar.addWidget("org.kde.plasma.panelspacer");
gap.currentConfigGroup = ["General"];
gap.writeConfig("expanding", false);
gap.writeConfig("length", 2);

var clock = bar.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "ddd d MMM");
clock.writeConfig("dateDisplayFormat", "BesideTime");
// Semibold, as the kit sets the menu bar's clock (the titles are Semibold too).
clock.writeConfig("autoFontAndSize", false);
clock.writeConfig("fontFamily", "Inter");
clock.writeConfig("fontWeight", 500);
clock.writeConfig("fontSize", 10);

// ---- Dock ----
// The dock is Crestline Dock (/usr/bin/crestline-dock, started from /etc/xdg/autostart), not a Plasma panel:
// panels can't magnify icons beyond their own height.

// ---- Desktop ----
var desktopsArray = desktopsForActivity(currentActivity());
for (var i = 0; i < desktopsArray.length; i++) {
    var desktop = desktopsArray[i];
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", "/usr/share/wallpapers/Crestline/"); // light/dark variant follows the Plasma style
}
