#!/bin/bash
# Packs HafeziQuran.app into HafeziQuran-Mac.dmg: open it and drag the app onto Applications.
# Run ./build_app.sh first. macOS may ask once to let the terminal control Finder, which places the icons.
set -euo pipefail
cd "$(dirname "$0")"

VOLUME="Hafezi Quran"
[ -d HafeziQuran.app ] || { echo "Run ./build_app.sh first."; exit 1; }
[ ! -e "/Volumes/$VOLUME" ] || { echo "Eject \"$VOLUME\" in Finder first."; exit 1; }

WORK="$(mktemp -d)"
trap 'hdiutil detach -quiet "/Volumes/$VOLUME" 2>/dev/null || true; rm -rf "$WORK"' EXIT

mkdir -p "$WORK/stage/.background"
ditto --norsrc --noextattr --noqtn --noacl HafeziQuran.app "$WORK/stage/HafeziQuran.app"
ln -s /Applications "$WORK/stage/Applications"
tiffutil -cathidpicheck Resources/dmg/background.png Resources/dmg/background@2x.png -out "$WORK/stage/.background/background.tiff" 2>/dev/null

hdiutil create -volname "$VOLUME" -srcfolder "$WORK/stage" -fs HFS+ -format UDRW -quiet "$WORK/draft.dmg"
hdiutil attach -quiet -noautoopen "$WORK/draft.dmg"

# The picture is 640 x 400; the extra 28 points are the title bar.
osascript <<EOF
with timeout of 40 seconds
tell application "Finder"
    tell disk "$VOLUME"
        open
        tell container window
            set current view to icon view
            set toolbar visible to false
            set statusbar visible to false
            set pathbar visible to false
            set bounds to {300, 180, 940, 608}
        end tell
        set layout to icon view options of container window
        set arrangement of layout to not arranged
        set icon size of layout to 112
        set text size of layout to 13
        set background picture of layout to file ".background:background.tiff"
        set position of item "HafeziQuran.app" to {170, 190}
        set position of item "Applications" to {470, 190}
        close
        open
        delay 1
        close
    end tell
end tell
end timeout
EOF

for _ in 1 2 3 4 5 6 7 8 9 10; do [ -f "/Volumes/$VOLUME/.DS_Store" ] && break; sleep 1; done
[ -f "/Volumes/$VOLUME/.DS_Store" ] || { echo "Finder did not save the window layout."; exit 1; }
rm -rf "/Volumes/$VOLUME/.fseventsd" "/Volumes/$VOLUME/.Trashes"
sync
hdiutil detach -quiet "/Volumes/$VOLUME" || { sleep 2; hdiutil detach -quiet "/Volumes/$VOLUME"; }
hdiutil convert "$WORK/draft.dmg" -format UDZO -ov -quiet -o HafeziQuran-Mac.dmg
echo "Created HafeziQuran-Mac.dmg"
