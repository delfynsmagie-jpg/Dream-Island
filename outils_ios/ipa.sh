#!/bin/bash
# ipa.sh projet.tar sortie.ipa : compile l'application iPhone sur un Mac, sans signature. Celui qui l'installe la signe avec son
# propre identifiant Apple (Sideloadly, AltStore), ou le propriétaire avec le sien le jour où il passe par TestFlight.
set -eo pipefail
T=$(mktemp -d); tar -C "$T" -xf "$1"; D=$T/ios; S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
# la bibliothèque de Godot pour les vrais iPhone vient de l'iOS 26 : avec un Xcode plus ancien, l'assemblage échoue
NEUF=$(ls -d /Applications/Xcode_26*.app 2>/dev/null | grep -v -i beta | sort -V | tail -1 || true)
if [ -n "$NEUF" ]; then export DEVELOPER_DIR="$NEUF/Contents/Developer"; fi
xcodebuild -version; xcrun --sdk iphoneos --show-sdk-version
xcodebuild -project "$D/LivingLands.xcodeproj" -scheme LivingLands -configuration Release -sdk iphoneos -destination "generic/platform=iOS" -derivedDataPath "$T/dd" \
	CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" CODE_SIGN_ENTITLEMENTS="" DEVELOPMENT_TEAM="" build > "$T/xcode.log" 2>&1 || true
APP=$(find "$T/dd/Build/Products" -maxdepth 2 -name "*.app" | head -1)
if ! grep -q "BUILD SUCCEEDED" "$T/xcode.log" || [ ! -f "$APP/LivingLands" ]; then
	echo "::group::Pourquoi"; grep -n -A12 -E "error:|Undefined symbols|ld: " "$T/xcode.log" | cut -c1-400 | tail -120; tail -30 "$T/xcode.log" | cut -c1-600; echo "::endgroup::"
	echo "La compilation a échoué."; exit 1
fi
mkdir -p "$T/p/Payload" && cp -R "$APP" "$T/p/Payload/"
(cd "$T/p" && zip -qry "$S" Payload)
ls -la "$S"; unzip -l "$S" | tail -1
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" -c "Print :CFBundleDisplayName" -c "Print :MinimumOSVersion" "$APP/Info.plist"
lipo -info "$APP/LivingLands"
# ce qu'il y a dedans : le jeu, son icône, sa page d'accueil, et rien qui cloche
unzip -l "$S" | awk '{print $1, $4}' | sort -rn | head -14
