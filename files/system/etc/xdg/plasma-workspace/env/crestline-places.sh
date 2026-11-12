# Sourced by startplasma at login. On a user's first login, writes the Files sidebar like
# Finder's: their folders and Trash, then devices. KDE's Network and Recent sections are hidden
# (Files' sidebar context menu can show them again). The file holds absolute paths, which is why
# it is written here rather than shipped in /etc/skel. Existing places files are left alone.
crestline_places() {
  local file="${XDG_DATA_HOME:-$HOME/.local/share}/user-places.xbel"
  [ -e "$file" ] && return 0
  mkdir -p "$(dirname "$file")" || return 0
  command -v xdg-user-dirs-update >/dev/null && xdg-user-dirs-update

  local entries="" n=0 dir path
  entry() { # entry <path or URL> <title> <icon>
    local href="$1" title="$2"
    case "$href" in /*) href="file://$href" ;; esac
    href="${href//&/&amp;}" href="${href//</&lt;}" href="${href//\"/&quot;}"
    title="${title//&/&amp;}" title="${title//</&lt;}"
    entries+=" <bookmark href=\"$href\">
  <title>$title</title>
  <info>
   <metadata owner=\"http://freedesktop.org\">
    <bookmark:icon name=\"$3\"/>
   </metadata>
   <metadata owner=\"http://www.kde.org\">
    <ID>crestline/$n</ID>
    <isSystemItem>true</isSystemItem>
   </metadata>
  </info>
 </bookmark>
"
    n=$((n + 1))
  }

  entry "$HOME" Home user-home
  for dir in DESKTOP:Desktop:user-desktop DOCUMENTS:Documents:folder-documents \
    DOWNLOAD:Downloads:folder-downloads MUSIC:Music:folder-music \
    PICTURES:Pictures:folder-pictures VIDEOS:Videos:folder-videos; do
    path="$(xdg-user-dir "${dir%%:*}" 2>/dev/null)"
    # Unset folders resolve to home; skip those, and folders that don't exist.
    [ -n "$path" ] && [ "$path" != "$HOME" ] && [ -d "$path" ] || continue
    dir="${dir#*:}"
    entry "$path" "$(basename "$path")" "${dir#*:}"
  done
  entry remote:/ Network folder-network
  entry trash:/ Trash user-trash

  cat > "$file" <<XBEL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE xbel>
<xbel xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks" xmlns:kdepriv="http://www.kde.org/kdepriv" xmlns:mime="http://www.freedesktop.org/standards/shared-mime-info">
 <info>
  <metadata owner="http://www.kde.org">
   <kde_places_version>4</kde_places_version>
   <GroupState-Places-IsHidden>false</GroupState-Places-IsHidden>
   <GroupState-Remote-IsHidden>true</GroupState-Remote-IsHidden>
   <GroupState-Devices-IsHidden>false</GroupState-Devices-IsHidden>
   <GroupState-RemovableDevices-IsHidden>false</GroupState-RemovableDevices-IsHidden>
   <GroupState-Tags-IsHidden>false</GroupState-Tags-IsHidden>
   <withRecentlyUsed>true</withRecentlyUsed>
   <GroupState-RecentlySaved-IsHidden>true</GroupState-RecentlySaved-IsHidden>
   <withBaloo>true</withBaloo>
   <GroupState-SearchFor-IsHidden>false</GroupState-SearchFor-IsHidden>
  </metadata>
 </info>
$entries</xbel>
XBEL
  unset -f entry
}
crestline_places
unset -f crestline_places
