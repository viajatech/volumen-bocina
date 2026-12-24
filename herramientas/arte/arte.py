#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
# Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
"""Dibuja las imágenes del README: docs/img (español) y docs/img/en (inglés), para pantalla ancha y para celular.

El texto va convertido a trazos para que se vea igual en cualquier equipo. Las ondas del diagrama salen del
limitador de verdad (fuente/dsp.c) y la gráfica, de las mediciones de abajo.

uso: python3 herramientas/arte/arte.py      necesita: pip install fonttools uharfbuzz brotli numpy
"""
import io, math, os, subprocess, tempfile
import numpy as np
import uharfbuzz as hb
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.environ.get("VB_RAIZ") or os.path.dirname(os.path.dirname(AQUI))
AMBAR, NARANJA, ROJO = "#FFB224", "#FF7A1F", "#FF412E"
TXT, TENUE, GRIS = "#F6F5F3", "#A9AAB0", "#8A8C93"

# dB ganados (LUFS) con cada nivel, medidos pasando audio real por fuente/dsp.c
NIVELES = [100, 120, 150, 200, 250, 300, 400, 500, 600]
GANADO = {"bajito": [0, 1.6, 3.5, 6.0, 8.0, 9.5, 12.0, 14.0, 15.4],
          "cancion1": [0, 1.6, 3.5, 5.3, 6.1, 6.7, 7.4, 7.8, 8.2],
          "cancion2": [0, 1.6, 3.5, 6.0, 6.7, 7.2, 7.8, 8.2, 8.5],
          "voz": [0, 1.6, 3.5, 5.5, 6.7, 7.4, 8.4, 8.9, 9.4]}

T = {
 "es": dict(sobre="macOS · cable auxiliar", lema=["¿Se gastó el botón de tu bocina?", "Súbele desde la Mac."], lema_m=["¿Se gastó el botón", "de tu bocina?", "Súbele desde la Mac."],
            sin="sin drivers  ·  sin internet  ·  gratis", autor="David Ruiz Duarte + Claude", nivel=[["Volumen normal", "de la Mac"], ["Más fuerte,", "sonido limpio"], ["Mucho más", "fuerte"]],
            pasos=[("Lo que suena", "en tus apps"), ("Se toma", "y se calla el original"), ("Se multiplica", "de ×1 a ×6"), ("Se acomoda", "sin pasar del tope"), ("Sale más fuerte", "por el mismo cable")],
            tope="tope", otras="Bocinas de la MacBook  ·  HDMI  ·  Bluetooth  ·  USB", otras_m=["Bocinas de la MacBook, HDMI,", "Bluetooth y USB"], igual="no pasan por aquí: suenan igual que siempre",
            g_t="Cuánto le sube de verdad", g_s="Decibeles que gana cada audio según el nivel que marca la app", g_s_m=["Decibeles que gana cada audio", "según el nivel de la app"],
            g_a=("Audio bajito", "+15.4 dB: casi el triple de fuerte"), g_b=("Canciones y voz que ya vienen fuertes", "+8 a +9 dB: casi el doble"), g_ref="el doble de fuerte", g_b_m="Música y voz fuertes"),
 "en": dict(sobre="macOS · aux cable", lema=["Worn-out volume button?", "Turn your speaker up from the Mac."], lema_m=["Worn-out", "volume button?", "Turn it up from the Mac."],
            sin="no drivers  ·  no internet  ·  free", autor="David Ruiz Duarte + Claude", nivel=[["Normal", "Mac volume"], ["Louder,", "clean sound"], ["Much", "louder"]],
            pasos=[("What's playing", "in your apps"), ("Captured", "original is muted"), ("Multiplied", "from ×1 to ×6"), ("Contained", "under the ceiling"), ("Comes out louder", "over the same cable")],
            tope="ceiling", otras="MacBook speakers  ·  HDMI  ·  Bluetooth  ·  USB", otras_m=["MacBook speakers, HDMI,", "Bluetooth and USB"], igual="never go through here: they sound the same",
            g_t="How much louder it really gets", g_s="Decibels gained by each kind of audio at every level of the app", g_s_m=["Decibels gained by each", "kind of audio, by app level"],
            g_a=("Quiet audio", "+15.4 dB: almost three times as loud"), g_b=("Songs and voice that are already loud", "+8 to +9 dB: almost twice as loud"), g_ref="twice as loud", g_b_m="Loud music and voice"),
}

