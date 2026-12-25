#!/bin/zsh
# Local build without Xcode (Command Line Tools are enough). For widgets, use the Xcode project.
#
#   ./build.sh                       → build/Headphone Dial.app, sandboxed, ad-hoc signed
#   SANDBOX=0 ./build.sh             → without the App Sandbox
#   SWIFT_FLAGS="-D DEBUGPROBE" ./build.sh   → debug build with a file log and a test hook
set -e
cd "$(dirname "$0")"
PRODUCT=HeadphoneControl
BUNDLE_ID=${BUNDLE_ID:-local.xm5kontrol}
VERSION=$(sed -n 's/.*MARKETING_VERSION: *"\{0,1\}\([0-9.]*\).*/\1/p' project.yml | head -1)
BUILD_NUM=$(sed -n 's/.*CURRENT_PROJECT_VERSION: *"\{0,1\}\([0-9]*\).*/\1/p' project.yml | head -1)
APP="build/Headphone Dial.app"
rm -rf build/*.app(N)
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O ${=SWIFT_FLAGS} -parse-as-library -swift-version 5 \
  -target "$(uname -m)-apple-macos14.0" \
  -framework IOBluetooth -framework SwiftUI -framework AppKit -framework CoreAudio -framework AudioToolbox \
  Sources/*.swift Shared/*.swift -o "$APP/Contents/MacOS/$PRODUCT"
sed -e "s/\$(PRODUCT_NAME)/$PRODUCT/; s/\$(EXECUTABLE_NAME)/$PRODUCT/; s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$BUNDLE_ID/" \
    -e "s/\$(MARKETING_VERSION)/${VERSION:-1.0}/; s/\$(CURRENT_PROJECT_VERSION)/${BUILD_NUM:-1}/; s/\$(MACOSX_DEPLOYMENT_TARGET)/14.0/" \
    Info.plist > "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns Resources/PrivacyInfo.xcprivacy "$APP/Contents/Resources/"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
ENT=()
[ "${SANDBOX:-1}" = "1" ] && ENT=(--entitlements HeadphoneControl.entitlements)
codesign --force --sign - $ENT -r="designated => identifier \"$BUNDLE_ID\"" "$APP"
echo "Built: $APP (bundle id $BUNDLE_ID, sandbox ${SANDBOX:-1})"
