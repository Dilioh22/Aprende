"""Encuentra cada sílaba dentro de la grabación de un verso entero.

Compara el verso (DTW sobre el espectro en mels) con sus sílabas sueltas, que
ya tienen localizada la vocal, y lleva esos puntos a la grabación.
"""

import json
from functools import lru_cache
from pathlib import Path

import numpy as np
import pyworld

import generar as g

VOZ = Path(__file__).resolve().parent / "voz"
VERSOS = json.loads((VOZ / "versos.json").read_text(encoding="utf-8"))


def clave(letra, tilde=False):
    t = letra.replace("-", "").lower().translate(g.SIN_TILDE)
    return ("tilde_" if tilde else "") + "_".join(
        "".join(c for c in t if c.isalpha() or c == " ").split())


def _mel(sp, n=32):
    hz = np.linspace(0, g.SR / 2, sp.shape[1])
    m = 2595 * np.log10(1 + hz / 700)
    c = np.linspace(m[1], 2595 * np.log10(1 + 9000 / 700), n + 2)
    b = np.maximum(0, np.minimum((m - c[:-2, None]) / (c[1] - c[0]),
                                 (c[2:, None] - m) / (c[1] - c[0])))
    x = 10 * np.log10(sp @ b.T + 1e-10)
    nivel = x.max(axis=1, keepdims=True)
    # Forma del espectro (el timbre) y, con menos peso, el volumen.
    return np.hstack([(x - x.mean(axis=1, keepdims=True)) / 10,
                      np.clip((nivel - nivel.max()) / 10, -4, 0) * 2])


def _dtw(a, b):
    d = np.sqrt(((a[:, None] - b[None]) ** 2).sum(-1))
    n, m = d.shape
    c = np.full((n + 1, m + 1), np.inf)
    c[0, 0] = 0
    p = 0.6  # costo de alargar o acortar
    for i in range(1, n + 1):
        for j in range(1, m + 1):
            c[i, j] = d[i - 1, j - 1] + min(
                c[i - 1, j - 1], c[i - 1, j] + p, c[i, j - 1] + p)
    i, j, camino = n, m, []
    while i and j:
        camino.append((i - 1, j - 1))
        k = np.argmin([c[i - 1, j - 1], c[i - 1, j], c[i, j - 1]])
        i, j = i - (k != 2), j - (k != 1)
    return np.array(camino[::-1])


@lru_cache(None)
def alinear(letra, tilde=False):
    """Analiza el verso: dict con f0, sp, ap y, por sílaba, (inicio, vocal, fin).

    `inicio` es donde empieza la consonante, `vocal` donde arranca la vocal y
    `fin` donde empieza la sílaba siguiente; todo en cuadros de WORLD.
    """
    x = g.leer_mp3(VOZ / f"{clave(letra, tilde)}.mp3")
    f0, t = pyworld.harvest(x, g.SR, f0_floor=90, f0_ceil=600,
                            frame_period=g.PASO * 1000)
    sp = pyworld.cheaptrick(x, f0, t, g.SR)
    ap = pyworld.d4c(x, f0, t, g.SR)
    e = 10 * np.log10(sp.sum(axis=1) + 1e-12)
    act = np.flatnonzero(e > e.max() - 40)
    a, b = act[0], act[-1] + 1

    trozos, marcas, n = [], [], 0
    for s in (g.limpia(s) for p in g.silabas_de(letra) for s in p):
        s_sp, _, _, antes = g.cuadros_silaba(s, 0.2)
        trozos.append(s_sp)
        marcas.append((n, n + antes))
        n += len(s_sp)
    camino = _dtw(_mel(np.concatenate(trozos)), _mel(sp[a:b]))

    def en(m):
        return a + int(np.median(camino[camino[:, 0] == m, 1]))

    inicios = [en(m) for m, _ in marcas]
    vocales = [en(v) for _, v in marcas]
    fines = inicios[1:] + [b]
    return {"x": x, "f0": f0, "sp": sp, "ap": ap, "energia": e,
            "silabas": list(zip(inicios, vocales, fines))}


@lru_cache(None)
def mejor_toma(letra):
    """La grabación del verso con las sílabas más parejas.

    Una sílaba mucho más larga que las demás es señal de que la voz la deletreó.
    """
    tomas = [alinear(letra, t) for t in (False, True) if clave(letra, t) in VERSOS]

    def disparidad(r):
        d = [f - i for i, _, f in r["silabas"]][:-1] or [1]
        return max(d) / float(np.median(d))

    return min(tomas, key=disparidad)
