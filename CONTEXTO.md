# Contexto del proyecto: Silabilandia

Juego para niños que aprenden a leer **sílaba por sílaba**, en español, con la mascota **Lalo**. App Flutter en `app/`.

## Contenido
- Todo el contenido vive en `app/assets/books/silabilandia/` (un paquete por libro):
  - `manifest.json`: id, título, versión, licencia.
  - `niveles.json`: 3 mundos y 45 niveles. Por nivel: `orden`, `id`, `mundo`, `etiqueta`, `silabas`, `palabras`, `palabrasConImagen`, `frases`, `color`.
    Mundos: **1 = letras y sílabas**, **2 = sílabas inversas**, **3 = sílabas trabadas**.
  - `imagenes.json` y `imagenes/`: dibujos propios (generados con Canva y algunos SVG). Nombres sin tildes; la ñ queda como `_tilde` (p. ej. `aran_tildea.jpg` = araña).
- El contenido es **propio**: sílabas y palabras de uso común, y frases escritas para el juego. No copiar textos ni ilustraciones de libros publicados.

## Reglas de contenido
- Cada palabra que se muestre con dibujo debe tener su imagen en `imagenes.json`.
- Las frases deben ser cortas (caben en el trazo) y usar palabras con audio.
- Si una palabra es regional o dudosa, investigarla antes de ilustrarla.

## Voz
- Audios pregenerados en `app/assets/audio/` (voz neuronal es-MX) con `tools/gen_voz/generar.mjs`; la voz del dispositivo (`flutter_tts`) es el respaldo.
- Al agregar sílabas, palabras o frases: `cd tools/gen_voz && node generar.mjs` (para rehacer audios existentes: `CLAVES=clave1,clave2 FORZAR=1 node generar.mjs`).
- "Repite y escúchate" graba la voz del niño (`lib/core/speech/voice_recorder.dart`). La grabación no sale del teléfono: va a la carpeta temporal y se borra al grabar otra vez o al salir de la actividad. No corrige ni da puntos.
