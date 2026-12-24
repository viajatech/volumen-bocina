#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
# Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
"""Prueba el motor de verdad, en silencio: todo pasa por el dispositivo virtual de Teams, cuya salida se puede
leer de regreso (lazo). Ninguna bocina suena. Tarda ~20 s. La Terminal necesita permiso de audio del sistema."""
import os, re, subprocess as sp, sys, tempfile, time
import numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__)))
LAZO, AUX, FS = "MSLoopbackDriverDevice_UID", "BuiltInHeadphoneOutputDevice", 48000
T = tempfile.mkdtemp(prefix="vb-prueba-"); fallas = 0
def ok(n, c, extra=""):
    global fallas; fallas += (not c); print(("  ✓ " if c else "  ✗ ") + n + (f"  ({extra})" if extra else ""), flush=True)
def motor(exe, uid, g, s, *mas): return sp.Popen([f"./{exe}", uid, str(g), str(s), *mas], stdout=sp.PIPE, text=True)
def toca(db, s, hz=1000, total=None): 
    f = f"{T}/{time.time_ns()}.f32"; return f, sp.Popen(["./duplex", LAZO, str(hz), str(db), str(s), str(total or s + .15), f])
def niveles(f, hz=1000):          # pico por ciclo de onda, en dBFS, desde el primer sonido
    x = np.fromfile(f, "<f4"); i = np.flatnonzero(np.abs(x) > 0)
    if not len(i): return np.array([-200.]), 0
    P = FS // hz; x = x[i[0]:i[-1] + 1]; n = len(x) // P
    return 20 * np.log10(np.sqrt((x[:n * P].reshape(n, P) ** 2).mean(1)) * 2 ** .5 + 1e-9), n * P / FS * 1000
def bloqueos(pid):                # cuántas veces ESTE motor impide dormir a la Mac (la app abierta tiene los suyos)
    s = sp.run(["pmset", "-g", "assertions"], capture_output=True, text=True).stdout
    return len(re.findall(r"volumen-bocina[^\n]*\n\s*Created for PID: %d\b" % pid, s))

print("Referencia"); f, p = toca(-20, .6); p.wait(); d, ms = niveles(f)
if d.max() < -100: sys.exit("  El lazo no contesta: ¿sigue instalado Microsoft Teams? Sin él no se puede probar en silencio.")
ok("el lazo devuelve lo que entra", abs(np.median(d) + 20) < .05, f"{np.median(d):.2f} dBFS")

print("Arrancar desde reposo, x2"); m = motor("banco", LAZO, 2, 2.2); time.sleep(.6); f, p = toca(-20, 1); p.wait(); m.wait(); d, ms = niveles(f)
ok("no se pierde ni un pedazo", ms > 990 and d.min() > -25, f"{ms:.0f} de 1000 ms"); ok("sale solo el reforzado, sin eco", abs(np.median(d) + 13.98) < .05, f"{np.median(d):.2f} dBFS, esperado -13.98")

print("La app se cae a media canción"); f, p = toca(-20, 2.4); time.sleep(.6); m = motor("banco", LAZO, 2, 9); time.sleep(1); m.kill(); p.wait(); d, ms = niveles(f)
ok("el sonido normal regresa solo", abs(np.median(d[-300:]) + 20) < .05, f"{np.median(d[-300:]):.2f} dBFS"); ok("sin silencio notable", (d < -60).sum() < 40, f"{(d < -60).sum()} ms en total")

print("Como si faltara el permiso (solo llegan ceros)"); m = motor("banco_ciego", LAZO, 2, 4.4); time.sleep(.4); f, p = toca(-20, 3.6); p.wait(); m.wait(); d, ms = niveles(f)
ok("el vigilante suelta el sonido original", abs(np.median(d[-400:]) + 20) < .05, f"a los {np.argmax(d < -19):.0f} ms")

print("Sonido fuerte, x4"); m = motor("banco", LAZO, 4, 1.6); time.sleep(.5); f, p = toca(-3, .8); p.wait(); m.wait(); pico = 20 * np.log10(np.abs(np.fromfile(f, "<f4")).max())
ok("topa en -1 dBFS", -1.1 < pico < -.98, f"{pico:.2f} dBFS")

print("Reposo (a los 2 s en esta prueba; 20 s en la app)"); m = motor("banco_corto", LAZO, 2, 6); time.sleep(.4); f, p = toca(-20, .5); p.wait(); a = bloqueos(m.pid); time.sleep(3.6); b = bloqueos(m.pid); m.wait()
ok("al callarse todo, deja dormir a la Mac", a > 0 and b == 0, f"bloqueos {a} → {b}")

print("Otras salidas, con el motor puesto en el auxiliar a x6")
abierta = sp.run(["pgrep", "-f", "Volumen Bocina.app/Contents/MacOS"], capture_output=True).returncode == 0
if abierta: s = "abierta"
else: m = motor("banco", AUX, 6, 2, "si-libre"); time.sleep(.5); f, p = toca(-20, .8); p.wait(); s = m.communicate()[0]; d, ms = niveles(f)
if s == "abierta": print("  – Volumen Bocina está abierta: se omite para no estorbarle")
elif "ocupada" in s: print("  – alguien está oyendo algo en el auxiliar: se omite para no subírselo")
elif "error" in s: print("  – no hay nada en el auxiliar: se omite")
else: ok("lo que suena en otra salida queda idéntico", abs(np.median(d) + 20) < .01 and ms > 790, f"{np.median(d):.2f} dBFS"); ok("y el motor ni se despierta", "ciclos=0 " in s)
print("TODO BIEN" if not fallas else f"{fallas} FALLAS"); sys.exit(bool(fallas))
