#!/bin/bash
# SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
# Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
# Corre todas las pruebas (~40 s) sin que suene nada: usa como lazo el dispositivo virtual que instala Microsoft Teams.
# Se puede correr con Volumen Bocina abierta.
cd "$(dirname "$0")" || exit 1
./compilar.sh || exit 1
O=$(mktemp -d "${TMPDIR:-/tmp}/vb-modelo.XXXXXX"); M=(-mmacosx-version-min=14.4 -O2)
clang -fobjc-arc "${M[@]}" -c ../fuente/motor.m -o "$O/motor.o" && clang "${M[@]}" -c ../fuente/dsp.c -o "$O/dsp.o" &&
swiftc -swift-version 5 -target arm64-apple-macosx14.4 -parse-as-library -import-objc-header ../fuente/puente.h ../fuente/{Audio,Permiso,Modelo}.swift prueba_modelo.swift "$O"/*.o -framework CoreAudio -o prueba_modelo || exit 1
# La del amplificador no usa audio: corre a la vez. Las otras dos comparten el lazo y van una tras otra.
f=0; python3 prueba_dsp.py > "$O/dsp.txt" 2>&1 & D=$!
for p in "python3 prueba_motor.py" "./prueba_modelo"; do echo; echo "───── $p"; $p || f=1; done
wait $D || f=1; echo; echo "───── python3 prueba_dsp.py"; cat "$O/dsp.txt"
echo; [ $f = 0 ] && echo "AUTOPRUEBA: TODO BIEN" || echo "AUTOPRUEBA: HAY FALLAS"; exit $f
