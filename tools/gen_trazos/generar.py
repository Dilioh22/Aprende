"""Genera app/lib/features/lesson/trace_glyphs.dart: la línea central de cada
letra de Nunito-Bold, que usa la validación del trazo, y el orden y sentido en
que se escribe, que usa la guía.

Solo hace falta repetirlo si cambia la fuente o se necesita otra letra:

    pip install fonttools scikit-image pillow numpy
    python tools/gen_trazos/generar.py
"""

import heapq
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


# Cómo se escribe cada letra: trazos en orden, y en cada uno los puntos por los
# que pasa (de 0 a 1 sobre el recuadro de la letra, sin tildes ni puntos).
GUIDES = {
    "a": [[(0, 0.1), (0.6, 0), (1, 0.4), (1, 0.85)],
          [(1, 0.5), (0, 0.75), (0.5, 1), (1, 0.85)]],
    "b": [[(0, 0), (0, 0.85)], [(0, 0.45), (1, 0.65), (0.4, 1), (0, 0.85)]],
    "c": [[(1, 0), (0, 0.5), (1, 1)]],
    "d": [[(1, 0.45), (0, 0.65), (0.5, 1), (1, 0.85)], [(1, 0), (1, 0.9)]],
    "e": [[(0, 0.5), (1, 0.5), (0.5, 0), (0, 0.5), (0.5, 1), (1, 0.95)]],
    "f": [[(1, 0), (0.4, 1)], [(0, 0.36), (1, 0.36)]],
    "g": [[(1, 0.15), (0, 0.35), (0.6, 0.7), (1, 0.6)],
          [(1, 0.15), (1, 0.8), (0, 0.95)]],
    "h": [[(0, 0), (0, 1)], [(0, 0.45), (0.6, 0.33), (1, 1)]],
    "i": [[(0.5, 0), (0.5, 1)]],
    "j": [[(1, 0), (0, 1)]],
    "k": [[(0, 0), (0, 1)], [(1, 0.35), (0.35, 0.65), (1, 1)]],
    "l": [[(0, 0), (1, 1)]],
    "m": [[(0, 0.1), (0, 1)], [(0, 0.3), (0.25, 0), (0.5, 1)],
          [(0.5, 0.3), (0.75, 0), (1, 1)]],
    "n": [[(0, 0.1), (0, 1)], [(0, 0.3), (0.6, 0), (1, 1)]],
    "o": [[(0.5, 0), (0, 0.5), (0.5, 1), (1, 0.5), (0.5, 0)]],
    "p": [[(0, 0.1), (0, 1)],
          [(0, 0.2), (0.6, 0), (1, 0.35), (0.5, 0.7), (0, 0.6)]],
    "q": [[(1, 0.15), (0, 0.35), (0.5, 0.7), (1, 0.6)], [(1, 0.15), (1, 1)]],
    "r": [[(0, 0.1), (0, 1)], [(0, 0.3), (1, 0)]],
    "s": [[(1, 0), (0, 0.25), (1, 0.7), (0, 1)]],
    "t": [[(0.4, 0), (1, 1)], [(0, 0.25), (1, 0.25)]],
    "u": [[(0, 0), (0.5, 1), (1, 0.8)], [(1, 0), (1, 0.9)]],
    "v": [[(0, 0), (0.5, 1), (1, 0)]],
    "w": [[(0, 0), (0.3, 1), (0.5, 0.1), (0.75, 1), (1, 0)]],
    "x": [[(0, 0), (1, 1)], [(1, 0), (0, 1)]],
    "y": [[(0, 0), (0.5, 0.6)], [(1, 0), (0.2, 1)]],
    "z": [[(0, 0), (1, 0), (0, 1), (1, 1)]],
}
PLAIN = dict(zip("áéíóúüñ", "aeiouun"))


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


