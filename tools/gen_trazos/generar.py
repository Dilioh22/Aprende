"""Genera app/lib/features/lesson/trace_glyphs.dart: la línea central de cada
letra de Nunito-Bold, que usa la validación del trazo, y el orden y sentido en
que se escribe, que usa la guía.

Genera también trace_cursive.dart, lo mismo para la letra cursiva (Playwrite
MX). Ahí cada letra cambia de forma según sus vecinas, así que se guarda por
palabras: hay que repetirlo si cambian las sílabas o el `trazo` de niveles.json.

    pip install fonttools scikit-image pillow numpy uharfbuzz freetype-py
    python tools/gen_trazos/generar.py
"""

import heapq
import json
import math
from pathlib import Path

import freetype
import numpy as np
import uharfbuzz as hb
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont
from skimage.morphology import skeletonize

ROOT = Path(__file__).resolve().parents[2]
FONT = ROOT / "app/assets/fonts/Nunito-Bold.ttf"
OUT = ROOT / "app/lib/features/lesson/trace_glyphs.dart"
CURSIVE_FONT = ROOT / "app/assets/fonts/PlaywriteMX-Regular.ttf"
CURSIVE_OUT = ROOT / "app/lib/features/lesson/trace_cursive.dart"
BOOK = ROOT / "app/assets/books/silabilandia/niveles.json"
CHARS = "abcdefghijklmnñopqrstuvwxyzáéíóúü"
CHARS += CHARS.upper()
CHARS += "0123456789"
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
    "A": [[(0.5, 0), (0, 1)], [(0.5, 0), (1, 1)], [(0.15, 0.65), (0.85, 0.65)]],
    "B": [[(0, 0), (0, 1)],
          [(0, 0), (0.9, 0.25), (0, 0.48), (1, 0.75), (0, 1)]],
    "C": [[(1, 0.1), (0, 0.5), (1, 0.9)]],
    "D": [[(0, 0), (0, 1)], [(0, 0), (1, 0.5), (0, 1)]],
    "E": [[(0, 0), (0, 1)], [(0, 0), (1, 0)], [(0, 0.5), (1, 0.5)],
          [(0, 1), (1, 1)]],
    "F": [[(0, 0), (0, 1)], [(0, 0), (1, 0)], [(0, 0.5), (1, 0.5)]],
    "G": [[(1, 0.1), (0, 0.5), (0.6, 1), (1, 0.8), (1, 0.55), (0.6, 0.55)]],
    "H": [[(0, 0), (0, 1)], [(1, 0), (1, 1)], [(0, 0.5), (1, 0.5)]],
    "I": [[(0.5, 0), (0.5, 1)]],
    "J": [[(1, 0), (1, 0.7), (0, 1)]],
    "K": [[(0, 0), (0, 1)], [(1, 0), (0, 0.6)], [(0.35, 0.45), (1, 1)]],
    "L": [[(0, 0), (0, 1), (1, 1)]],
    "M": [[(0, 1), (0, 0), (0.5, 0.7), (1, 0), (1, 1)]],
    "N": [[(0, 1), (0, 0), (1, 1), (1, 0)]],
    "O": [[(0.5, 0), (0, 0.5), (0.5, 1), (1, 0.5), (0.5, 0)]],
    "P": [[(0, 0), (0, 1)], [(0, 0), (1, 0.3), (0, 0.6)]],
    "Q": [[(0.5, 0), (0, 0.5), (0.5, 0.95), (1, 0.5), (0.5, 0)],
          [(0.6, 0.7), (1, 1)]],
    "R": [[(0, 0), (0, 1)], [(0, 0), (1, 0.28), (0, 0.55)],
          [(0.5, 0.55), (1, 1)]],
    "S": [[(1, 0.1), (0, 0.25), (1, 0.75), (0, 0.9)]],
    "T": [[(0, 0), (1, 0)], [(0.5, 0), (0.5, 1)]],
    "U": [[(0, 0), (0, 0.6), (0.5, 1), (1, 0.6), (1, 0)]],
    "V": [[(0, 0), (0.5, 1), (1, 0)]],
    "W": [[(0, 0), (0.25, 1), (0.5, 0), (0.75, 1), (1, 0)]],
    "X": [[(0, 0), (1, 1)], [(1, 0), (0, 1)]],
    "Y": [[(0, 0), (0.5, 0.55)], [(1, 0), (0.5, 0.55), (0.5, 1)]],
    "Z": [[(0, 0), (1, 0), (0, 1), (1, 1)]],
    "0": [[(0.5, 0), (0, 0.5), (0.5, 1), (1, 0.5), (0.5, 0)]],
    "1": [[(0, 0.2), (0.5, 0), (0.5, 1)], [(0, 1), (1, 1)]],
    "2": [[(0, 0.2), (0.5, 0), (1, 0.3), (0, 1), (1, 1)]],
    "3": [[(0, 0.1), (0.95, 0.25), (0.4, 0.48), (1, 0.75), (0, 0.9)]],
    "4": [[(0.7, 0), (0, 0.72), (1, 0.72)], [(0.75, 0), (0.75, 1)]],
    "5": [[(0.1, 0), (0.05, 0.42), (1, 0.7), (0, 0.9)], [(0.1, 0), (1, 0)]],
    "6": [[(0.85, 0), (0, 0.6), (0.5, 1), (1, 0.7), (0.5, 0.38), (0, 0.6)]],
    "7": [[(0, 0), (1, 0), (0.3, 1)]],
    "8": [[(0.5, 0), (0.05, 0.23), (0.5, 0.47), (1, 0.75), (0.5, 1),
           (0, 0.75), (0.5, 0.47), (0.95, 0.23), (0.5, 0)]],
    "9": [[(1, 0.35), (0.5, 0), (0, 0.3), (0.5, 0.6), (1, 0.35), (0.15, 1)]],
}

