#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
# Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
"""Enmarca como ventanas de macOS los retratos que dibuja la propia app y los deja en docs/img.

uso: "Volumen Bocina.app/Contents/MacOS/VolumenBocina" --retratos CARPETA && python3 ventanas.py CARPETA docs/img     necesita: pip install pillow
"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
ent, sal = sys.argv[1], sys.argv[2]; M, R = 44, 30
def fuente(t):
    f = ImageFont.truetype("/System/Library/Fonts/SFNS.ttf", t)
    try: f.set_variation_by_axes([v["default"] if v["name"] != b"Weight" else 650 for v in f.get_variation_axes()])
    except Exception: pass
    return f
for n, nombre in (("2-subiendo", "subiendo"), ("7-por-confirmar", "pregunta"), ("3-al-limite", "tope")):
    for tema in ("oscuro", "claro"):
        i = Image.open(f"{ent}/{n}-{tema}.png").convert("RGB"); w, h = i.size; d = ImageDraw.Draw(i)
        gr = Image.new("RGBA", (w * 4, 64 * 4), (0, 0, 0, 0)); g = ImageDraw.Draw(gr)
        for x, c in ((33, "#FF5F57"), (79, "#FEBC2E"), (125, "#28C840")): g.ellipse([(x - 13) * 4, (33 - 13) * 4, (x + 13) * 4, (33 + 13) * 4], fill=c)
        gr = gr.resize((w, 64), Image.LANCZOS); i.paste(gr, (0, 0), gr)
        d.text((168, 33), "Volumen Bocina", font=fuente(26), fill="#D5D5D8" if tema == "oscuro" else "#3A3937", anchor="lm")
        ms = Image.new("L", (w * 3, h * 3), 0); ImageDraw.Draw(ms).rounded_rectangle([0, 0, w * 3 - 1, h * 3 - 1], R * 3, fill=255); ms = ms.resize((w, h), Image.LANCZOS)
        o = Image.new("RGBA", (w + 2 * M, h + 2 * M), (0, 0, 0, 0)); so = Image.new("L", o.size, 0); so.paste(ms.point(lambda v: v * (.42 if tema == "oscuro" else .26)), (M, M + 12)); so = so.filter(ImageFilter.GaussianBlur(17))
        o.putalpha(so); o.paste(i, (M, M), ms)
        bo = Image.new("L", (w * 3, h * 3), 0); ImageDraw.Draw(bo).rounded_rectangle([1, 1, w * 3 - 3, h * 3 - 3], R * 3, outline=255, width=5); bo = bo.resize((w, h), Image.LANCZOS)
        o.paste(Image.new("RGB", (w, h), "#FFFFFF" if tema == "oscuro" else "#000000"), (M, M), bo.point(lambda v: v * .15))
        o.save(f"{sal}/{nombre}-{tema}.webp", quality=93, method=6)
        print(nombre, tema, o.size, len(open(f"{sal}/{nombre}-{tema}.webp", "rb").read()) // 1024, "KB")