# ───────────────────────── texto → trazos ─────────────────────────
class Letra:
    def __init__(s, archivo, peso):
        t = instantiateVariableFont(TTFont(os.path.join(AQUI, "fuentes", archivo)), {"wght": peso}); t.flavor = None
        b = io.BytesIO(); t.save(b); s.t = TTFont(io.BytesIO(b.getvalue())); s.em = s.t["head"].unitsPerEm
        s.g, s.orden, s.hb = s.t.getGlyphSet(), s.t.getGlyphOrder(), hb.Font(hb.Face(b.getvalue()))
    def __call__(s, texto, tam, x, y, color=TXT, ancla="i", sep=0.0, op=None):
        b = hb.Buffer(); b.add_str(texto); b.guess_segment_properties(); hb.shape(s.hb, b, {"kern": True, "liga": False})
        assert all(i.codepoint for i in b.glyph_infos), f"falta una letra en la fuente: {texto}"
        k = tam / s.em; ancho = (sum(p.x_advance for p in b.glyph_positions) - 0) * k + sep * tam * (len(b.glyph_infos) - 1)
        x -= {"i": 0, "c": ancho / 2, "d": ancho}[ancla]; d = []
        for i, p in zip(b.glyph_infos, b.glyph_positions):
            sp = SVGPathPen(s.g, ntos=n1); s.g[s.orden[i.codepoint]].draw(TransformPen(sp, (k, 0, 0, -k, x + p.x_offset * k, y - p.y_offset * k)))
            d.append(sp.getCommands()); x += p.x_advance * k + sep * tam
        s.ancho = ancho
        return f'<path d="{"".join(d)}" fill="{color}"' + (f' opacity="{op}"' if op else "") + "/>"

def n1(v): return ("%.1f" % v).rstrip("0").rstrip(".") if "." in "%.1f" % v else "%.1f" % v
TITULO, TEXTO, FUERTE, MONO = Letra("unbounded-latin.woff2", 700), Letra("space-grotesk-latin.woff2", 500), Letra("space-grotesk-latin.woff2", 700), Letra("jetbrains-mono-latin.woff2", 500)

DEFS = f'''<linearGradient id="fondo" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#222327"/><stop offset="1" stop-color="#121215"/></linearGradient>
<linearGradient id="bisel" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#424247"/><stop offset="1" stop-color="#1C1C1F"/></linearGradient>
<radialGradient id="cono" cx=".5" cy=".38" r=".55"><stop stop-color="#37373A"/><stop offset="1" stop-color="#1A1A1C"/></radialGradient>
<linearGradient id="arco" gradientUnits="userSpaceOnUse" x1="-116" y1="0" x2="116" y2="0"><stop stop-color="{AMBAR}"/><stop offset=".25" stop-color="{AMBAR}"/><stop offset=".8" stop-color="{NARANJA}"/><stop offset="1" stop-color="{ROJO}"/></linearGradient>
<linearGradient id="mas" x1="0" y1="0" x2="0" y2="1"><stop stop-color="{AMBAR}"/><stop offset="1" stop-color="{NARANJA}"/></linearGradient>
<radialGradient id="brillo"><stop stop-color="{NARANJA}" stop-opacity=".55"/><stop offset=".45" stop-color="{NARANJA}" stop-opacity=".16"/><stop offset="1" stop-color="{NARANJA}" stop-opacity="0"/></radialGradient>'''

