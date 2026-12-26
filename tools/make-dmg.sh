#!/bin/zsh
# Makes the DMG for GitHub Releases.
#
#   TEAM=<Apple team id> tools/make-dmg.sh   → build/release/Headphone-Dial.dmg
#        Builds for Apple silicon and Intel, signs with Developer ID, has Apple notarize the app
#        and packs it. Xcode has to be signed in to the team (Settings → Apple Accounts).
#   tools/make-dmg.sh --pack <app> <dmg>     packs an app that is already signed
set -e
cd "$(dirname "$0")/.."

pack() {
  local app="$1" dmg="$2" work rw mnt
  work=$(mktemp -d); rw="$work/rw.dmg"; mnt="$work/mnt"
  hdiutil create -quiet -size 80m -fs HFS+ -volname "Headphone Dial" -type UDIF "$rw"
  hdiutil attach -quiet -nobrowse -noautoopen -mountpoint "$mnt" "$rw"
  {
    ditto "$app" "$mnt/$(basename "$app")"
    ln -s /Applications "$mnt/Applications"
    cp Resources/AppIcon.icns "$mnt/.VolumeIcon.icns" && xcrun SetFile -a C "$mnt"
    python3 tools/dmg_layout.py write "$mnt" "$(basename "$app")"
    rm -rf "$mnt/.fseventsd"
  } always { hdiutil detach -quiet "$mnt" || hdiutil detach -quiet -force "$mnt" }
  mkdir -p "$(dirname "$dmg")"; rm -f "$dmg"
  hdiutil convert -quiet "$rw" -format ULFO -o "$dmg"
  hdiutil verify -quiet "$dmg"
  rm -rf "$work"
  shasum -a 256 "$dmg"
}

if [ "$1" = "--pack" ]; then pack "$2" "$3"; exit; fi

: ${TEAM:?set TEAM to your Apple team id}
OUT=build/release; ARCHIVE="$OUT/HeadphoneDial.xcarchive"
rm -rf "$OUT"; mkdir -p "$OUT"
xcodebuild -quiet -project HeadphoneControl.xcodeproj -scheme HeadphoneControl -configuration Release \
  -destination 'generic/platform=macOS' -archivePath "$ARCHIVE" -derivedDataPath build/dd DEVELOPMENT_TEAM=$TEAM archive
cat > "$OUT/options.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>method</key><string>developer-id</string>
  <key>destination</key><string>upload</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM</string>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OUT/options.plist" -exportPath "$OUT/upload" -allowProvisioningUpdates
echo "Waiting for Apple's notary service"
for i in {1..60}; do
  xcodebuild -exportNotarizedApp -archivePath "$ARCHIVE" -exportPath "$OUT/app" >"$OUT/notary.log" 2>&1 && break
  sleep 30
done
APP="$OUT/app/Headphone Dial.app"
[ -d "$APP" ] || { tail -5 "$OUT/notary.log"; exit 1; }
codesign --verify --deep --strict "$APP"
xcrun stapler validate "$APP"
spctl --assess --type execute -vv "$APP"
pack "$APP" "$OUT/Headphone-Dial.dmg"
