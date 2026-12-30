#!/bin/bash
# Ajoute au projet le module de paiement de Google Play (Godot Google Play Billing, officiel), pour la version du magasin seulement.
# L'APK donnée de la main à la main et la version web n'en ont pas : la Galerie s'y visite, et rien ne s'y vend.
# La version est épinglée, et le fichier vérifié avant d'être ouvert.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=3.2.0
SOMME=1eb70c6dc67d3668623c921ee3b199329fc8a5c28cb9c558ce5d66f8c55d8bb9
ZIP=$(mktemp --suffix=.zip)
curl -fsSL --retry 3 --max-time 120 -o "$ZIP" "https://github.com/godot-sdk-integrations/godot-google-play-billing/releases/download/$VERSION/GodotGooglePlayBilling.zip"
echo "$SOMME  $ZIP" | sha256sum -c -
unzip -q -o "$ZIP" 'addons/*' -d .
rm -f "$ZIP"
test -s addons/GodotGooglePlayBilling/bin/release/GodotGooglePlayBilling-release.aar
grep -q '^\[editor_plugins\]' project.godot || printf '\n[editor_plugins]\n\nenabled=PackedStringArray("res://addons/GodotGooglePlayBilling/plugin.cfg")\n' >> project.godot
echo "Module de paiement $VERSION en place."