def lienzo(w, h, cuerpo, alt, estilo="", defs="", radio=28):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" aria-label="{alt}"><title>{alt}</title>'
            f'<defs>{DEFS}{defs}<clipPath id="marco"><rect width="{w}" height="{h}" rx="{radio}"/></clipPath></defs><style>{estilo}@media (prefers-reduced-motion:reduce){{*{{animation:none!important}}}}</style>'
            f'<g clip-path="url(#marco)"><rect width="{w}" height="{h}" fill="url(#fondo)"/>{cuerpo}</g><rect x=".75" y=".75" width="{w-1.5}" height="{h-1.5}" rx="{radio-.75}" fill="none" stroke="#fff" stroke-opacity=".09" stroke-width="1.5"/></svg>')

# ───────────────────────── portada: el + se pica y el volumen sube ─────────────────────────
SUBIDA, INICIO, FIN, CICLO = [100, 120, 145, 170, 205, 245], [0, 10, 14.5, 19, 23.5, 28], 93, 11
def frac(v): return math.log(v / 100) / math.log(6)

def ventana(nombre, a, b, si=1, no=0):
    if a == 0: return f"@keyframes {nombre}{{0%,{b-.01:.2f}%{{opacity:{si}}}{b}%,{FIN-.01:.2f}%{{opacity:{no}}}{FIN}%,100%{{opacity:{si}}}}}"
    return f"@keyframes {nombre}{{0%,{a-.01:.2f}%{{opacity:{no}}}{a}%,{b-.01:.2f}%{{opacity:{si}}}{b}%,100%{{opacity:{no}}}}}"

def estilo_portada():
    c, k = [f".a{{animation-duration:{CICLO}s;animation-iteration-count:infinite;animation-timing-function:linear}}"], []
    for i, a in enumerate(INICIO): c.append(f".n{i}{{animation-name:n{i}}}"); k.append(ventana(f"n{i}", a, INICIO[i + 1] if i < 5 else FIN))
    for i, (a, b) in enumerate([(0, INICIO[1]), (INICIO[1], INICIO[4]), (INICIO[4], FIN)]): c.append(f".t{i}{{animation-name:t{i}}}"); k.append(ventana(f"t{i}", a, b))
    for i in range(1, 6): c.append(f".p{i}{{animation-name:p{i}}}"); k.append(ventana(f"p{i}", INICIO[i], FIN))
    for j, i in enumerate([1, 3, 4, 5]): c.append(f".w{j}{{animation-name:w{j}}}"); k.append(ventana(f"w{j}", INICIO[i], FIN, 1, .1))
    off = lambda v: f"{100 * (1 - frac(v)):.2f}"
    s = f"0%,{INICIO[1]-.01}%{{stroke-dashoffset:100;opacity:0}}{INICIO[1]}%{{stroke-dashoffset:100;opacity:1;animation-timing-function:ease-out}}"
    for i in range(1, 6):
        s += f"{INICIO[i]+1.6}%{{stroke-dashoffset:{off(SUBIDA[i])}}}"
        if i < 5: s += f"{INICIO[i+1]}%{{stroke-dashoffset:{off(SUBIDA[i])};animation-timing-function:ease-out}}"
    s += f"{FIN-1}%{{stroke-dashoffset:{off(245)};opacity:1;animation-timing-function:ease-in}}{FIN+1.5}%{{stroke-dashoffset:99;opacity:1}}{FIN+1.6}%,100%{{stroke-dashoffset:100;opacity:0}}"
    k.append(f"@keyframes arco{{{s}}}"); c.append(".arco{animation-name:arco}")
    pica = "".join(f"{t-.9}%{{transform:scale(1)}}{t}%{{transform:scale(.9)}}{t+1.3}%{{transform:scale(1)}}" for t in INICIO[1:])
    onda = "".join(f"{t}%{{transform:scale(1);opacity:.7}}{t+3.4}%{{transform:scale(1.5);opacity:0}}{t+3.41}%{{transform:scale(1);opacity:0}}" for t in INICIO[1:])
    luz = f"0%,{INICIO[1]}%{{opacity:.12}}{INICIO[5]+1}%,{FIN-1}%{{opacity:1}}{FIN+2}%,100%{{opacity:.12}}"
    k += [f"@keyframes pica{{0%{{transform:scale(1)}}{pica}100%{{transform:scale(1)}}}}", f"@keyframes onda{{0%{{transform:scale(1);opacity:0}}{onda}100%{{transform:scale(1);opacity:0}}}}", f"@keyframes luz{{{luz}}}",
          "@keyframes late{from{transform:scale(1)}to{transform:scale(1.022)}}", "@keyframes vibra{from{opacity:.62}to{opacity:1}}"]
    c.append(".pica{animation-name:pica}.onda{animation-name:onda}.luz{animation-name:luz}.late{animation:late .42s ease-in-out infinite alternate}.vibra{animation:vibra .84s ease-in-out infinite alternate}")
    return "".join(c + k)

