# Contexto del proyecto: Silabilandia

Juego para niños que aprenden a leer **sílaba por sílaba**, en español, con la mascota **Lalo**. App Flutter en `app/`.

## Contenido
- Todo el contenido vive en `app/assets/books/silabilandia/` (un paquete por libro):
  - `manifest.json`: id, título, versión, licencia.
  - `niveles.json`: 3 mundos y 45 niveles. Por nivel: `orden`, `id`, `mundo`, `etiqueta`, `silabas`, `palabras`, `palabrasConImagen`, `frases`, `color`.
    Mundos: **1 = letras y sílabas**, **2 = sílabas inversas**, **3 = sílabas trabadas**.
  - `cuentos.json`: 9 cuentos de 5 páginas. `nivel` es el que hay que completar para abrirlo; el texto solo puede usar sílabas ya vistas hasta ahí (lo comprueba `stories_songs_content_test`).
  - `canciones.json`: letra y tiempos de la canción de cada mundo. **No se edita a mano**: sale de `tools/gen_canciones`.
  - `imagenes.json` y `imagenes/`: dibujos propios (generados con Canva y algunos SVG). Nombres sin tildes; la ñ queda como `_tilde` (p. ej. `aran_tildea.jpg` = araña).
- El contenido es **propio**: sílabas y palabras de uso común, y frases escritas para el juego. No copiar textos ni ilustraciones de libros publicados.

## Reglas de contenido
- Cada palabra que se muestre con dibujo debe tener su imagen en `imagenes.json`.
- Las frases deben ser cortas (caben en el trazo) y usar palabras con audio.
- Si una palabra es regional o dudosa, investigarla antes de ilustrarla.

## Canciones
- Letra y melodía originales en `tools/gen_canciones/partituras.json`. `python generar.py` (requiere ffmpeg, numpy y pyworld) crea los mp3 de `app/assets/canciones/` cantando con los audios de sílabas del juego.
- En cuentos y canciones, los personajes se dibujan solo en `lib/features/extras/character.dart`.

## Voz
- Audios pregenerados en `app/assets/audio/` (voz neuronal es-MX) con `tools/gen_voz/generar.mjs`; la voz del dispositivo (`flutter_tts`) es el respaldo.
- Los cuentos anotan en `app/assets/audio/tiempos.json` cuándo suena cada palabra. Mientras una página no tenga audio, se lee palabra por palabra.
- Al agregar sílabas, palabras, frases o cuentos: `cd tools/gen_voz && node generar.mjs` (para rehacer audios existentes: `CLAVES=clave1,clave2 FORZAR=1 node generar.mjs`).
