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
- Letra y melodía originales en `tools/gen_canciones/partituras.json`. `grabar.mjs` graba los versos enteros (en la PC), `cantor.py` los canta y `python generar.py` (requiere ffmpeg, numpy, pyworld y praat-parselmouth) crea los mp3 de `app/assets/canciones/`. Si se graba de nuevo un verso, hay que rehacer sus marcas en `voz/marcas.json`.
- En cuentos y canciones, los personajes se dibujan solo en `lib/features/extras/character.dart`.

## Pizarra
- "Pizarra" (barra del mapa, `lib/features/board/`): rondas de 5 palabras que se forman arrastrando o tocando letras. Salen de `palabrasConImagen` de los niveles ya abiertos, de 3 a 6 letras; las reglas (letras de sobra, palabras con guía) están en `lib/domain/board_round.dart`. No da estrellas ni entra en el resumen para padres.
- La pizarra y las fichas son 3D dibujado en el momento (`board_solids.dart`), sin archivos nuevos; las letras usan las hojas de `assets/letras/`.
- "mani" está sin tilde en `niveles.json` y por eso no sale en la pizarra (`_misspelled`); al corregirla, quitarla de ahí.

## Voz
- Audios pregenerados en `app/assets/audio/` (voz neuronal es-MX) con `tools/gen_voz/generar.mjs`; la voz del dispositivo (`flutter_tts`) es el respaldo.
- Los cuentos anotan en `app/assets/audio/tiempos.json` cuándo suena cada palabra. Mientras una página no tenga audio, se lee palabra por palabra.
- Al agregar sílabas, palabras, frases o cuentos: `cd tools/gen_voz && node generar.mjs` (para rehacer audios existentes: `CLAVES=clave1,clave2 FORZAR=1 node generar.mjs`).
- "Repite y escúchate" graba la voz del niño (`lib/core/speech/voice_recorder.dart`). La grabación no sale del teléfono: va a la carpeta temporal y se borra al grabar otra vez o al salir de la actividad. No corrige ni da puntos.

## Perfiles, resumen para padres y tipo de letra
- Hasta 3 perfiles por teléfono (`PlayerRepository.maxPlayers`). "Para padres" está en "¿Quién juega?" y pide una multiplicación.
- El resumen sale de la tabla `attempts`: una fila por sílaba reconocida en "Escucha y toca" y "Arma la palabra", con si acertó a la primera. Las reglas (domina, le cuesta) están en `lib/domain/syllable_stats.dart`. Cada lección repasa hasta 2 sílabas difíciles de otros niveles.
- El tipo de letra se guarda por jugador en `app_prefs`. Todo texto que el niño lee (sílaba, palabra, frase) debe usar `LetterText`, o `letters: true` en `OptionButton` y `DashedSlots`.
- Si cambian las `silabas` o el `trazo` de `niveles.json`: `python tools/gen_trazos/generar.py` (la cursiva se guarda por palabras; `trace_checker_test` avisa si falta alguna).

## Matemáticas
- La app abre en `/inicio` (Español o Matemáticas). Español sigue en `/`; Matemáticas está en `/matematicas`, sus lecciones en `/mate/:id` y las tablas en `/tablas` y `/tabla/:n`.
- 8 mundos en `app/lib/domain/math/math_levels.dart`: números del 1 al 5, hasta el 10 (y el 0), contar figuras y objetos, hasta el 20, sumar, restar, multiplicar y dividir. El primer nivel de cada mundo está siempre abierto; los demás se abren en orden.
- Los ejercicios se arman al azar en `math_generator.dart`. Conocer un número es enseñanza y no da puntos.
- El progreso se guarda con el libro `matematicas`, aparte del de Español.
- Todo es 3D: los números y signos son letras de `app/assets/letras/`, y los 14 objetos salen de `tools/gen_figuras_3d/objetos.js` a `app/assets/numeros/`.
- Las frases están en `math_speech.dart`. Al cambiar una: `ACTUALIZAR=1 flutter test test/math_speech_test.dart` y luego `node generar.mjs` en `tools/gen_voz`.

## Juegos, Crear, Trazar y áreas
- `/juegos` abre desde el inicio. Los juegos son Memoria, Rompecabezas, Lógica (series, sombras, el diferente y canastas), Letra inicial y Emociones: 33 niveles en `app/lib/domain/games/game_level.dart`. Todos están abiertos desde el principio.
- Los ejercicios se arman al azar en `game_generator.dart`. En Letra inicial nunca salen juntas letras que suenan igual (b y v; c, s y z). Emociones no resta estrellas: conocer una emoción no es un examen, y en las situaciones vale cualquier cara con sentido.
- El progreso se guarda con los libros `juegos` y `trazar`, aparte de Español y Matemáticas.
- `/trazar` tiene las letras y los números del 0 al 9, con trazo de arcoíris sobre una hoja cuyo paisaje se colorea. Las guías salen de `tools/gen_trazos/generar.py`.
- `/crear` tiene Mi escena, Dibujo libre, Colorear y Mis obras (hasta 24 por niño).
- `/areas/:player` deja a un adulto elegir hasta 3 áreas, que salen primero en el inicio. Aparece al crear un perfil y se cambia en "Para padres".
- No cambia el esquema de la base (sigue en 3): las áreas y las obras van en `app_prefs`, con las claves `areas.<id>` y `obras.<id>`, y se borran con el perfil.
- Las portadas (`Cover`) son solo dibujo y no reciben toques; el toque es de la tarjeta que las contiene.
- Las 18 caras de `app/assets/emociones/` salen de `node render.mjs --emociones` en `tools/gen_figuras_3d`. En Linux sin tarjeta gráfica, `CHROME` debe apuntar a un script que abra Chromium con `--no-sandbox --use-angle=swiftshader --enable-unsafe-swiftshader`.
- Las frases están en `game_speech.dart`. Al cambiar una: `ACTUALIZAR=1 flutter test test/game_speech_test.dart` y luego `node generar.mjs` en `tools/gen_voz`.
- Capturas de estas pantallas: `CAPTURAS=/ruta flutter test test/games_flow_test.dart`.
