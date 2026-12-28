#!/bin/bash
# ipa.sh projet.tar sortie.ipa : compile l'application iPhone sur un Mac, sans signature. Celui qui l'installe la signe avec son
# propre identifiant Apple (Sideloadly, AltStore), ou le propriétaire avec le sien le jour où il passe par TestFlight.
set -eo pipefail
T=$(mktemp -d); tar -C "$T" -xf "$1"; D=$T/ios; S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
xcodebuild -version
xcodebuild -project "$D/LivingLands.xcodeproj" -scheme LivingLands -configuration Release -sdk iphoneos -destination "generic/platform=iOS" -derivedDataPath "$T/dd" \
	CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" CODE_SIGN_ENTITLEMENTS="" DEVELOPMENT_TEAM="" build 2>&1 | tee "$T/xcode.log" | grep -E "error|warning: .*(sign|entitle)|BUILD|^\*\*" | head -40 || true
APP=$(find "$T/dd/Build/Products" -maxdepth 2 -name "*.app" | head -1)
if [ -z "$APP" ]; then tail -60 "$T/xcode.log"; exit 1; fi
mkdir -p "$T/p/Payload" && cp -R "$APP" "$T/p/Payload/"
(cd "$T/p" && zip -qry "$S" Payload)
ls -la "$S"; unzip -l "$S" | tail -1
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" -c "Print :CFBundleDisplayName" -c "Print :MinimumOSVersion" "$APP/Info.plist"
lipo -info "$APP/LivingLands"