# Lo mismo para la cursiva, pero en em desde el origen de la letra (y crece
# hacia arriba). START es la raya de entrada, si la letra la lleva, y END la de
# salida hacia la letra siguiente.
START, END = "start", "end"
OVAL = [(0.5, 0.44), (0.3, 0.48), (0.05, 0.15), (0.18, 0.02), (0.45, 0.25)]
CURSIVE_GUIDES = {
    "a": [[*OVAL, (0.56, 0.48), (0.42, 0.1), END]],
    "b": [[START, (0.56, 0.85), (0.5, 1), (0.12, 0.12), (0.28, 0.02),
           (0.6, 0.3), (0.55, 0.48), (0.5, 0.4), END]],
    "c": [[(0.5, 0.42), (0.35, 0.48), (0.05, 0.15), (0.2, 0.02), END]],
    "d": [[*OVAL, (0.72, 1), (0.42, 0.1), END]],
    "e": [[START, (0.1, 0.17), (0.37, 0.4), (0.25, 0.48), (0.05, 0.15),
           (0.22, 0.02), END]],
    "f": [[START, (0.57, 0.85), (0.5, 1), (0, -0.4), (0.05, -0.48),
           (0.27, 0.05), (0.2, 0.18), (0.27, 0.02), END]],
    "g": [[*OVAL, (0.56, 0.48), (0.1, -0.48), (0, -0.38), END]],
    "h": [[START, (0.28, 0.47), (0.57, 0.85), (0.5, 1), (0.07, 0), (0.42, 0.48),
           (0.55, 0.4), (0.45, 0.1), END]],
    "i": [[(0.22, 0.48), (0.08, 0.1), END]],
    "l": [[START, (0.57, 0.85), (0.5, 1), (0.12, 0.12), (0.22, 0.02), END]],
    "m": [[START, (0.12, 0.48), (0.2, 0.45), (0.08, 0), (0.42, 0.48),
           (0.52, 0.4), (0.4, 0), (0.77, 0.48), (0.88, 0.4), (0.78, 0.1), END]],
    "n": [[START, (0.12, 0.48), (0.2, 0.45), (0.08, 0), (0.42, 0.48),
           (0.55, 0.4), (0.45, 0.1), END]],
    "o": [[(0.42, 0.45), (0.3, 0.48), (0.05, 0.15), (0.18, 0.02),
           (0.5, 0.25), (0.42, 0.45), END]],
    "p": [[(0.23, 0.48), (-0.1, -0.48), (0.2, 0.38), (0.42, 0.48),
           (0.55, 0.35), (0.4, 0.05), (0.13, 0.05), END]],
    "q": [[*OVAL, (0.56, 0.48), (0.28, -0.3), (0.33, -0.48), (0.46, -0.25),
           END]],
    "r": [[START, (0.12, 0.48), (0.2, 0.45), (0.08, 0), (0.42, 0.48),
           (0.47, 0.37), END]],
    "s": [[START, (0.27, 0.55), (0.4, 0.2), (0.27, 0.02), (0.1, 0.05), END]],
    "t": [[(0.3, 0.72), (0.08, 0.12), (0.2, 0.02), END],
          [(0.07, 0.47), (0.42, 0.47)]],
    "u": [[(0.2, 0.48), (0.07, 0.1), (0.17, 0.02), (0.57, 0.48),
           (0.43, 0.1), END]],
    "v": [[START, (0.12, 0.48), (0.2, 0.42), (0.12, 0.1), (0.24, 0.02),
           (0.6, 0.3), (0.55, 0.48), (0.46, 0.43), END]],
    "x": [[(0.22, 0.48), (0.3, 0.25), (0.1, 0.02), (0.03, 0.1)],
          [(0.62, 0.38), (0.5, 0.48), (0.35, 0.2), (0.48, 0.02), END]],
    "y": [[START, (0.12, 0.48), (0.2, 0.42), (0.08, 0.12), (0.18, 0.02),
           (0.62, 0.48), (0.3, -0.33), (0.1, -0.48), (0, -0.38), END]],
    "z": [[(0.1, 0.4), (0.3, 0.48), (0.42, 0.4), (0.27, 0.18), (0.1, -0.48),
           (0, -0.38), END]],
}
PLAIN = dict(zip("áéíóúüñÁÉÍÓÚÜÑ", "aeiouunAEIOUUN"))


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
    body = body_of(paths)
    ys, xs = [p[0] for p in body], [p[1] for p in body]
    points = [
        [
            (
                min(ys) + y * (max(ys) - min(ys)),
                min(xs) + x * (max(xs) - min(xs)),
            )
            for x, y in stroke
        ]
        for stroke in strokes
    ]
    return walk_strokes(ch, paths, body, points)


