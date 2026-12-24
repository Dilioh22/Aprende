"""Genera las canciones de Silabilandia (letra y música originales).

Uso:  pip install numpy pyworld && python generar.py      (requiere ffmpeg)

Lee `partituras.json` (letra, melodía y acordes escritos para este juego) y
escribe:
  - app/assets/canciones/<id>.mp3
  - app/assets/books/silabilandia/canciones.json, con el momento en que suena
    cada sílaba, para iluminar la letra.

La voz se arma con los audios de sílabas que ya tiene el juego
(app/assets/audio): el vocoder WORLD cambia su tono y su duración por los de
cada nota. Una sílaba sin audio propio se une con dos: "sol" = "so" + "ol".
Los instrumentos se sintetizan aquí: no se usa ninguna grabación ajena.
"""

import json
import re
import subprocess
from pathlib import Path

import numpy as np
import pyworld

AQUI = Path(__file__).resolve().parent
APP = AQUI.parent.parent / "app"
AUDIO = APP / "assets" / "audio"
SR = 24000
PASO = 0.005  # segundos por cuadro de WORLD
SEMITONOS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SIN_TILDE = str.maketrans("áéíóúü", "aeiouu")
VOCALES = "aeiou"


def hercios(nota):
    m = re.fullmatch(r"([A-G])([#b]?)(\d)", nota)
    s = SEMITONOS[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]] + 12 * (int(m[3]) + 1)
    return 440 * 2 ** ((s - 69) / 12)


def leer_mp3(ruta):
    crudo = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(ruta), "-f", "f32le", "-ac", "1",
         "-ar", str(SR), "-"],
        check=True, capture_output=True,
    ).stdout
    return np.frombuffer(crudo, np.float32).astype(np.float64)


# --------------------------------------------------------------------- voz


class Clip:
    """Una sílaba hablada, analizada con WORLD y sin silencios alrededor."""

    def __init__(self, silaba):
        x = leer_mp3(AUDIO / f"v_{silaba}.mp3")
        f0, t = pyworld.harvest(x, SR, f0_floor=90, f0_ceil=600,
                                frame_period=PASO * 1000)
        sp = pyworld.cheaptrick(x, f0, t, SR)
        ap = pyworld.d4c(x, f0, t, SR)
        energia = 10 * np.log10(sp.sum(axis=1) + 1e-12)
        activos = np.flatnonzero(energia > energia.max() - 38)
        a, b = activos[0], activos[-1] + 1
        self.sp, self.ap = sp[a:b], ap[a:b]
        self.sonoro = f0[a:b] > 0
        # Solo graves (150-1000 Hz): ahí suena la vocal y casi nada la "s".
        hz = np.arange(sp.shape[1]) * SR / 2 / (sp.shape[1] - 1)
        graves = sp[a:b][:, (hz > 150) & (hz < 1000)].sum(axis=1)
        self.graves = 10 * np.log10(graves + 1e-12)
        self.n = b - a

    def nucleo(self):
        """Tramo de la vocal: sonoro, seguido y cerca de la energía máxima."""
        fuerte = self.sonoro & (self.graves > self.graves.max() - 9)
        a = b = int(np.argmax(np.where(fuerte, self.graves, -np.inf)))
        while a > 0 and fuerte[a - 1]:
            a -= 1
        while b < self.n and fuerte[b]:
            b += 1
        return a, b


_clips = {}


def clip(silaba):
    if silaba not in _clips:
        _clips[silaba] = Clip(silaba)
    return _clips[silaba]


def estirar(desde, hasta, cuadros):
    return np.linspace(desde, max(desde, hasta - 1), max(1, cuadros))


def tomar(c, pos):
    """Cuadros de `c` en posiciones fraccionarias."""
    i = np.clip(np.round(pos).astype(int), 0, c.n - 1)
    return c.sp[i], c.ap[i], c.sonoro[i]


