#!/usr/bin/env bash
# La version iPhone pour App Store Connect, compilée sur le Mac. Repris d'Unfried (scripts/release-ios.sh).
#
# Pas d'EAS : la cité exportée, un prebuild propre, puis xcodebuild archive et exportArchive. La signature
# est automatique, par le compte Apple connecté dans Xcode (Réglages > Comptes), comme « Distribute » dans
# l'Organizer. L'archive reste dans ~/Library/Developer/Xcode/Archives, l'Organizer la montre.
#
# La version et le numéro de build viennent d'app.json (expo.version, expo.ios.buildNumber) : monter
# buildNumber avant chaque envoi. Ensuite, choisir la compilation dans App Store Connect (TestFlight, ou la
# page de la version) : rien ne part aux testeurs externes ni en validation sans le oui de Steven.
#
#   npm run release:ios                    archive, vérifie et envoie à App Store Connect
#   npm run release:ios -- --no-upload     archive et vérifie seulement, l'.ipa reste sur le Mac
#   npm run release:ios -- --dev-tools     garde les outils de test (pour un essai, jamais pour le store)
set -euo pipefail
cd "$(dirname "$0")/.."

UPLOAD=1
DEV_TOOLS=0
for arg in "$@"; do
  case "$arg" in
    --no-upload) UPLOAD=0 ;;
    --dev-tools) DEV_TOOLS=1 ;;
    *) echo "Option inconnue : $arg"; exit 1 ;;
  esac
done

# Xcode 27 ou plus : à partir d'avril 2027, App Store Connect refuse une compilation faite avec un SDK iOS
# plus ancien (ITMS-90725).
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
# Le .env (clés PostHog) est lu par Expo au moment d'empaqueter le JavaScript. Une valeur déjà posée ici
# passe devant celle du .env : les outils de test sont donc coupés quoi qu'il dise.
export EXPO_PUBLIC_DEV_TOOLS=$DEV_TOOLS
[ -f .env ] || echo "Attention : pas de .env, la version partira sans statistiques (PostHog)."

VERSION=$(node -p "require('./app.json').expo.version")
BUILD=$(node -p "require('./app.json').expo.ios.buildNumber")
ARCHIVE="$HOME/Library/Developer/Xcode/Archives/$(date +%F)/Calamity $VERSION ($BUILD).xcarchive"
echo "Calamity $VERSION ($BUILD) pour iPhone"

bash scripts/sync-godot.sh ios
npx expo prebuild --platform ios --clean

xcodebuild -quiet \
  -workspace ios/Calamity.xcworkspace -scheme Calamity -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates archive

bash scripts/verify-ios-archive.sh "$ARCHIVE"

EXPORT_DIR=$(mktemp -d)
if [ "$UPLOAD" = 1 ]; then
  trap 'rm -rf "$EXPORT_DIR"' EXIT
  DESTINATION=upload
else
  DESTINATION=export
fi
cat > "$EXPORT_DIR/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$DESTINATION</string>
  <key>teamID</key><string>8ZQMS8B2G4</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <!-- Le numéro de build est celui d'app.json. Xcode n'en choisit jamais un autre. -->
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST

xcodebuild -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$EXPORT_DIR/ExportOptions.plist" \
  -exportPath "$EXPORT_DIR/out" -allowProvisioningUpdates

echo
if [ "$UPLOAD" = 1 ]; then
  echo "Calamity $VERSION ($BUILD) envoyée. App Store Connect la traite pendant quelques minutes."
else
  echo "Calamity $VERSION ($BUILD) prête, pas envoyée : $EXPORT_DIR/out"
fi