def cono(cx, cy, s, t):
    pt = lambda r, g: (r * math.cos(math.radians(g)), r * math.sin(math.radians(g)))
    x0, y0 = pt(116, 135); arco = f"M{x0:.2f} {y0:.2f}A116 116 0 1 1 {-x0:.2f} {y0:.2f}"
    o = [f'<g transform="translate({cx} {cy}) scale({s})">', '<circle class="a luz" r="250" fill="url(#brillo)"/>', '<circle r="139" cy="8" fill="#000" opacity=".28"/><circle r="136" fill="url(#bisel)" stroke="#fff" stroke-opacity=".12"/>',
         f'<path d="{arco}" fill="none" stroke="#fff" stroke-opacity=".12" stroke-width="13" stroke-linecap="round"/>']
    for v in [100, 120, 145, 170, 205, 245, 295, 350, 420, 500, 600]: a, b = pt(116, 135 + 270 * frac(v)); o.append(f'<circle cx="{a:.1f}" cy="{b:.1f}" r="1.75" fill="{TENUE}" opacity=".7"/>')
    o.append(f'<path class="a arco" d="{arco}" pathLength="100" fill="none" stroke="url(#arco)" stroke-width="13" stroke-linecap="round" stroke-dasharray="100 300" stroke-dashoffset="{100*(1-frac(245)):.2f}"/>')
    for i, v in enumerate(SUBIDA): a, b = pt(116, 135 + 270 * frac(v)); o.append(f'<circle class="a p{max(i,1)}" cx="{a:.1f}" cy="{b:.1f}" r="1.75" fill="#000" opacity=".5"/>')
    o.append('<circle r="98" fill="#0D0D0F" stroke="#fff" stroke-opacity=".1"/><g class="late"><circle r="89" fill="url(#cono)"/><circle r="75" fill="none" stroke="#fff" stroke-opacity=".055"/><circle r="61" fill="none" stroke="#fff" stroke-opacity=".055"/></g>')
    for i, v in enumerate(SUBIDA):
        n = TITULO(str(v), 42, 0, 0); an = TITULO.ancho; tot = an + 5 + 19
        o.append(f'<g class="a n{i}" opacity="{int(i==5)}">{TITULO(str(v), 42, -tot/2, 15)}{TITULO("%", 19, -tot/2+an+5, 15, TENUE)}</g>')
    # botones y texto de en medio, en el mismo lugar que en la app
    o.append(f'<g transform="translate(-126 156)"><circle r="33.5" cy="3" fill="#000" opacity=".3"/><circle r="32" fill="url(#bisel)" stroke="#fff" stroke-opacity=".12"/><rect x="-10.5" y="-2" width="21" height="4" rx="2" fill="{TXT}"/></g>')
    o.append(f'<g transform="translate(126 156)"><circle class="a onda" r="32" fill="none" stroke="{AMBAR}" stroke-width="2.5" opacity="0"/><g class="a pica"><circle r="33.5" cy="3" fill="#000" opacity=".3"/><circle r="32" fill="url(#mas)" stroke="#fff" stroke-opacity=".3"/><rect x="-10.5" y="-2" width="21" height="4" rx="2" fill="#231200"/><rect x="-2" y="-10.5" width="4" height="21" rx="2" fill="#231200"/></g></g>')
    for i, ls in enumerate(t["nivel"]): o.append(f'<g class="a t{i}" opacity="{int(i==2)}">' + "".join(TEXTO(l, 14.5, 0, 154 + 19 * j, TENUE, "c") for j, l in enumerate(ls)) + "</g>")
    return "".join(o) + "</g>"

