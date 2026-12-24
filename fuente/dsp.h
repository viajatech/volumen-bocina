// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// dsp.h — amplificador con limitador de anticipación («Volumen Bocina»)
//
// Sube el nivel y garantiza que la salida nunca pase del techo (-1 dBFS), que es lo que evita
// que el sonido truene. C puro, sin memoria dinámica ni candados: corre en el hilo de audio.
#ifndef DSP_H
#define DSP_H
#include <stdint.h>

#define DSP_CANALES_MAX   8
#define DSP_ADELANTO_MAX  1024          // alcanza para 4 ms hasta 192 kHz

typedef struct {
    int    canales, la, a, b;           // anticipación y largos de los dos promedios, en muestras
    float  techo;
    float  k_gan, k_entrada, k_rapida, k_lenta_baja, k_lenta_sube;
    int    entrando;
    float  gan;                         // ganancia ya suavizada
    float  linea[DSP_ADELANTO_MAX][DSP_CANALES_MAX];
    int    pos;
    float   dq_v[DSP_ADELANTO_MAX + 2]; // cola monótona: mínimo deslizante
    int64_t dq_i[DSP_ADELANTO_MAX + 2];
    int    dq_ini, dq_n, dq_cap;
    int64_t n;
    float  env_r, env_l;                // recuperación rápida (golpes) y lenta (pasajes fuertes)
    float  fir1[DSP_ADELANTO_MAX + 2], fir2[DSP_ADELANTO_MAX + 2];
    double suma1, suma2;
    int    p1, p2;
} Dsp;

typedef struct { float pico_ent, pico_sal, energia_sal, reduccion; } DspMedida;  // por bloque

void dsp_iniciar(Dsp *d, double fs, int canales, float ganancia_inicial);

// ent/sal intercalados. `ganancia` es lineal (1 = sin cambio). Devuelve las medidas del bloque.
DspMedida dsp_procesar(Dsp *d, const float *ent, int can_ent, float *sal, int can_sal,
                       int cuadros, float ganancia);
#endif
