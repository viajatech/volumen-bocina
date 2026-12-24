// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
#include "dsp.h"
#include <math.h>
#include <string.h>

static float coef(double fs, double ms) { return (float)(1.0 - exp(-1.0 / (fs * ms / 1000.0))); }

// Recorte suave de los golpes: 0 dB hasta x1.5 (sonido intacto) y crece hasta 3 dB en x6. Con música que
// ya viene fuerte da ~2-3 dB más que el limitador solo, a cambio de un poco de aspereza; medido con prueba_dsp.py.
static float recorte_db(float ganancia) {
    if (ganancia <= 1.5f) return 0;
    float r = (20 * log10f(ganancia) - 3.52f) * 0.249f;
    return r > 3 ? 3 : r;
}

void dsp_iniciar(Dsp *d, double fs, int canales, float ganancia_inicial) {
    memset(d, 0, sizeof *d);
    if (fs < 8000) fs = 48000;
    d->canales = canales < 1 ? 1 : canales > DSP_CANALES_MAX ? DSP_CANALES_MAX : canales;
    int la = (int)lround(fs * 0.004);
    if (la > DSP_ADELANTO_MAX) la = DSP_ADELANTO_MAX;
    if (la < 8) la = 8;
    d->la = la;
    d->a = la / 2 + 1;                  // a + b - 2 = la: el promedio nunca ve más allá de la
    d->b = la - d->a + 2;               // anticipación, y por eso el techo queda garantizado
    d->techo = 0.8912509f;              // -1 dBFS: deja aire para los picos entre muestras
    d->k_gan        = coef(fs, 40);
    d->k_rapida     = coef(fs, 70);
    d->k_lenta_baja = coef(fs, 100);
    d->k_lenta_sube = coef(fs, 1000);
    d->gan = ganancia_inicial;
    d->k_entrada = coef(fs, 250);       // la primera subida es más lenta: el volumen crece, no brinca
    d->entrando = 1;
    d->env_r = d->env_l = 1;
    d->dq_cap = la + 2;
    for (int i = 0; i < d->a; i++) d->fir1[i] = 1;
    for (int i = 0; i < d->b; i++) d->fir2[i] = 1;
    d->suma1 = d->a; d->suma2 = d->b;
}

DspMedida dsp_procesar(Dsp *d, const float *ent, int can_ent, float *sal, int can_sal,
                       int cuadros, float ganancia) {
    DspMedida m = {0, 0, 0, 1};
    const int nc = d->canales, la = d->la, cap = d->dq_cap;
    if (!(ganancia >= 0 && ganancia <= 64)) ganancia = 1;
    // El limitador apunta a `alto`; lo que quede entre `rodilla` y `alto` se redondea hasta caber en el techo.
    const float techo = d->techo, rdb = recorte_db(d->gan > ganancia ? d->gan : ganancia);
    const float alto = techo * powf(10, rdb / 20), rodilla = techo * powf(10, -rdb / 20);
    const float alcance = techo - rodilla, ancho = alto - rodilla, expo = alcance > 0 ? ancho / alcance : 1;
    if (d->entrando && fabsf(ganancia - d->gan) < 0.02f * ganancia) d->entrando = 0;
    for (int k = 0; k < cuadros; k++) {
        d->gan += (ganancia - d->gan) * (d->entrando ? d->k_entrada : d->k_gan);

        float x[DSP_CANALES_MAX], pico = 0;
        for (int c = 0; c < nc; c++) {
            float v = ent[k * can_ent + (c < can_ent ? c : can_ent - 1)];
            if (!(fabsf(v) < 1e4f)) v = 0;                      // NaN, infinito o basura
            if (fabsf(v) > m.pico_ent) m.pico_ent = fabsf(v);
            v *= d->gan;
            x[c] = v;
            if (fabsf(v) > pico) pico = fabsf(v);
        }

        // Cuánto habría que bajar para que este cuadro quepa, y el mínimo de la ventana.
        float r = pico > alto ? alto / pico : 1.0f;
        while (d->dq_n) {
            int u = (d->dq_ini + d->dq_n - 1) % cap;
            if (d->dq_v[u] < r) break;
            d->dq_n--;
        }
        int u = (d->dq_ini + d->dq_n) % cap;
        d->dq_v[u] = r; d->dq_i[u] = d->n; d->dq_n++;
        if (d->dq_i[d->dq_ini] < d->n - la) { d->dq_ini = (d->dq_ini + 1) % cap; d->dq_n--; }
        d->n++;
        const float min = d->dq_v[d->dq_ini];

        // Dos recuperaciones: un golpe suelto se recupera rápido; un pasaje fuerte, despacio.
        d->env_r = min < d->env_r ? min : d->env_r + (min - d->env_r) * d->k_rapida;
        d->env_l += (min - d->env_l) * (min < d->env_l ? d->k_lenta_baja : d->k_lenta_sube);
        const float e = d->env_r < d->env_l ? d->env_r : d->env_l;

        d->suma1 += e - d->fir1[d->p1];  d->fir1[d->p1] = e;
        if (++d->p1 == d->a) d->p1 = 0;
        const float s1 = (float)(d->suma1 / d->a);
        d->suma2 += s1 - d->fir2[d->p2]; d->fir2[d->p2] = s1;
        if (++d->p2 == d->b) d->p2 = 0;
        const float g = (float)(d->suma2 / d->b);
        if (g < m.reduccion) m.reduccion = g;

        float *ret = d->linea[d->pos];
        for (int c = 0; c < can_sal; c++) {
            float y = c < nc ? ret[c] * g : 0, ay = fabsf(y);
            if (ay > rodilla) {
                float z = alcance > 0 ? (ay - rodilla) / ancho : 1;
                ay = z < 1 ? rodilla + alcance * (1 - powf(1 - z, expo)) : techo;
                y = y < 0 ? -ay : ay;
            }
            sal[k * can_sal + c] = y;
            if (fabsf(y) > m.pico_sal) m.pico_sal = fabsf(y);
            m.energia_sal += y * y;
        }
        for (int c = 0; c < nc; c++) ret[c] = x[c];
        if (++d->pos == la) d->pos = 0;
    }
    if (cuadros > 0 && can_sal > 0) m.energia_sal /= (float)(cuadros * can_sal);
    return m;
}