def ondas(cx, cy, s, r0=158, paso=20, abre=24, lados=(1,)):
    o = [f'<g class="vibra" transform="translate({cx} {cy}) scale({s})" fill="none" stroke-width="5.5" stroke-linecap="round">']
    for l in lados:
        for j in range(4):
            r = r0 + paso * j; a = math.radians(abre - 1.5 * j); x, y = l * r * math.cos(a), r * math.sin(a)
            o.append(f'<path class="a w{j}" d="M{x:.1f} {-y:.1f}A{r} {r} 0 0 {int(l>0)} {x:.1f} {y:.1f}" stroke="{[AMBAR, "#FFA022", "#FF8D20", NARANJA][j]}"/>')
    return "".join(o) + "</g>"

def clavija(x, y, s=1.0):   # conector de 3.5 mm
    p = lambda a, b, w, h, r, c: f'<rect x="{a}" y="{b}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>'
    return f'<g transform="translate({x} {y}) scale({s})"><path d="M-16 0H2" stroke="{TENUE}" stroke-width="3" stroke-linecap="round"/>' + p(0, -8, 25, 16, 4, AMBAR) + p(27, -4, 13, 8, 0, "#D9D9DE") + p(42, -4, 5, 8, 0, "#D9D9DE") + '<path d="M49-4h4l5 2.6v2.8L53 4h-4z" fill="#D9D9DE"/></g>'

REJILLA = lambda cx, cy, r: f'<pattern id="rejilla" width="15" height="15" patternUnits="userSpaceOnUse"><circle cx="7.5" cy="7.5" r="1.7" fill="#fff"/></pattern><radialGradient id="borde" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{r}"><stop stop-color="#fff" stop-opacity=".16"/><stop offset=".6" stop-color="#fff" stop-opacity=".07"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient><mask id="velo"><rect width="1400" height="1400" fill="url(#borde)"/></mask>'

def portada(t, movil):
    alt = f"Volumen Bocina. {' '.join(t['lema'])}"
    if movil:
        w, h, cx, cy, s = 720, 1130, 360, 712, 1.72; o = [f'<rect width="{w}" height="{h}" fill="url(#rejilla)" mask="url(#velo)"/>', cono(cx, cy, s, t), ondas(cx, cy, s, 152, 14, 20, (1, -1)), clavija(66, 74, 1.3), MONO(t["sobre"], 28, 160, 84, AMBAR), TITULO("Volumen", 92, 46, 196), TITULO("Bocina", 92, 46, 296)]
        o += [TEXTO(l, 38, 50, 360 + 46 * i, TXT, op=".9") for i, l in enumerate(t["lema_m"])]
        o += [MONO(t["autor"], 25, 360, 1092, TENUE, "c")]
    else:
        w, h, cx, cy, s = 1280, 600, 912, 262, 1.44; o = [f'<rect width="{w}" height="{h}" fill="url(#rejilla)" mask="url(#velo)"/>', cono(cx, cy, s, t), ondas(cx, cy, s), clavija(90, 112), MONO(t["sobre"], 21, 164, 119, AMBAR), TITULO("Volumen", 82, 70, 226), TITULO("Bocina", 82, 70, 318)]
        o += [TEXTO(l, 31, 74, 384 + 42 * i, TXT, op=".92") for i, l in enumerate(t["lema"])]
        o += [MONO(t["sin"], 18, 74, 478, TENUE), MONO(t["autor"], 18, 74, 540, TENUE)]
    return lienzo(w, h, "".join(o), alt, estilo_portada(), REJILLA(cx, cy, 620 if movil else 560) + "<style>.pica,.onda,.late{transform-box:fill-box;transform-origin:center}</style>")