def body_of(paths):
    """Píxeles de la letra sin tildes ni puntos."""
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
    return body


def walk_strokes(ch, paths, body, strokes):
    """Recorre el cuerpo por los puntos de cada trazo y añade las tildes."""
    out = []
    for stroke in strokes:
        points = [
            min(sorted(body), key=lambda p: math.dist(p, at)) for at in stroke
        ]
        path = [points[0]]
        for a, b in zip(points, points[1:]):
            path += walk_along(body, a, b)[1:]
        out.append(path)
    marks = [p for p in paths if p[0] not in body]
    # La tilde aguda se escribe de arriba abajo; la de la ñ y la ü, de
    # izquierda a derecha.
    by_top = ch in "áéíóúÁÉÍÓÚ"
    marks = [
        p if (p[0] if by_top else p[0][::-1]) <= (p[-1] if by_top else p[-1][::-1])
        else p[::-1]
        for p in marks
    ]
    return out + sorted(marks, key=lambda p: p[0][1])


def cursive_guide(ch, paths):
    """Como guide_paths, con los puntos de CURSIVE_GUIDES."""
    body = body_of(paths)
    tips = [p for p in body if len(neighbours(p, body)) == 1]
    first = min(tips, key=lambda p: p[1], default=None)
    entry = first is not None and first[1] < PAD + 0.03 * EM
    wanted = CURSIVE_GUIDES[PLAIN.get(ch, ch)]
    # La salida es la punta más a la derecha que no sea otra parte de la letra
    # (como el palo de la "d").
    known = [
        (BASE - w[1] * EM, PAD + w[0] * EM)
        for stroke in wanted
        for w in stroke
        if w not in (START, END)
    ]
    last = max(
        (p for p in tips if all(math.dist(p, k) > 0.07 * EM for k in known)),
        key=lambda p: p[1],
        default=None,
    )
    strokes = []
    for stroke in wanted:
        points = []
        for w in stroke:
            if w == START:
                points += [first] if entry else []
            elif w == END:
                points += [last] if last else []
            else:
                points.append((BASE - w[1] * EM, PAD + w[0] * EM))
        strokes.append(points)
    return walk_strokes(ch, paths, body, strokes)


