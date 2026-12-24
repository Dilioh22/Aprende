"""Canta un verso entero a partir de su grabación hablada (TD-PSOLA).

La grabación se corta en granos de dos periodos, centrados en cada pulso de la
glotis, y se vuelve a sumar con otro tono y otra duración. Así se conserva el
timbre real y el enlace entre sílabas: es una sola pasada por verso.

`voz/marcas.json` guarda, por grabación, los límites de cada sílaba en ms:
[inicio, vocal, fin de la vocal, fin]. Se hallaron con un alineador de fonemas
y se revisaron en el espectrograma. Si se graba de nuevo un verso, hay que
rehacer sus marcas; sin ellas se usa el alineado aproximado de `alinear`.
Con `trozos` el verso se arma de varias grabaciones, porque la voz dijo mal una
sílaba: "sale" sonó "sel" y "playa es" perdió la "a".
"""

import json
from functools import lru_cache

import numpy as np
import parselmouth
from parselmouth.praat import call

import alinear
import generar as g

SR = g.SR
FINO = 8  # sobremuestreo para colocar los granos entre muestras
NIVEL = 0.13
MARCAS = json.loads((alinear.VOZ / "marcas.json").read_text(encoding="utf-8"))


def _suave(x, ancho):
    """Media móvil con ventana de Hann de `ancho` puntos."""
    v = np.hanning(max(3, ancho) + 2)[1:-1]
    borde = len(v) // 2
    x = np.pad(x, (borde, len(v) - 1 - borde), mode="edge")
    return np.convolve(x, v / v.sum(), "valid")


def _componer(trozos):
    """Une trozos [grabación, desde, hasta] (ms) fundiendo 12 ms en cada unión.

    Sirve para sustituir una sílaba mal dicha por la misma de otra grabación.
    """
    k = round(0.006 * SR)
    partes = []
    for nombre, a, b in trozos:
        x = g.leer_mp3(alinear.VOZ / f"{nombre}.mp3")
        a, b = round(a * SR / 1000), round(b * SR / 1000)
        x = np.pad(x, (k, max(0, b + k - len(x))))[a:b + 2 * k].copy()
        rampa = np.sin(np.linspace(0, np.pi / 2, 2 * k))
        x[:2 * k] *= rampa
        x[-2 * k:] *= rampa[::-1]
        partes.append((x, b - a))
    y = np.zeros(sum(n for _, n in partes) + 2 * k)
    p = 0
    for x, n in partes:
        y[p:p + len(x)] += x
        p += n
    return y[k:]


