#!/bin/bash
# Sagitta'yı dağıtıma hazır bir DMG olarak paketler: build/Sagitta-<sürüm>.dmg
#
#   ./scripts/package_dmg.sh
#
# İsteğe bağlı ortam değişkenleri:
#   DEVELOPER_ID   "Developer ID Application: Ad Soyad (TAKIMID)" — varsa uygulama ve DMG bununla
#                  imzalanır (hardened runtime + zaman damgası). Yoksa ad-hoc imza atılır.
#   NOTARY_PROFILE `xcrun notarytool store-credentials` ile kaydedilmiş anahtar zinciri profili —
#                  varsa (ve DEVELOPER_ID de varsa) DMG Apple'a noter onayına gönderilir ve zımbalanır.
#   DMG_BACKGROUND DMG penceresi için arka plan görseli (varsayılan: Resources/dmg-background.png, yoksa düz).
#   SKIP_BUILD=1   build/Sagitta.app zaten hazırsa yeniden derleme.
#
# Hiçbir şeyi /Applications'a kurmaz.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Sagitta.app"
VOL="Sagitta"

say() { printf '\033[38;5;108m▸\033[0m %s\n' "$*"; }
warn() { printf '\033[38;5;174m!\033[0m %s\n' "$*"; }

# 1) Derle ve paketle (build.sh: release derleme + build/Sagitta.app)
if [[ "${SKIP_BUILD:-}" != "1" ]]; then
    say "Derleniyor (release)…"
    ./build.sh
fi
[[ -d "$APP" ]] || { warn "$APP bulunamadı"; exit 1; }

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist" 2>/dev/null || echo "1.0")
BUILD=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$APP/Contents/Info.plist" 2>/dev/null || echo "1")
DMG="build/Sagitta-$VERSION.dmg"
say "Sürüm $VERSION ($BUILD)"

# 2) İmza
MISSING=()
if [[ -n "${DEVELOPER_ID:-}" ]]; then
    say "Developer ID ile imzalanıyor: $DEVELOPER_ID"
    # İç içe ikili yok; yine de önce iç parçalar, sonra paket.
    find "$APP/Contents" -type f \( -name "*.dylib" -o -perm -111 \) ! -path "*/MacOS/Yazi" -print0 2>/dev/null |
        while IFS= read -r -d '' f; do
            file "$f" | grep -q "Mach-O" && codesign --force --options runtime --timestamp --sign "$DEVELOPER_ID" "$f"
        done
    codesign --force --options runtime --timestamp --sign "$DEVELOPER_ID" "$APP"
    codesign --verify --deep --strict --verbose=2 "$APP"
else
    say "Ad-hoc imzalanıyor (yalnızca bu Mac'te sorunsuz açılır)"
    codesign --force --sign - "$APP"
    MISSING+=("DEVELOPER_ID yok: başka Mac'lerde Gatekeeper uyarı verir. Apple Developer Program'dan bir \"Developer ID Application\" sertifikası gerekir.")
fi

# 3) DMG içeriği: uygulama + /Applications kısayolu (+ isteğe bağlı arka plan)
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/yazi-dmg.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

BG="${DMG_BACKGROUND:-Resources/dmg-background.png}"
rm -f "$DMG"
if [[ -f "$BG" ]]; then
    say "Arka planlı DMG hazırlanıyor…"
    mkdir -p "$STAGE/.background"
    cp "$BG" "$STAGE/.background/arka.png"
    RW="$STAGE.rw.dmg"
    hdiutil create -quiet -srcfolder "$STAGE" -volname "$VOL" -fs HFS+ -format UDRW -ov "$RW"
    MNT=$(hdiutil attach -readwrite -noverify -noautoopen "$RW" | awk -F'\t' '/\/Volumes\//{print $NF; exit}')
    # Finder düzeni: izin yoksa sessizce düz DMG'ye düşer.
    osascript >/dev/null 2>&1 <<EOF || warn "Finder düzeni uygulanamadı (otomasyon izni?); DMG düz görünecek."
tell application "Finder"
    tell disk "$VOL"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {200, 120, 760, 480}
        set opts to the icon view options of container window
        set arrangement of opts to not arranged
        set icon size of opts to 112
        set background picture of opts to file ".background:arka.png"
        set position of item "Sagitta.app" of container window to {150, 180}
        set position of item "Applications" of container window to {410, 180}
        close
    end tell
end tell
EOF
    sync
    hdiutil detach -quiet "$MNT" || hdiutil detach -quiet -force "$MNT"
    hdiutil convert -quiet "$RW" -format UDZO -imagekey zlib-level=9 -o "$DMG"
    rm -f "$RW"
else
    say "DMG hazırlanıyor…"
    hdiutil create -quiet -srcfolder "$STAGE" -volname "$VOL" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov "$DMG"
fi

# 4) DMG imzası ve noter onayı
if [[ -n "${DEVELOPER_ID:-}" ]]; then
    codesign --force --timestamp --sign "$DEVELOPER_ID" "$DMG"
    if [[ -n "${NOTARY_PROFILE:-}" ]]; then
        say "Noter onayına gönderiliyor (birkaç dakika sürebilir)…"
        xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
        xcrun stapler staple "$DMG"
        xcrun stapler validate "$DMG"
        spctl --assess --type open --context context:primary-signature --verbose "$DMG" || true
    else
        MISSING+=("NOTARY_PROFILE yok: DMG imzalı ama noter onaysız; indirilince Gatekeeper yine uyarır. 'xcrun notarytool store-credentials' ile bir profil kaydet.")
    fi
fi

hdiutil verify -quiet "$DMG"
SIZE=$(du -h "$DMG" | cut -f1 | tr -d ' ')
say "Hazır: $(pwd)/$DMG ($SIZE)"

if (( ${#MISSING[@]} )); then
    echo
    warn "Dağıtım için eksikler:"
    for m in "${MISSING[@]}"; do echo "  • $m"; done
fi