def cursive():
    """Cada palabra que se traza como letras colocadas: la fuente une cada
    letra con la siguiente mediante un enlace, que se cuenta con la primera."""
    texts = [
        t
        for level in json.loads(BOOK.read_text(encoding="utf-8"))["niveles"]
        for t in level.get("trazo") or level["silabas"]
    ]
    words = sorted({w for t in texts for w in t.split()})
    shaper = hb.Font(hb.Face(hb.Blob.from_file_path(str(CURSIVE_FONT))))
    upem = shaper.face.upem
    face = freetype.Face(str(CURSIVE_FONT))
    face.set_pixel_sizes(EM, EM)

    def mask_of(glyphs):
        img = np.zeros((900, EM + 4 * PAD + 400), np.uint8)
        for gid, x, y in glyphs:
            face.load_glyph(
                gid, freetype.FT_LOAD_RENDER | freetype.FT_LOAD_NO_HINTING
            )
            b = face.glyph.bitmap
            if not b.width:
                continue
            a = np.array(b.buffer, np.uint8).reshape(b.rows, b.pitch)
            left = PAD + round(x * EM / upem) + face.glyph.bitmap_left
            top = BASE - round(y * EM / upem) - face.glyph.bitmap_top
            part = img[top : top + b.rows, left : left + b.width]
            np.maximum(part, a[:, : b.width], out=part)
        return img > 127

    letters, rows = {}, []
    for word in words:
        buf = hb.Buffer()
        buf.add_str(word)
        buf.guess_segment_properties()
        hb.shape(shaper, buf)
        placed, x = {}, 0
        for info, pos in zip(buf.glyph_infos, buf.glyph_positions):
            start, glyphs = placed.setdefault(info.cluster, (x, []))
            glyphs.append(
                (info.codepoint, x + pos.x_offset - start, pos.y_offset)
            )
            x += pos.x_advance
        items = []
        for cluster, (start, glyphs) in sorted(placed.items()):
            key = (word[cluster], tuple(glyphs))
            letters.setdefault(key, len(letters))
            items.append(f"({letters[key]}, {round(start / upem * 1000)})")
        width = round(x / upem * 1000)
        rows.append(f"  '{word}': (advance: {width}, letters: [{', '.join(items)}]),")
    shapes = []
    for ch, glyphs in letters:
        paths = skeleton_paths(mask_of(glyphs))
        strokes = "\n".join(f"    {flat(p)}," for p in paths)
        guide = "\n".join(f"    {flat(p)}," for p in cursive_guide(ch, paths))
        shapes.append(
            f"  ( // {ch}\n   strokes: [\n{strokes}\n   ],\n"
            f"   guide: [\n{guide}\n   ],\n  ),"
        )
    CURSIVE_OUT.write_text(
        "// GENERADO por tools/gen_trazos/generar.py: no editar a mano.\n"
        "// dart format off\n\n"
        "/// Formas de las letras cursivas de lo que se traza, cada una con su\n"
        "/// enlace a la siguiente. Mismas unidades que `TraceGlyph`, desde el\n"
        "/// origen de la letra.\n"
        "const List<({List<List<int>> strokes, List<List<int>> guide})>\n"
        "cursiveLetters = [\n" + "\n".join(shapes) + "\n];\n\n"
        "/// Cada palabra que se traza: su ancho y sus letras (posición en\n"
        "/// [cursiveLetters] y distancia al inicio de la palabra).\n"
        "const Map<String, ({int advance, List<(int, int)> letters})>\n"
        "cursiveWords = {\n" + "\n".join(rows) + "\n};\n",
        encoding="utf-8",
        newline="\n",
    )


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
        "/// `guide` son los trazos en el orden y sentido en que se escriben.\n"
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
cursive()
