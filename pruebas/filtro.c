// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// filtro — pasa audio crudo (float32 intercalado, stdin→stdout) por el mismo dsp.c de la app.
// uso: filtro ganancia fs canales [bloque]
#include "../fuente/dsp.h"
#include <stdio.h>
#include <stdlib.h>
int main(int c, char **v) {
    if (c < 4) { fprintf(stderr, "uso: filtro ganancia fs canales [bloque]\n"); return 2; }
    float g = atof(v[1]); double fs = atof(v[2]); int ch = atoi(v[3]), bl = c > 4 ? atoi(v[4]) : 512;
    static Dsp d; dsp_iniciar(&d, fs, ch, g);
    float *e = malloc(sizeof(float) * bl * ch), *s = malloc(sizeof(float) * bl * ch);
    size_t n; while ((n = fread(e, sizeof(float) * ch, bl, stdin)) > 0) {
        dsp_procesar(&d, e, ch, s, ch, (int)n, g); fwrite(s, sizeof(float) * ch, n, stdout);
    }
    return 0;
}
