#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
# Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
"""Pruebas del amplificador (dsp.c) sin tocar ninguna bocina: techo, fidelidad, distorsión y basura."""
import subprocess, sys, time, os
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); F = os.path.join(AQUI, "filtro")
fallas = 0
def pasa(x, g, fs=48000, bloque=512):
    ch = 1 if x.ndim == 1 else x.shape[1]
    r = subprocess.run([F, str(g), str(fs), str(ch), str(bloque)], input=x.astype("<f4").tobytes(), capture_output=True, check=True)
    y = np.frombuffer(r.stdout, "<f4"); return y if ch == 1 else y.reshape(-1, ch)
def ok(nombre, cond, extra=""):
    global fallas; fallas += (not cond); print(("  ✓ " if cond else "  ✗ ") + nombre + ("  " + extra if extra else ""))
dB = lambda v: 20*np.log10(max(float(v), 1e-12))
def thdn(y, f, fs):                      # residuo tras quitar la fundamental
    n = len(y); t = np.arange(n)/fs; A = np.c_[np.sin(2*np.pi*f*t), np.cos(2*np.pi*f*t), np.ones(n)]
    c, *_ = np.linalg.lstsq(A, y, rcond=None); return dB(np.std(y-A@c)/np.std(A@c))
rng = np.random.default_rng(7); TECHO = 0.8912509
print("Techo (-1 dBFS): nunca se rebasa")
for fs in (44100, 48000, 96000):
    peor = 0
    for g in (1, 1.2, 2, 4, 6, 8):
        n = fs*3; t = np.arange(n)/fs
        for x in (rng.uniform(-1, 1, n), np.sin(2*np.pi*60*t), np.sign(np.sin(2*np.pi*90*t)), (rng.random(n) > .9995)*1.0, np.sin(2*np.pi*997*t)*(np.sin(2*np.pi*3*t) > 0), rng.standard_normal(n)*.3):
            peor = max(peor, np.abs(pasa(np.clip(x, -1, 1), g, fs)).max())
    ok(f"{fs} Hz", peor <= TECHO*1.00002, f"peor pico {dB(peor):.3f} dBFS")
print("Fidelidad: por debajo del techo solo multiplica")
t = np.arange(48000*3)/48000; x = .2*np.sin(2*np.pi*440*t)
for g in (1, 2, 4):
    y = pasa(x*(.5 if g == 4 else 1), g); la = 192; d = y[la+4800:]-(x*(.5 if g == 4 else 1)*g)[4800:-la]; ok(f"ganancia {g}", np.abs(d).max() < 2e-6, f"error máximo {dB(np.abs(d).max()):.0f} dB, retraso {la/48:.0f} ms")
print("Estéreo: los dos lados bajan juntos (la imagen no se mueve)")
s = np.c_[.55*np.sin(2*np.pi*300*t), .055*np.sin(2*np.pi*300*t)]
for g, tol in ((1.5, .01), (4, 1.3), (6, 2.0)):     # más arriba, el recorte afila solo el lado fuerte: menos de 2 dB
    y = pasa(s, g); d = abs(dB(np.std(y[9600:, 0])/np.std(y[9600:, 1]))-20); ok(f"ganancia {g}", d < tol, f"se mueve {d:.2f} dB (tolerancia {tol})")
print("Distorsión de un tono puro fuerte (-3 dBFS), que es el peor caso: limpio hasta x1.5, y luego sube poco a poco")
for f in (50, 100, 440, 1000, 5000):
    v = [thdn(pasa(.708*np.sin(2*np.pi*f*t), g)[48000:], f, 48000) for g in (1.5, 2, 3, 4, 6)]; ok(f"{f} Hz", v[0] < -40 and v[1] < -28 and v[4] < -16, "x1.5 %.0f · x2 %.0f · x3 %.0f · x4 %.0f · x6 %.0f dB" % tuple(v))
print("Robustez")
b = .1*np.sin(2*np.pi*440*t); b[1000] = np.nan; b[2000] = np.inf; b[3000] = -np.inf; b[4000] = 1e30; y = pasa(b, 4); ok("NaN / infinito / basura no salen", np.isfinite(y).all() and np.abs(y).max() <= TECHO)
z = rng.uniform(-1, 1, 48000); ok("mismo resultado con bloques de 512 y de 64", np.array_equal(pasa(z, 5, bloque=512), pasa(z, 5, bloque=64)))
s = rng.uniform(-1, 1, (48000*60, 2)).astype("f4"); t0 = time.time(); pasa(s, 4); dt = time.time()-t0; ok("velocidad", dt < 6, f"60 s de audio en {dt:.2f} s ({dt/60*100:.1f} % de un núcleo)")
print("TODO BIEN" if not fallas else f"{fallas} FALLAS"); sys.exit(bool(fallas))
