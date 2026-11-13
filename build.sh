#!/bin/bash
# Sagitta'yı derler ve "build/Sagitta.app" olarak paketler.
#   ./build.sh            → sadece derle
#   ./build.sh --install  → derle ve /Applications/Sagitta.app olarak kur
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/Sagitta.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Yazi "$APP/Contents/MacOS/Sagitta"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# Tuş sesleri ve yazı tipleri (yalnızca gerekli dosyalar; .DS_Store vb. girmesin)
rsync -a --exclude '.DS_Store' Resources/Sounds/ "$APP/Contents/Resources/Sounds/"
rsync -a --exclude '.DS_Store' Resources/Docs/ "$APP/Contents/Resources/Docs/"
rsync -a --exclude '.DS_Store' Resources/Fonts/ "$APP/Contents/Resources/Fonts/"
rsync -a --exclude '.DS_Store' --exclude parts --exclude '*.md' Resources/Lang/ "$APP/Contents/Resources/Lang/"
[[ -f Resources/Sagitta.icns ]] && cp Resources/Sagitta.icns "$APP/Contents/Resources/Sagitta.icns"
codesign --force --sign - "$APP" >/dev/null 2>&1
echo "Hazır: $(pwd)/$APP"

if [[ "${1:-}" == "--install" ]]; then
    osascript -e 'tell application id "com.kemal.sagitta" to quit' >/dev/null 2>&1 || true
    pkill -x Sagitta 2>/dev/null || true
    rm -rf "/Applications/Sagitta.app"
    cp -R "$APP" "/Applications/Sagitta.app"
    touch "/Applications/Sagitta.app"
    echo "Kuruldu: /Applications/Sagitta.app"
    if [[ -d "/Applications/Yazı.app" ]]; then
        echo "Eski Yazı.app hâlâ duruyor. Ayarların Sagitta'ya taşınır; Sagitta'yı açıp denedikten sonra kaldırmak için:"
        echo "  osascript -e 'tell application id \"com.kemal.yazi\" to quit'; rm -rf \"/Applications/Yazı.app\""
    fi
fi
