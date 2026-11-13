#!/bin/bash
# Yazı'yı derler ve "build/Yazı.app" olarak paketler.
#   ./build.sh            → sadece derle
#   ./build.sh --install  → derle ve /Applications/Yazı.app olarak kur
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/Yazı.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Yazi "$APP/Contents/MacOS/Yazi"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# Tuş sesleri ve yazı tipleri (yalnızca gerekli dosyalar; .DS_Store vb. girmesin)
rsync -a --exclude '.DS_Store' Resources/Sounds/ "$APP/Contents/Resources/Sounds/"
rsync -a --exclude '.DS_Store' Resources/Docs/ "$APP/Contents/Resources/Docs/"
rsync -a --exclude '.DS_Store' Resources/Fonts/ "$APP/Contents/Resources/Fonts/"
[[ -f Resources/Yazi.icns ]] && cp Resources/Yazi.icns "$APP/Contents/Resources/Yazi.icns"
codesign --force --sign - "$APP" >/dev/null 2>&1
echo "Hazır: $(pwd)/$APP"

if [[ "${1:-}" == "--install" ]]; then
    osascript -e 'tell application id "com.kemal.yazi" to quit' >/dev/null 2>&1 || true
    pkill -x Yazi 2>/dev/null || true
    rm -rf "/Applications/Yazı.app"
    cp -R "$APP" "/Applications/Yazı.app"
    touch "/Applications/Yazı.app"
    echo "Kuruldu: /Applications/Yazı.app"
fi
