#!/bin/bash
# SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
# Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
# Compila las herramientas de prueba. Nada de esto va dentro de la app.
set -e; cd "$(dirname "$0")"
F=(-fobjc-arc -O2 -Wall -Wextra -Wno-unused-parameter -mmacosx-version-min=14.4 -framework Foundation -framework CoreAudio)
clang "${F[@]}" ../fuente/motor.m ../fuente/dsp.c banco.m -o banco
clang "${F[@]}" -DSEG_REPOSO=2.0 ../fuente/motor.m ../fuente/dsp.c banco.m -o banco_corto   # reposo a los 2 s, para probarlo rápido
clang "${F[@]}" -DPRUEBA_CIEGO ../fuente/motor.m ../fuente/dsp.c banco.m -o banco_ciego                  # como si faltara el permiso: solo le llegan ceros
clang "${F[@]}" ../fuente/motor.m ../fuente/dsp.c ciclos.m -o ciclos
for x in tono duplex espia; do clang "${F[@]}" $x.m -o $x; done
clang -O2 -Wall -Wextra -mmacosx-version-min=14.4 ../fuente/dsp.c filtro.c -o filtro
echo compilado
