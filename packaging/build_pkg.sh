#!/bin/bash
# Build the installer package build/ZicoxCC4-<version>.pkg from the outputs of `make`.
# Run through `make pkg`. The version is CFBundleShortVersionString in src/Info.plist.
#
# Unsigned by default. To sign with a Developer ID Installer certificate:
#   make pkg SIGN_ID="Developer ID Installer: Your Name (TEAMID)"
set -euo pipefail
umask 022
cd "$(dirname "$0")/.."

ID=com.zicox.cc4.driver
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' src/Info.plist)
OUT=build/pkg
ROOT=$OUT/root
PKG=build/ZicoxCC4-$VERSION.pkg

for f in build/rastertozicox build/ZicoxBluetooth.app/Contents/MacOS/zicox-btrelay build/zicoxctl ppd/Zicox_CC4.ppd \
         build/ZicoxPaper.prefPane/Contents/MacOS/ZicoxPaper; do
  [ -f "$f" ] || { echo "missing $f - run 'make' first" >&2; exit 1; }
done

rm -rf "$OUT" "$PKG"
mkdir -p "$OUT"

# Payload, laid out as it is installed (relative to /).
Z=$ROOT/Library/Printers/Zicox
install -d "$Z/Filter" "$Z/bin" "$ROOT/Library/Printers/PPDs/Contents/Resources" "$ROOT/Library/LaunchAgents" \
           "$ROOT/Library/PreferencePanes"
install -m 755 build/rastertozicox "$Z/Filter/rastertozicox"
install -m 755 build/zicoxctl "$Z/bin/zicoxctl"
install -m 755 uninstall.sh "$Z/uninstall.sh"
# The PPDs of all models (queues for models other than the CC4: ./install.sh --model MODEL).
for ppd in ppd/Zicox_*.ppd; do
  install -m 644 "$ppd" "$ROOT/Library/Printers/PPDs/Contents/Resources/$(basename "$ppd")"
done
install -m 644 packaging/com.zicox.btrelay.plist "$ROOT/Library/LaunchAgents/com.zicox.btrelay.plist"
ditto build/ZicoxBluetooth.app "$Z/ZicoxBluetooth.app"
ditto build/ZicoxPaper.prefPane "$ROOT/Library/PreferencePanes/ZicoxPaper.prefPane"
xattr -cr "$ROOT"
codesign --verify --strict "$Z/ZicoxBluetooth.app"
codesign --verify --strict "$ROOT/Library/PreferencePanes/ZicoxPaper.prefPane"

# Always install the app at its fixed path (by default Installer follows a bundle that was moved),
# and replace it even if the installed copy has a higher version.
pkgbuild --analyze --root "$ROOT" "$OUT/component.plist" >/dev/null
n=$(grep -c '<key>RootRelativeBundlePath</key>' "$OUT/component.plist" || true)
for ((i = 0; i < n; i++)); do
  plutil -replace "$i.BundleIsRelocatable" -bool NO "$OUT/component.plist"
  plutil -replace "$i.BundleIsVersionChecked" -bool NO "$OUT/component.plist"
done

chmod 755 packaging/scripts/preinstall packaging/scripts/postinstall
pkgbuild --root "$ROOT" --component-plist "$OUT/component.plist" --scripts packaging/scripts \
         --identifier "$ID" --version "$VERSION" --install-location / \
         "$OUT/component-raw.pkg"

# Files made on current macOS carry com.apple.provenance, which cannot be removed; pkgbuild stores
# it as AppleDouble "._name" entries that the BOM records as real paths (e.g. /._Library). Rebuild
# the payload and BOM without them.
E=$OUT/expanded
pkgutil --expand "$OUT/component-raw.pkg" "$E"
lsbom "$E/Bom" | grep -v '/\._' > "$OUT/bom.txt"
rm -f "$E/Bom" "$E/Scripts"/._*
mkbom -i "$OUT/bom.txt" "$E/Bom"
(cd "$ROOT" && find . | COPYFILE_DISABLE=1 cpio -o --format odc -R 0:0 2>/dev/null) | gzip -9 > "$E/Payload"
sed -i '' "s/numberOfFiles=\"[0-9]*\"/numberOfFiles=\"$(wc -l < "$OUT/bom.txt" | tr -d ' ')\"/" "$E/PackageInfo"
pkgutil --flatten "$E" "$OUT/ZicoxCC4-component.pkg"
if pkgutil --payload-files "$OUT/ZicoxCC4-component.pkg" | grep -q '/\._'; then
  echo "AppleDouble entries are still in the payload" >&2; exit 1
fi

sed -e "s/@VERSION@/$VERSION/g" -e "s/@ID@/$ID/g" packaging/Distribution.xml > "$OUT/Distribution.xml"
SIGN=()
[ -n "${SIGN_ID:-}" ] && SIGN=(--sign "$SIGN_ID")
productbuild --distribution "$OUT/Distribution.xml" --resources packaging/resources \
             --package-path "$OUT" ${SIGN[@]+"${SIGN[@]}"} "$PKG"

echo "==> $PKG"