def flat(path):
    """[x0, y0, x1, y1, ...] en milésimas de em; un solo punto si es un punto."""
    dot = len(path) == 1 or length(path) < 0.04 * EM
    return [
        v
        for y, x in ([path[len(path) // 2]] if dot else resample(path))
        for v in (round((x - PAD) / EM * 1000), round((y - BASE) / EM * 1000))
    ]


def walk_along(pixels, start, goal):
    """Camino más corto de un punto a otro siguiendo el esqueleto."""
    best, prev, queue = {start: 0.0}, {}, [(0.0, start)]
    while queue:
        d, p = heapq.heappop(queue)
        if p == goal:
            break
        for q in neighbours(p, pixels):
            nd = d + math.dist(p, q)
            if nd < best.get(q, math.inf):
                best[q], prev[q] = nd, p
                heapq.heappush(queue, (nd, q))
    path = [goal]
    while path[-1] != start:
        path.append(prev[path[-1]])
    return path[::-1]


def guide_paths(ch, paths):
    """Trazos de `ch` en el orden y sentido en que se escriben."""
    strokes = GUIDES.get(PLAIN.get(ch, ch))
    if strokes is None:
        return []
    # Las tildes y puntos quedan por encima del cuerpo, que es lo más bajo.
    low = max(p[0] for path in paths for p in path)
    pixels = {p for path in paths for p in path}
    start = next(p for p in pixels if p[0] == low)
    body, todo = {start}, [start]
    while todo:
        for q in neighbours(todo.pop(), pixels):
            if q not in body:
                body.add(q)
                todo.append(q)
    ys, xs = [p[0] for p in body], [p[1] for p in body]

    def snap(x, y):
        at = (
            min(ys) + y * (max(ys) - min(ys)),
            min(xs) + x * (max(xs) - min(xs)),
        )
        return min(sorted(body), key=lambda p: math.dist(p, at))

    out = []
    for stroke in strokes:
        points = [snap(*w) for w in stroke]
        path = [points[0]]
        for a, b in zip(points, points[1:]):
            path += walk_along(body, a, b)[1:]
        out.append(path)
    marks = [p for p in paths if p[0] not in body]
    # La tilde aguda se escribe de arriba abajo; la de la ñ y la ü, de
    # izquierda a derecha.
    by_top = ch in "áéíóú"
    marks = [
        p if (p[0] if by_top else p[0][::-1]) <= (p[-1] if by_top else p[-1][::-1])
        else p[::-1]
        for p in marks
    ]
    return out + sorted(marks, key=lambda p: p[0][1])


def main():
    font = ImageFont.truetype(str(FONT), EM)
    tt = TTFont(FONT)
    upem, cmap, hmtx = tt["head"].unitsPerEm, tt.getBestCmap(), tt["hmtx"]
    rows = []
    for ch in CHARS:
        img = Image.new("L", (EM + 2 * PAD + 100, 700))
        ImageDraw.Draw(img).text((PAD, BASE), ch, font=font, fill=255, anchor="ls")
        paths = skeleton_paths(np.array(img) > 127)
        strokes = [flat(p) for p in paths]
        guide = [flat(p) for p in guide_paths(ch, paths)]
        advance = round(hmtx[cmap[ord(ch)]][0] / upem * 1000)
        body = "\n".join(f"    {s}," for s in strokes)
        lead = "\n".join(f"    {s}," for s in guide)
        rows.append(f"  '{ch}': (\n   advance: {advance},\n   strokes: [\n{body}\n   ],\n   guide: [\n{lead}\n   ],\n  ),")
    OUT.write_text(
        "// GENERADO por tools/gen_trazos/generar.py: no editar a mano.\n"
        "// dart format off\n\n"
        "/// Línea central de una letra de Nunito-Bold, en milésimas de em. Cada\n"
        "/// trazo es [x0, y0, x1, y1, ...] con origen en la línea base (y crece\n"
        "/// hacia abajo); un solo punto es un punto, como el de la i.\n"
        "/// `guide` son los trazos en el orden y sentido en que se escriben (vacío\n"
        "/// en las mayúsculas, que el libro no traza).\n"
        "typedef TraceGlyph = ({\n"
        "  int advance,\n"
        "  List<List<int>> strokes,\n"
        "  List<List<int>> guide,\n"
        "});\n\n"
        "const Map<String, TraceGlyph> traceGlyphs = {\n" + "\n".join(rows) + "\n};\n",
        encoding="utf-8",
        newline="\n",
    )


main()
