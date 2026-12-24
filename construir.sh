#!/bin/bash
# SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
# Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
# Arma «Volumen Bocina.app» en la carpeta que se le diga (por omisión, ./armada). No instala nada ni toca el sistema.
# Solo pide las Command Line Tools de Apple (xcode-select --install); no hace falta Xcode.
set -euo pipefail
cd "$(dirname "$0")"
DEST="${1:-armada}"; mkdir -p "$DEST"; DEST="$(cd "$DEST" && pwd)"
APP="$DEST/Volumen Bocina.app"; OBRA="$(mktemp -d "${TMPDIR:-/tmp}/volumen-bocina.XXXXXX")"
MIN=14.4

clang -fobjc-arc -O2 -Wall -Wextra -Wno-unused-parameter -mmacosx-version-min=$MIN -c fuente/motor.m -o "$OBRA/motor.o"
clang -O2 -Wall -Wextra -mmacosx-version-min=$MIN -c fuente/dsp.c -o "$OBRA/dsp.o"
swiftc -swift-version 5 -O -target arm64-apple-macosx$MIN -import-objc-header fuente/puente.h fuente/*.swift "$OBRA"/*.o -framework CoreAudio -o "$OBRA/VolumenBocina"

swiftc -swift-version 5 -target arm64-apple-macosx$MIN herramientas/icono.swift -o "$OBRA/icono" && "$OBRA/icono" "$OBRA/1024.png"
mkdir -p "$OBRA/Icono.iconset"
# Sin las versiones de 16 y 32 px: macOS 26+ les pone un marco gris; así reduce la grande y se ve completo.
sips -z 64 64 "$OBRA/1024.png" --out "$OBRA/Icono.iconset/icon_32x32@2x.png" >/dev/null
for t in 128 256 512; do
  sips -z $t $t "$OBRA/1024.png" --out "$OBRA/Icono.iconset/icon_${t}x${t}.png" >/dev/null
  sips -z $((t*2)) $((t*2)) "$OBRA/1024.png" --out "$OBRA/Icono.iconset/icon_${t}x${t}@2x.png" >/dev/null
done

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
iconutil -c icns "$OBRA/Icono.iconset" -o "$APP/Contents/Resources/Icono.icns"
cp fuente/Info.plist "$APP/Contents/Info.plist"; printf 'APPL????' > "$APP/Contents/PkgInfo"
cp "$OBRA/VolumenBocina" "$APP/Contents/MacOS/VolumenBocina"
xattr -cr "$APP"
codesign --force --sign - --identifier com.jettrendy.volumen-bocina "$APP" 2>/dev/null
codesign --verify --strict "$APP"
echo "armada: $APP"
