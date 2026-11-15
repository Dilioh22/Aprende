# Contexto del proyecto: Juego NACHOS (para continuar en Flutter)

> Pega este archivo al iniciar el trabajo en la app Flutter. Resume lo hecho hasta el 15-nov-2026. No inventes datos que no estén aquí o en los archivos de `assets/nacho/`.

## 1. Qué es
- Juego **animado e interactivo** para niños de **primaria** que aprenden a leer **poco a poco, actividad por actividad**.
- Base: PDF **"Libro Nacho"** (48 páginas, libro inicial de lectura colombiano, editorial Susaeta). El juego sigue el flujo del libro: varias palabras de la sílaba → frase con imagen.
- Idioma de la app y de las instrucciones: **español**. Personaje guía: **Lalo**.
- Dueño del proyecto: Dilio (Honduras). Stack propio: Flutter (también usa Rive en Silabito HN).

## 2. Qué existe hoy
- **Prototipo web** (un solo HTML): https://claude.ai/artifact/XNiVg6rRsvor4EBkvUMVZ6 — referencia de comportamiento. Copia en `assets/nacho/prototipo_html/nacho_prototipo.html`.
- **Contenido ya separado del código** en `C:\Sistemas\Aprende\assets\nacho\`:
  - `niveles.json` — 3 mundos, 45 niveles.
  - `imagenes.json` — mapa palabra → ruta de imagen.
  - `imagenes/` — dibujos (JPG de Canva, y algunos SVG propios). Nombres sin tildes; la ñ queda como `_tilde` (p. ej. `aran_tildea.jpg` = araña). **Usar siempre `imagenes.json`** para resolver la ruta.
  - `LEEME.md` — registro de assets en `pubspec.yaml`.

## 3. Formato de `niveles.json`
Por nivel: `orden`, `id`, `mundo` (1-3), `etiqueta`, `silabas` (lista), `palabras` (lista), `palabrasConImagen` (palabras para actividades con imagen), `frases` (lista), `color` (hex).
Mundos: **1 = letras y sílabas** (24 niveles), **2 = sílabas inversas** (9), **3 = sílabas trabadas** (12).

## 4. Mecánica del juego (tal como está en el prototipo)
Cada nivel arma una secuencia de actividades:
1. **Mira y escucha** — se muestra una imagen y la palabra; se pronuncia por voz.
2. **Aprende** — el niño toca la sílaba o la palabra que se le pide (con voz). Si falla, mensaje y, tras 2 errores, se resalta la correcta.
3. **Escucha y toca** (hasta 4 sílabas) — se dice una sílaba y se elige entre 4.
4. **¿Cómo se llama?** (hasta 3) — imagen y 3 palabras para elegir.
5. **Arma la palabra** (hasta 3) — ordenar sílabas tocando o arrastrando.
6. **Frases** (2) — la primera con **trazado con el dedo** ("Copia esta frase") y luego **Ordena la frase** (tocar palabras en orden), con mini-imágenes de las palabras que tienen dibujo.
- **Resultado:** 3 estrellas si fallos ≤ 1, 2 si ≤ 4, 1 si más. Cada nivel superado da un **sticker** (álbum en el mapa). Confeti al acertar.
- **Mapa:** camino por mundos con el siguiente nivel resaltado; se guarda el progreso (en la web `localStorage` clave `lalo`; en Flutter usar `shared_preferences`).
- **Voz:** en la web se usa Web Speech; en Flutter planear `flutter_tts` (español).
- **Separación en sílabas:** el prototipo tiene un silabeador propio en JS (ch, ll, rr, qu, gu, diptongos); habría que portarlo a Dart o precalcular las sílabas por palabra.

## 5. Reglas de contenido (decididas con el dueño)
- **Cada palabra que se muestre debe tener su imagen.** Si una palabra no se puede dibujar, se cambia por otra con las mismas sílabas.
- Si una palabra es regional o dudosa, se investiga en internet antes de ilustrarla (ej.: "pila" = lavadero/tanque en Honduras).
- No inventar contenido del libro; ceñirse a lo que el PDF trae.

## 6. Estado de las imágenes (a 15-nov-2026)
- ~250 palabras con dibujo; ~296 archivos en `imagenes/`.
- Las lecciones ya usan **solo palabras con imagen** (si faltaban, se completaron con palabras ilustradas con la misma sílaba).
- Aún **sin imagen suficiente**: lecciones gu, ge, xi, pr, pl, cl, gl (pocas palabras ilustradas). Hoja de Canva pendiente: plaza, templo, placa, plomo, clase, clima, gladiolo, tecla, primero.
- Sin imagen (27 palabras en lecciones): p. ej. hay muchas palabras abstractas (uno, nada, todo, duda, hoy, muy, hay, soy, estoy, dime, pide…) que conviene **reemplazar por palabras concretas con las mismas sílabas**.

## 7. Cómo se hicieron las imágenes
- Generadas en **Canva** (generate-image, 1:1) como **hoja de pegatinas 3×3** (9 palabras por hoja) y luego recortadas a JPG cuadrado. Cuota de Canva muy limitada: ~1 hoja cada ~5 min o menos, a veces horas.
- Estilo: pegatinas infantiles de libro de lectura ilustrado, fondo blanco, sin texto.

## 8. Plan técnico acordado
1. Terminar este libro (ilustraciones y reemplazo de palabras abstractas).
2. Pasar a **Flutter** con el contenido en datos externos: una carpeta por libro (`assets/nacho/`, `assets/<libro2>/`…) con el mismo formato de `niveles.json`; la app carga el libro elegido.
3. Animaciones del personaje con **Rive** o Lottie.
4. Luego agregar libros de más grados.

## 9. Pendientes inmediatos
- [ ] Estructura del proyecto Flutter y cargador de `niveles.json` / `imagenes.json`.
- [ ] Portar las 6 actividades y el mapa.
- [ ] Silabeador en Dart (o precalcular sílabas).
- [ ] TTS en español y progreso con `shared_preferences`.
- [ ] Completar ilustraciones faltantes y reemplazar palabras abstractas.