def cuadros_silaba(silaba, dur):
    """Espectro de la sílaba cantada durante `dur` s desde que suena la vocal.

    Devuelve también cuántos cuadros de consonante van antes del pulso.
    """
    n = max(8, round(dur / PASO))
    archivo = AUDIO / f"v_{silaba}.mp3"
    m = re.fullmatch(r"([^aeiou]*)([aeiou])([^aeiou]*)", silaba)
    if m is None:
        raise ValueError(f"sílaba no cantable: {silaba}")
    ataque, vocal, coda = m.groups()
    trozos = []
    ini = clip(silaba if archivo.exists() else ataque + vocal)
    v0, v1 = ini.nucleo()
    # La consonante (como mucho 160 ms) queda a su velocidad natural.
    antes = min(v0, round(0.16 / PASO)) if ataque else 0
    if antes:
        trozos.append(tomar(ini, np.arange(v0 - antes, v0)))
    if not coda:
        fin = v0 + max(4, round((v1 - v0) * 0.8))
        trozos.append(tomar(ini, estirar(v0, fin, n)))
    else:
        c = ini if archivo.exists() else clip(vocal + coda)
        w0, w1 = c.nucleo()
        # Lo que sigue al centro de la vocal es la consonante final.
        corte = w0 + round((w1 - w0) * 0.55)
        final = min(c.n - corte, round(0.17 / PASO), n // 2)
        cola = estirar(corte, c.n, final) if c.n - corte > final else (
            np.arange(corte, corte + final))
        largo = n - final
        if c is ini:
            trozos.append(tomar(ini, estirar(v0, corte, largo)))
        else:
            medio = v0 + round((v1 - v0) * 0.6)
            sp, ap, so = tomar(ini, estirar(v0, medio, largo))
            # La unión de los dos audios se funde en los últimos 60 ms.
            k = min(largo, round(0.06 / PASO))
            sp2, ap2, _ = tomar(c, np.full(k, corte))
            peso = np.linspace(0, 1, k)[:, None]
            nivel = sp[-k:].sum(axis=1).mean() / sp2.sum(axis=1).mean()
            sp[-k:] = np.exp((1 - peso) * np.log(sp[-k:] + 1e-16)
                             + peso * np.log(sp2 * nivel + 1e-16))
            ap[-k:] = (1 - peso) * ap[-k:] + peso * ap2
            trozos.append((sp, ap, so))
        trozos.append(tomar(c, cola))
    sp = np.concatenate([t[0] for t in trozos])
    ap = np.concatenate([t[1] for t in trozos])
    so = np.concatenate([t[2] for t in trozos])
    so[antes:antes + max(4, n // 2)] = True
    return sp, ap, so, antes


def cantar(silaba, hz, dur):
    """Devuelve (audio, segundos de consonante antes del pulso)."""
    sp, ap, sonoro, antes = cuadros_silaba(silaba, dur)
    t = (np.arange(len(sp)) - antes) * PASO
    # Llega a la nota desde un poco abajo y vibra solo en las notas largas.
    desvio = -0.6 * np.exp(-np.maximum(t, 0) / 0.035)
    vibrato = 0.22 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.35) / 0.3, 0, 1)
    f0 = np.where(sonoro, hz * 2 ** ((desvio + vibrato) / 12), 0.0)
    y = pyworld.synthesize(f0, sp.copy(order="C"), ap.copy(order="C"), SR,
                           PASO * 1000)
    centro = y[round(antes * PASO * SR):]
    y = y / (np.sqrt(np.mean(centro ** 2)) + 1e-9) * 0.13
    a, z = round(0.006 * SR), round(0.045 * SR)
    y[:a] *= np.linspace(0, 1, a)
    y[-z:] *= np.linspace(1, 0, z)
    return y, antes * PASO


# ------------------------------------------------------------ instrumentos


def sumar(pista, audio, inicio):
    i = round(inicio * SR)
    if i < 0:
        audio, i = audio[-i:], 0
    audio = audio[:max(0, len(pista) - i)]
    pista[i:i + len(audio)] += audio


def pulsada(hz, dur, vol, armonicos=(1, 0.35, 0.12), caida=0.45):
    """Cuerda o láminas: ataque rápido y caída exponencial."""
    t = np.arange(round(dur * SR)) / SR
    y = sum(a * np.sin(2 * np.pi * hz * (k + 1) * t) * np.exp(-t * k * 3)
            for k, a in enumerate(armonicos))
    y *= np.exp(-t / caida) * np.clip(t / 0.004, 0, 1)
    z = min(len(y), round(0.03 * SR))
    y[-z:] *= np.linspace(1, 0, z)
    return y * vol


def maraca(rng, vol):
    t = np.arange(round(0.07 * SR)) / SR
    ruido = np.diff(rng.standard_normal(len(t) + 1))
    return ruido * np.exp(-t / 0.018) * vol


def bombo(vol):
    t = np.arange(round(0.18 * SR)) / SR
    return np.sin(2 * np.pi * (55 * t + 2.2 * (1 - np.exp(-t / 0.03)))) * (
        np.exp(-t / 0.06) * vol)


def acorde(nombre):
    raiz = re.match(r"[A-G][#b]?", nombre)[0]
    base = hercios(raiz + "3")
    while base > hercios("F3") * 1.01:
        base /= 2
    tercera = 3 if nombre.endswith("m") else 4
    return base, [base * 2 * 2 ** (s / 12) for s in (0, tercera, 7)]


def acompanar(pista, rng, nombre, t0, negra, compas):
    bajo, notas = acorde(nombre)
    # Bajo en el primer pulso (y en el tercero, a cuatro).
    sumar(pista, pulsada(bajo, negra * 1.8, 0.16, (1, 0.5, 0.2)), t0)
    sumar(pista, bombo(0.2), t0)
    if compas == 4:
        sumar(pista, pulsada(bajo * 1.5, negra * 1.8, 0.12, (1, 0.5, 0.2)),
              t0 + 2 * negra)
        sumar(pista, bombo(0.14), t0 + 2 * negra)
    for p in range(compas):
        if compas == 4 and p % 2 == 0:
            continue
        if compas == 3 and p == 0:
            continue
        for k, hz in enumerate(notas):  # rasgueo de ukelele
            sumar(pista, pulsada(hz, negra * 0.9, 0.045, (1, 0.6, 0.35, 0.2), 0.2),
                  t0 + p * negra + k * 0.012)
    for p in range(compas * 2):
        sumar(pista, maraca(rng, 0.016 if p % 2 else 0.028), t0 + p * negra / 2)


# ----------------------------------------------------------------- canción


def silabas_de(letra):
    """[(palabra, [sílabas visibles])] de una letra con guiones."""
    return [p.split("-") for p in letra.split()]


def limpia(s):
    plana = re.sub(r"[^a-zñ]", "", s.lower().translate(SIN_TILDE))
    # "y" suena "i", y la "r" inicial de los audios ya suena "rr".
    return "i" if plana == "y" else plana.replace("rr", "r")


def componer(cancion):
    negra = 60 / cancion["pulso"]
    compas = cancion["compas"]
    versos = cancion["versos"]
    intro = 2
    compases = intro + sum(
        len(cancion["partes"][v["parte"]]["acordes"].split()) for v in versos) + 2
    total = compases * compas * negra + 1.0
    voz = np.zeros(round(total * SR))
    musica = np.zeros_like(voz)
    rng = np.random.default_rng(7)

    primera = cancion["partes"][versos[0]["parte"]]
    ultimo = cancion["partes"][versos[-1]["parte"]]["acordes"].split()[-1]

    def melodia(parte, t, vol):
        for ficha in parte["melodia"].split():
            nota, b = ficha.split(":")
            sumar(musica, pulsada(hercios(nota) * 2, 0.7, vol, (1, 0.1, 0.3), 0.25), t)
            t += float(b) * negra

    # Entrada: las láminas tocan el primer verso.
    t = 0.0
    for a in primera["acordes"].split()[:intro]:
        acompanar(musica, rng, a, t, negra, compas)
        t += compas * negra
    melodia(primera, 0.0, 0.10)

    salida = []
    for v in versos:
        parte = cancion["partes"][v["parte"]]
        notas = [f.split(":") for f in parte["melodia"].split()]
        palabras = silabas_de(v["letra"])
        planas = [s for p in palabras for s in p]
        if len(planas) != len(notas):
            raise ValueError(f"{v['letra']}: {len(planas)} sílabas, {len(notas)} notas")
        for k, a in enumerate(parte["acordes"].split()):
            acompanar(musica, rng, a, t + k * compas * negra, negra, compas)
        melodia(parte, t, 0.045)
        tiempos, u = [], t
        for k, (s, (nota, b)) in enumerate(zip(planas, notas)):
            dur = float(b) * negra
            # Deja sitio a la consonante de la sílaba siguiente.
            y, antes = cantar(limpia(s), hercios(nota), max(0.16, dur - 0.05))
            sumar(voz, y, u - antes)
            tiempos.append([round(u * 1000), round((u + dur) * 1000)])
            u += dur
        it = iter(tiempos)
        salida.append({
            "figura": v["figura"],
            "palabras": [[{"texto": s, "ini": (x := next(it))[0], "fin": x[1]}
                          for s in p] for p in palabras],
        })
        t += len(parte["acordes"].split()) * compas * negra

    # Cierre: el último acorde, dos veces, y una nota final.
    acompanar(musica, rng, ultimo, t, negra, compas)
    for k, hz in enumerate(acorde(ultimo)[1]):
        sumar(musica, pulsada(hz * 2, 1.8, 0.09, caida=0.7), t + compas * negra + k * 0.05)

    eco = np.zeros_like(voz)  # un poco de sala para la voz
    for ms, g in ((31, 0.16), (53, 0.11), (89, 0.07)):
        d = round(ms * SR / 1000)
        eco[d:] += voz[:-d] * g
    mezcla = voz + eco + musica * 0.75
    mezcla = np.tanh(mezcla / np.abs(mezcla).max() * 1.5) / np.tanh(1.5) * 0.9
    return mezcla, voz, salida


def guardar(y, ruta):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1",
         "-i", "-", "-af", "loudnorm=I=-17:TP=-1.5", "-ar", str(SR),
         "-b:a", "48k", str(ruta)],
        input=y.astype(np.float32).tobytes(), check=True)


def main():
    datos = json.loads((AQUI / "partituras.json").read_text(encoding="utf-8"))
    canciones = []
    for c in datos["canciones"]:
        mezcla, _, versos = componer(c)
        guardar(mezcla, APP / "assets" / "canciones" / f"{c['id']}.mp3")
        canciones.append({
            "id": c["id"], "mundo": c["mundo"], "titulo": c["titulo"],
            "audio": f"canciones/{c['id']}.mp3",
            "pulso": c["pulso"], "versos": versos,
        })
        print(c["id"], f"{len(mezcla) / SR:.1f} s")
    destino = APP / "assets" / "books" / "silabilandia" / "canciones.json"
    destino.write_text(
        json.dumps({"canciones": canciones}, ensure_ascii=False, indent=1) + "\n",
        encoding="utf-8")


if __name__ == "__main__":
    main()