# ───────────────────────── diagrama: ondas del limitador de verdad ─────────────────────────
def ondas_reales(g=3.5, fs=48000):
    t = np.arange(int(fs * 1.31)) / fs; u = t - 1.19                                   # 120 ms a la vista: primero bajito, luego un golpe
    env = .085 + .53 * (1 / (1 + np.exp(-(u - .062) / .0022))) * np.exp(-np.maximum(u - .066, 0) / .055)
    x = env * (.80 * np.sin(2 * np.pi * 105 * t) + .30 * np.sin(2 * np.pi * 210 * t + .7) + .16 * np.sin(2 * np.pi * 420 * t + 1.9))
    with tempfile.TemporaryDirectory() as d:
        subprocess.run(["clang", "-O2", f"{RAIZ}/pruebas/filtro.c", f"{RAIZ}/fuente/dsp.c", "-o", f"{d}/filtro"], check=True)
        y = np.frombuffer(subprocess.run([f"{d}/filtro", str(g), str(fs), "1"], input=x.astype("<f4").tobytes(), capture_output=True, check=True).stdout, "<f4")
    i, n, r = int(1.19 * fs), int(.12 * fs), int(np.argmax(np.correlate(y[-9000:], x[-9000:-600], "valid")))  # r = retraso de anticipación
    return x[i:i + n], (x * g)[i:i + n], y[i + r:i + r + n]

def onda(x, cx, cy, w, h, color, grueso=2.4, op=1, extra=""):   # h = altura que ocupa ±1 (el tope)
    n = int(w * 1.6); q = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)
    return f'<path d="M' + "L".join(f"{cx - w/2 + w*k/(n-1):.1f} {cy - v*h/2:.1f}" for k, v in enumerate(q)) + f'" fill="none" stroke="{color}" stroke-width="{grueso}" stroke-linejoin="round" stroke-linecap="round" opacity="{op}"{extra}/>'

def bocina(cx, cy, s):
    return (f'<g transform="translate({cx} {cy}) scale({s})"><rect x="-30" y="-46" width="60" height="92" rx="13" fill="url(#bisel)" stroke="#fff" stroke-opacity=".16" stroke-width="1.5"/><circle cy="-24" r="9" fill="#0D0D0F" stroke="#fff" stroke-opacity=".2"/><circle cy="13" r="20" fill="#0D0D0F" stroke="{NARANJA}" stroke-width="3.5"/><circle cy="13" r="7" fill="#3A3A3E"/>'
            + "".join(f'<path class="s s{j}" d="M{42+11*j} {-17-6*j}q{9+3*j} {17+6*j} 0 {34+12*j}" fill="none" stroke="{[AMBAR,"#FF9621",NARANJA][j]}" stroke-width="4.5" stroke-linecap="round"/>' for j in range(3)) + "</g>")

