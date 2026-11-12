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
bar.addWidget("org.kde.plasma.systemtray");
bar.addWidget("org.crestline.controlcenter"); // quick settings, between the status icons and the clock

var clock = bar.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "ddd d MMM");
clock.writeConfig("dateDisplayFormat", "BesideTime");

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
