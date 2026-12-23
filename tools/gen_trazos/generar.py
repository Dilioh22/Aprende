"""Genera app/lib/features/lesson/trace_glyphs.dart: la línea central de cada
letra de Nunito-Bold, que usa la validación del trazo.

Solo hace falta repetirlo si cambia la fuente o se necesita otra letra:

    pip install fonttools scikit-image pillow numpy
    python tools/gen_trazos/generar.py
"""

import math
from pathlib import Path

import numpy as np
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont
from skimage.morphology import skeletonize

ROOT = Path(__file__).resolve().parents[2]
FONT = ROOT / "app/assets/fonts/Nunito-Bold.ttf"
OUT = ROOT / "app/lib/features/lesson/trace_glyphs.dart"
CHARS = "abcdefghijklmnñopqrstuvwxyzáéíóúü"
CHARS += CHARS.upper()
EM = 400  # píxeles por em al dibujar la letra
PAD = 100
BASE = 500  # línea base dentro de la imagen
STEP = 0.05  # separación de los puntos, en em
SPUR = 0.09  # ramas sueltas más cortas que esto son ruido del esqueleto


def neighbours(p, pixels):
    y, x = p
    around = [
        (y + dy, x + dx)
        for dy in (-1, 0, 1)
        for dx in (-1, 0, 1)
        if (dy or dx) and (y + dy, x + dx) in pixels
    ]
    # Una diagonal sobra si ya se llega por un vecino recto.
    straight = {q for q in around if q[0] == y or q[1] == x}
    return [
        q
        for q in around
        if q in straight or not ({(q[0], x), (y, q[1])} & straight)
    ]


def edges(pixels):
    """Trozos del esqueleto entre extremos y cruces."""
    nb = {p: neighbours(p, pixels) for p in pixels}
    nodes = {p for p in pixels if len(nb[p]) != 2}
    used, out = set(), []

    def walk(start, nxt):
        path = [start, nxt]
        used.add(frozenset((start, nxt)))
        while path[-1] not in nodes and path[-1] != start:
            step = [q for q in nb[path[-1]] if q != path[-2]]
            if not step:
                break
            used.add(frozenset((path[-1], step[0])))
            path.append(step[0])
        return path

    for n in sorted(nodes):
        if not nb[n]:
            out.append([n])
        for q in nb[n]:
            if frozenset((n, q)) not in used:
                out.append(walk(n, q))
    seen = {p for e in out for p in e}
    for p in sorted(pixels):  # anillos sin cruces ("o")
        if p not in seen:
            ring = walk(p, nb[p][0])
            seen.update(ring)
            out.append(ring)
    return out, nb


def length(path):
    return sum(math.dist(a, b) for a, b in zip(path, path[1:]))


def skeleton_paths(mask):
    pixels = {(int(y), int(x)) for y, x in zip(*np.nonzero(skeletonize(mask)))}
    while True:
        paths, nb = edges(pixels)
        spurs = [
            p
            for p in paths
            if length(p) < SPUR * EM
            and (len(nb[p[0]]) == 1) != (len(nb[p[-1]]) == 1)
        ]
        if not spurs:
            return paths
        spur = min(spurs, key=length)
        pixels -= {p for p in spur if len(nb[p]) <= 2}


def resample(path):
    total = length(path)
    n = max(1, round(total / (STEP * EM)))
    out, i, done = [], 0, 0.0
    for k in range(n + 1):
        target = total * k / n
        while i < len(path) - 2 and done + math.dist(path[i], path[i + 1]) < target:
            done += math.dist(path[i], path[i + 1])
            i += 1
        out.append(path[min(i + (k > 0), len(path) - 1)])
    return out


def main():
    font = ImageFont.truetype(str(FONT), EM)
    tt = TTFont(FONT)
    upem, cmap, hmtx = tt["head"].unitsPerEm, tt.getBestCmap(), tt["hmtx"]
    rows = []
    for ch in CHARS:
        img = Image.new("L", (EM + 2 * PAD + 100, 700))
        ImageDraw.Draw(img).text((PAD, BASE), ch, font=font, fill=255, anchor="ls")
        strokes = []
        for path in skeleton_paths(np.array(img) > 127):
            dot = len(path) == 1 or length(path) < 0.04 * EM
            pts = [path[len(path) // 2]] if dot else resample(path)
            strokes.append(
                [
                    v
                    for y, x in pts
                    for v in (round((x - PAD) / EM * 1000), round((y - BASE) / EM * 1000))
                ]
            )
        advance = round(hmtx[cmap[ord(ch)]][0] / upem * 1000)
        body = "\n".join(f"    {s}," for s in strokes)
        rows.append(f"  '{ch}': (\n   advance: {advance},\n   strokes: [\n{body}\n   ],\n  ),")
    OUT.write_text(
        "// GENERADO por tools/gen_trazos/generar.py: no editar a mano.\n"
        "// dart format off\n\n"
        "/// Línea central de una letra de Nunito-Bold, en milésimas de em. Cada\n"
        "/// trazo es [x0, y0, x1, y1, ...] con origen en la línea base (y crece\n"
        "/// hacia abajo); un solo punto es un punto, como el de la i.\n"
        "typedef TraceGlyph = ({int advance, List<List<int>> strokes});\n\n"
        "const Map<String, TraceGlyph> traceGlyphs = {\n" + "\n".join(rows) + "\n};\n",
        encoding="utf-8",
        newline="\n",
    )


main()