def diagrama(t, movil):
    x1, x3, x4 = ondas_reales(); o = []; alt = " → ".join(f"{a} {b}" for a, b in t["pasos"])
    est = "@keyframes fl{0%,100%{opacity:.25}30%{opacity:1}}.f{animation:fl 2.4s linear infinite}" + "".join(f".f{i}{{animation-delay:{.45*i:.2f}s}}" for i in range(4)) + "@keyframes so{0%,100%{opacity:.35}40%{opacity:1}}.s{animation:so 1.3s ease-in-out infinite}" + "".join(f".s{j}{{animation-delay:{.16*j:.2f}s}}" for j in range(3))
    def dibujo(i, cx, cy, w, h):      # h: alto de ±1
        topes = lambda c=TENUE: f'<path d="M{cx-w/2} {cy-h/2}H{cx+w/2}M{cx-w/2} {cy+h/2}H{cx+w/2}" stroke="{c}" stroke-width="1.5" stroke-dasharray="6 4" opacity=".75"/>'
        if i == 0: return topes() + onda(x1, cx, cy, w, h, TXT)
        if i == 1: return topes() + onda(x1, cx, cy, w, h, GRIS, 2, .55, ' stroke-dasharray="3 4"') + f'<g transform="translate({cx} {cy})"><circle r="25" fill="#26272B" stroke="#fff" stroke-opacity=".18" stroke-width="1.5"/><path d="M-12-4.500h5l7-6.500v22l-7-6.500h-5z" fill="{TXT}"/><path d="M6-5l9 10M15-5l-9 10" stroke="{NARANJA}" stroke-width="3" stroke-linecap="round"/></g>'
        if i == 2:
            idp = f"c{int(cx)}{int(cy)}"
            return f'<clipPath id="{idp}"><rect x="{cx-w/2}" y="{cy-h/2}" width="{w}" height="{h}"/></clipPath>' + onda(x3, cx, cy, w, h, ROJO) + topes() + f'<g clip-path="url(#{idp})">' + onda(x3, cx, cy, w, h, AMBAR) + "</g>"
        if i == 3: return topes() + onda(x4, cx, cy, w, h, AMBAR)
        return bocina(cx - 14, cy, 1.12 if not movil else 1.2)
    if movil:
        w, h = 720, 1290; alto = 208
        for i, (a, b) in enumerate(t["pasos"]):
            y = 26 + i * (alto + 16)
            o.append(f'<rect x="26" y="{y}" width="668" height="{alto}" rx="24" fill="#fff" fill-opacity=".05" stroke="#fff" stroke-opacity=".09" stroke-width="1.5"/>' + dibujo(i, 178, y + alto / 2, 250, 84))
            o.append(MONO(str(i + 1), 26, 336, y + 66, AMBAR) + FUERTE(a, 37, 336, y + 112) + TEXTO(b, 29, 336, y + 154, TENUE))
            if i < 4: o.append(f'<path class="f f{i}" d="M352 {y+alto+3}l8 9 8-9" fill="none" stroke="{AMBAR}" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>')
        y = 26 + 5 * (alto + 16) + 8
        o.append(TEXTO(t["otras"].replace("  ·  ", " · "), 25.5, 360, y + 34, TXT, "c", op=".92") + TEXTO(t["igual"], 27, 360, y + 74, TENUE, "c"))
    else:
        w, h, a0 = 1280, 420, 232
        for i, (a, b) in enumerate(t["pasos"]):
            x = 24 + i * (a0 + 18)
            o.append(f'<rect x="{x}" y="24" width="{a0}" height="286" rx="22" fill="#fff" fill-opacity=".05" stroke="#fff" stroke-opacity=".09" stroke-width="1.5"/>' + dibujo(i, x + a0 / 2, 132, 192, 76))
            o.append(MONO(str(i + 1), 18, x + 20, 58, AMBAR) + FUERTE(a, 25, x + a0 / 2, 252, TXT, "c") + TEXTO(b, 19, x + a0 / 2, 281, TENUE, "c"))
            if i < 4: o.append(f'<g transform="translate({x+a0+9} 132)"><circle r="15" fill="#1B1B1E" stroke="#fff" stroke-opacity=".12"/><path class="f f{i}" d="M-3-6l6 6-6 6" fill="none" stroke="{AMBAR}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></g>')
        izq = TEXTO(t["otras"], 20, 48, 372, TXT, op=".92"); fin = 48 + TEXTO.ancho; der = TEXTO(t["igual"], 20, 1232, 372, TENUE, "d"); ini = 1232 - TEXTO.ancho
        o.append(f'<rect x="24" y="334" width="1232" height="62" rx="20" fill="none" stroke="#fff" stroke-opacity=".09" stroke-width="1.5"/>{izq}{der}<path d="M{fin+22:.0f} 365.500H{ini-24:.0f}" stroke="{GRIS}" stroke-width="2.5" stroke-linecap="round"/><path d="M{ini-32:.0f} 358l8 7.500-8 7.500" fill="none" stroke="{GRIS}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>')
    return lienzo(w, h, "".join(o), alt, est)