class Toma:
    """Grabación de un verso: pulsos de la glotis, energía y sílabas (s)."""

    def __init__(self, letra):
        claves = [alinear.clave(letra, t) for t in (True, False)]
        clave = next((c for c in claves if c in MARCAS), None)
        if clave is None:
            r = alinear.mejor_toma(letra)
            x = r["x"]
            self.silabas = [[g.PASO * m for m in (a, v, v + (z - v) * 0.7, z)]
                            for a, v, z in r["silabas"]]
        else:
            m = MARCAS[clave]
            x = _componer(m["trozos"]) if "trozos" in m else (
                g.leer_mp3(alinear.VOZ / f"{clave}.mp3"))
            self.silabas = [[t / 1000 for t in s] for s in m["silabas"]]
        self.sopla = g.limpia(letra)[-1] in "sr"
        self.x = x = np.pad(x, (0, SR // 4))
        self.fino = np.fft.irfft(np.fft.rfft(x), len(x) * FINO) * FINO
        pulsos = call(parselmouth.Sound(x, SR), "To PointProcess (periodic, cc)",
                      110, 500)
        n = int(call(pulsos, "Get number of points"))
        self.pulsos = np.array([call(pulsos, "Get time from index", i + 1)
                                for i in range(n)])
        d = np.diff(self.pulsos)
        junto = d < 0.0105
        # Periodo local de cada pulso; un pulso suelto no cuenta como sonoro.
        izq = np.r_[np.inf, np.where(junto, d, np.inf)]
        der = np.r_[np.where(junto, d, np.inf), np.inf]
        ok = np.isfinite(np.minimum(izq, der))
        self.pulsos = self.pulsos[ok]
        izq, der = izq[ok], der[ok]
        self.izq = np.where(np.isfinite(izq), izq, der)
        self.der = np.where(np.isfinite(der), der, izq)
        ms = SR // 1000
        e = x[:len(x) // ms * ms].reshape(-1, ms) ** 2
        # Nivel en dB cada 1 ms, con ventana de unos tres periodos.
        self.nivel = 10 * np.log10(_suave(e.mean(axis=1), 25) + 1e-9)
        self._ajustar_bordes()

    def leer(self, t):
        q = t * SR * FINO
        e = np.clip(np.floor(q).astype(int), 0, len(self.fino) - 2)
        return self.fino[e] + (q - e) * (self.fino[e + 1] - self.fino[e])

    def db(self, t):
        return np.interp(t, np.arange(len(self.nivel)) / 1000 + 0.0005, self.nivel)

    def _ajustar_bordes(self):
        """Empieza donde ya suena y acaba antes de que la voz se quiebre."""
        ini, v, c, z = self.silabas[0]
        t = np.arange(ini, c, 0.001)
        suena = t[self.db(t) > self.nivel.max() - (42 if v - ini > 0.02 else 14)]
        if v - ini > 0.02:
            self.silabas[0][0] = min(v, suena[0])
        else:
            self.silabas[0][:2] = [suena[0]] * 2
        _, v, c, z = self.silabas[-1]
        t = np.arange(v, z, 0.001)
        alto = self.db(t).max()
        self.fin = z
        if self.sopla:
            return  # termina en "s" o en "r" soplada: se deja entera
        p = np.flatnonzero((self.pulsos > v + 0.05) & (self.pulsos < z))
        lento = self.der[p] > 1.35 * np.median(self.der[p[:12]])
        flojo = self.db(self.pulsos[p]) < alto - 16
        suelto = np.diff(self.pulsos[p], append=self.pulsos[p[-1]]) > 0.0105
        mal = np.flatnonzero(lento | flojo | suelto)
        corte = self.pulsos[p[mal[0]]] - 0.01 if len(mal) else z
        # Que llegue a oírse la consonante final, si la hay.
        corte = max(corte, v + 0.08, min(c, z - 0.03) + 0.03)
        self.fin = min(corte, self.pulsos[p[-1]])

    def cercano(self, t):
        return int(np.argmin(np.abs(self.pulsos - t)))

    def sonoro(self, t):
        """Pulso que corresponde a `t`, o None si ahí no hay voz."""
        i = self.cercano(t)
        lado = self.der if t > self.pulsos[i] else self.izq
        return i if abs(self.pulsos[i] - t) <= 0.75 * lado[i] else None

    def firme(self, k):
        """Tramo estable de la vocal `k`: el que se alarga con la nota."""
        _, v, c, _ = self.silabas[k]
        t = np.arange(v, c, 0.001)
        db = self.db(t)
        fuerte = np.flatnonzero(db > db.max() - 6)
        z = t[fuerte[-1]] if len(fuerte) else c
        # Deja fuera los enlaces con las consonantes vecinas.
        a = v + min(0.025, (z - v) * 0.22)
        b = z - min(0.035, (z - v) * 0.28)
        if k == len(self.silabas) - 1:
            b = max(a + 0.02, min(b, self.fin - 0.03))
            b = a + (b - a) * 0.85  # al final del verso la voz ya se apaga
        return a, b


@lru_cache(None)
def toma(letra):
    return Toma(letra)


def _mapa(r, notas):
    """Tiempo cantado -> tiempo de la grabación, lineal por tramos.

    La vocal arranca en el pulso, los enlaces y consonantes van a su velocidad
    y solo se alarga el tramo firme. Los cierres mudos se acortan.
    """
    sil, n = r.silabas, len(notas)
    firmes = [r.firme(k) for k in range(n)]
    ini, v0 = sil[0][:2]
    antes = min(v0 - ini, 0.17)
    can, gra = [notas[0][1] - antes], [ini]
    for k, (_, t, dur) in enumerate(notas):
        v = sil[k][1]
        a, b = firmes[k]
        ultimo = k == n - 1
        hasta = r.fin if ultimo else sil[k + 1][1]
        # Enlace hasta la vocal siguiente, con los silencios recortados.
        s = np.arange(b, hasta, 0.001)
        peso = np.ones(len(s))
        ref = r.db(np.linspace(a, b, 9)).mean()
        mudo = r.db(s) < ref - 24
        if not ultimo and mudo.sum() > 45:
            peso[mudo] = 45 / mudo.sum()
        enlace = peso.sum() / 1000
        fin = t + dur - (0.03 if ultimo else 0)
        cabe = (fin - t) * (0.45 if ultimo else 0.62)
        factor = min(1.0, cabe / (enlace + a - v + 1e-9))
        if ultimo:
            factor = min(factor, 0.26 / (enlace + 1e-9))
        can += [t, t + (a - v) * factor]
        gra += [v, a]
        paso = np.cumsum(peso) / 1000 * factor
        cola = fin - paso[-1]
        can += [cola, *(cola + paso)]
        gra += [b, *(s + 0.001)]
    can, gra = np.array(can), np.maximum.accumulate(gra)
    orden = np.r_[True, np.diff(can) > 1e-7]
    return can[orden], gra[orden], firmes


def _tono(notas, t):
    """Curva de tono en semitonos (MIDI), continua en todo el verso."""
    objetivo = np.zeros(len(t))
    for k, (hz, ini, _) in enumerate(notas):
        # El paso a la nota empieza en la consonante, antes del pulso.
        objetivo[(t >= ini - 0.045) | (k == 0)] = 69 + 12 * np.log2(hz / 440)
    # Sistema de segundo orden: liga unos 80 ms y se pasa apenas de la nota.
    y, vel, w, amort = objetivo[0] - 0.7, 0.0, 48.0, 0.74
    dt = t[1] - t[0]
    curva = np.empty(len(t))
    for i, o in enumerate(objetivo):
        if t[i] > -0.06:
            vel += dt * (w * w * (o - y) - 2 * amort * w * vel)
            y += dt * vel
        curva[i] = y
    for _, ini, dur in notas:
        if dur > 0.7:  # vibrato suave y tardío en las notas largas
            u = t - ini
            fuerza = np.clip((u - 0.3) / 0.35, 0, 1) * np.clip((dur - u) / 0.12, 0, 1)
            curva += 0.28 * fuerza * np.sin(2 * np.pi * (5.3 * (u - 0.3)))
    # Deriva lenta de unos pocos cents, como en una voz real.
    return curva + 0.04 * np.sin(2 * np.pi * 0.9 * t + 1) + 0.03 * np.sin(
        2 * np.pi * 2.3 * t)


def _ganancia(r, notas, t, fuente, firmes):
    """Ganancia en dB: vocales a nivel de frase y consonantes en proporción."""
    puntos, valor = [], []
    for k, (_, ini, dur) in enumerate(notas):
        a, b = firmes[k]
        dentro = np.flatnonzero((fuente >= a) & (fuente <= b) & (t >= ini - 0.01)
                                & (t < ini + dur))
        u = (t[dentro] - ini) / dur
        # Pequeño arco en cada nota y acento en la primera.
        frase = 0.8 * np.sin(np.pi * np.clip(u, 0, 1)) + (0.6 if k == 0 else 0)
        if dur > 0.7:
            frase -= 1.5 * np.clip((u - 0.6) / 0.4, 0, 1)
        puntos.append(dentro)
        valor.append(np.clip(frase - _suave(r.db(fuente[dentro]), 41), 0, 45))
    ganancia = _suave(np.interp(np.arange(len(t)), np.concatenate(puntos),
                                np.concatenate(valor)), 61)
    # Las vocales flojas piden mucha ganancia: que no dispare la "s" vecina.
    sordo = np.array([r.sonoro(s) is None and not any(a <= s <= b for a, b in firmes)
                      for s in fuente])
    exceso = np.where(sordo, np.maximum(0, r.db(fuente) + ganancia + 7), 0)
    return ganancia - _suave(exceso, 15)


def cantar_verso(letra, notas):
    """Canta `letra` con `notas` [(hz, inicio, duración)], una por sílaba.

    Devuelve (audio, segundos de audio antes del pulso 0).
    """
    r = toma(letra)
    if len(notas) != len(r.silabas):
        raise ValueError(f"{letra}: {len(r.silabas)} sílabas, {len(notas)} notas")
    can, gra, firmes = _mapa(r, notas)
    t = np.arange(can[0], can[-1], 0.001)
    fuente = np.interp(t, can, gra)
    midi = _tono(notas, t)
    ganancia = _ganancia(r, notas, t, fuente, firmes)

    margen = 0.02
    y = np.zeros(round((can[-1] - can[0] + 2 * margen) * SR) + 1)
    peso = np.zeros_like(y)
    rng = np.random.default_rng(5)
    azar, u = 0.0, can[0]
    while u < can[-1]:
        s = float(np.interp(u, can, gra))
        k = next((k for k, (a, b) in enumerate(firmes) if a <= s <= b), None)
        i = r.sonoro(s) if k is None else r.cercano(s)
        amp = 10 ** (np.interp(u, t, ganancia) / 20)
        if i is None:  # sordo: granos fijos que, sin estirar, dan la grabación
            granos, izq, der, avance = [(None, 1.0)], 0.005, 0.005, 0.005
        else:
            # Entre dos pulsos se funden sus granos, para que el timbre avance
            # sin escalones; un vaivén lento evita que suene un ciclo repetido.
            lugar = s
            if k is not None:
                azar = 0.93 * azar + rng.normal(0, 0.4)
                lugar = np.clip(s + (azar + rng.normal(0, 0.35)) * r.der[i], *firmes[k])
                i = r.cercano(lugar)
            j = i + (1 if lugar > r.pulsos[i] else -1)
            granos = [(i, 1.0)]
            if 0 <= j < len(r.pulsos) and abs(r.pulsos[j] - r.pulsos[i]) < 0.0105:
                w = np.clip((lugar - r.pulsos[i]) / (r.pulsos[j] - r.pulsos[i]), 0, 0.5)
                granos = [(i, 1 - w), (j, w)]
            izq = sum(r.izq[i] * w for i, w in granos)
            der = sum(r.der[i] * w for i, w in granos)
            avance = 1 / (440 * 2 ** ((np.interp(u, t, midi) - 69) / 12))
            avance *= 1 + rng.normal(0, 0.002)
        p = (u - can[0] + margen) * SR
        m = np.arange(int(np.ceil(p - izq * SR)), int(p + der * SR) + 1)
        d = (m - p) / SR
        v = 0.5 + 0.5 * np.cos(np.pi * np.where(d < 0, d / izq, d / der))
        x = 0.0
        for i, w in granos:
            nivel = 1.0 if i is None else 10 ** ((r.db(s) - r.db(r.pulsos[i])) / 20)
            x = x + w * nivel * r.leer((s if i is None else r.pulsos[i]) + d)
        y[m] += x * v * amp
        peso[m] += v
        u += avance
    # Al subir el tono los granos se solapan más: se compensa la suma.
    y /= np.maximum(_suave(peso, round(0.012 * SR)), 0.4)

    # Iguala el volumen al buscado: una /i/ o /u/ pierde mucho al subir el tono,
    # porque la nota pasa por encima de su primer formante.
    e = _suave(y ** 2, round(0.03 * SR))[::SR // 1000]
    real = 10 * np.log10(e + 1e-9)
    te = np.arange(len(e)) / 1000 + can[0] - margen
    falta = np.interp(te, t, r.db(fuente) + ganancia) - real
    falta = _suave(np.where(real < -45, 0, np.clip(falta, -9, 16)), 25)
    y *= 10 ** (np.interp(np.arange(len(y)) / SR * 1000, np.arange(len(e)), falta) / 20)

    n = len(y)
    a, z = round(0.012 * SR), round((0.14 + margen) * SR)
    y[:a] *= np.linspace(0, 1, a)
    y[-z:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, z))
    antes = margen - can[0]
    cuerpo = y[min(n - 1, round(antes * SR)):]
    return y / (np.sqrt(np.mean(cuerpo ** 2)) + 1e-9) * NIVEL, antes