# ───────────────────────── gráfica: énfasis en una línea, el resto en gris ─────────────────────────
def grafica(t, movil):
    if movil: w, h, x0, x1, y0, y1, te, tt = 720, 860, 104, 676, 760, 236, 25, 40
    else: w, h, x0, x1, y0, y1, te, tt = 1280, 590, 104, 768, 520, 160, 19, 34
    X, Y = (lambda v: x0 + (v - 100) / 500 * (x1 - x0)), (lambda d: y0 - d / 16 * (y0 - y1)); o = [FUERTE(t["g_t"], tt, 44 if movil else 48, 74 if movil else 66)]
    o += [TEXTO(l, 28, 44, 120 + 36 * i, TENUE) for i, l in enumerate(t["g_s_m"])] if movil else [TEXTO(t["g_s"], 21, 48, 100, TENUE)]
    for d in (0, 5, 10, 15):
        if d != 10: o.append(f'<path d="M{x0} {Y(d):.1f}H{x1}" stroke="#fff" stroke-opacity="{.28 if d == 0 else .1}" stroke-width="1.5"/>')
        o.append(TEXTO(f"+{d} dB" if d else "0", te - 1, x0 - 14, Y(d) + te * .34, TENUE, "d"))
    for v in range(100, 700, 100): o.append(TEXTO(f"{v} %" if (v % 200 == 0 or v == 100 or not movil) else "", te - 1, X(v), y0 + te * 1.75, TENUE, "c") if (not movil or v in (100, 200, 400, 600)) else "")
    o.append(f'<path d="M{x0} {Y(10):.1f}H{x1}" stroke="{TENUE}" stroke-width="1.5" stroke-dasharray="6 4"/>' + TEXTO(t["g_ref"], te, x0 + 12, Y(10) - 12, TENUE))
    linea = lambda k, c, g: '<path d="M' + "L".join(f"{X(v):.1f} {Y(d):.1f}" for v, d in zip(NIVELES, GANADO[k])) + f'" fill="none" stroke="{c}" stroke-width="{g}" stroke-linejoin="round" stroke-linecap="round"/>'
    punto = lambda k, c: f'<circle cx="{x1}" cy="{Y(GANADO[k][-1]):.1f}" r="7" fill="{c}" stroke="#18181B" stroke-width="2.5"/>'
    o += [linea(k, GRIS, 2.5) for k in ("cancion1", "cancion2", "voz")] + [linea("bajito", NARANJA, 4)] + [punto(k, GRIS) for k in ("cancion1", "cancion2", "voz")] + [punto("bajito", NARANJA)]
    ya, yb = Y(15.4), Y(8.7)
    if movil: o += [FUERTE(t["g_a"][0], 30, 640, ya - 48, TXT, "d"), TEXTO(t["g_a"][1], 25, 640, ya - 16, TENUE, "d"), FUERTE(t["g_b_m"], 27, 676, Y(6.25), TXT, "d"), TEXTO(t["g_b"][1], 25, 676, Y(5.25), TENUE, "d")]
    else: o += [FUERTE(t["g_a"][0], 23, x1 + 28, ya + 2), TEXTO(t["g_a"][1], 20, x1 + 28, ya + 30, TENUE), FUERTE(t["g_b"][0], 23, x1 + 28, yb + 4), TEXTO(t["g_b"][1], 20, x1 + 28, yb + 32, TENUE)]
    return lienzo(w, h, "".join(o), f"{t['g_t']}. {t['g_a'][0]}: {t['g_a'][1]}. {t['g_b'][0]}: {t['g_b'][1]}.")

if __name__ == "__main__":
    for idioma, t in T.items():
        d = os.path.join(RAIZ, "docs", "img", *([] if idioma == "es" else [idioma])); os.makedirs(d, exist_ok=True)
        for nombre, f in (("portada", portada), ("como-funciona", diagrama), ("ganancia", grafica)):
            for movil in (False, True):
                a = f"{nombre}{'-movil' if movil else ''}.svg"; s = f(t, movil)
                with open(os.path.join(d, a), "w") as q: q.write(s)
                print(f"{idioma} {a:26s} {len(s)/1024:5.0f} KB")
