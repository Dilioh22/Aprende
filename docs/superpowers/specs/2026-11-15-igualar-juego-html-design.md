# Silabilandia: igualar el juego HTML (imágenes y jugabilidad)

Fecha: 2026-11-15 · Estado: BORRADOR, pendiente de aprobación
Referencia viva: `assets/nacho/prototipo_html/nacho_prototipo.html` (juego "Lalo y las sílabas") y las capturas en `docs/superpowers/specs/reference/`.

## 1. Intención y por qué

La app Flutter (`app/`) ya tiene mapa, lecciones, jugadores, puntos y tutorial, pero **no se siente como el juego HTML** que sirve de modelo. Falta que lo que el niño ve (las ilustraciones) y lo que hace (cómo se juega cada actividad) sea el del HTML. El dueño del proyecto lo pidió así: "imágenes y cómo es la jugabilidad", con las imágenes tomadas de `assets/nacho/imagenes`.

Éxito = un niño que jugó el HTML reconoce la app: mismo flujo por nivel, mismas pistas y reacciones, y las ilustraciones de Canva en todos los lugares donde el HTML las muestra.

## 2. Metas, no metas y antimetas

**Metas**
1. Mostrar las ilustraciones en todos los lugares donde el HTML las muestra (ver §4).
2. Reproducir la jugabilidad del HTML al detalle (ver §5): Mira → Aprende → Escucha y toca → Imagen→palabra → Armar palabra → Frases (+ trazado) → Fin.
3. Mantener lo que la app ya tiene encima del flujo del HTML: jugadores, puntos, y tutorial con práctica sin puntos.
4. Que el aspecto general (búho Lalo, camino de tierra, colores, botones con relieve) siga al HTML.

**No metas**
- Más libros, selector de libro, panel de padres, nube.
- Audios grabados (se mantiene voz sintética `flutter_tts`).
- Archivo Rive `lalo.riv`.
- Cambiar el contenido pedagógico (niveles, sílabas, frases).

**Antimetas (fracaso aunque "funcione")**
- Mostrar el SVG sencillo cuando existe la ilustración JPG de Canva.
- Un nivel que se pueda terminar sin pasar por el flujo del HTML.
- Perder tutorial, jugadores o puntos al igualar el HTML.
- Letra o botones tan chicos que un niño no acierte (mínimo 64 dp).

## 3. Restricciones

- Flutter 3.44 / Dart 3.12, el proyecto existente en `app/` (Riverpod, go_router, Drift, flutter_svg, flutter_animate, flutter_tts, rive).
- Sin dependencia nueva de red. Todo offline.
- Contenido en `app/assets/books/nacho/` (copia de `assets/nacho/`, fuente de verdad en `assets/nacho/`). Las ilustraciones son de Canva propias, no las del libro.
- Los tests existentes (92) deben seguir pasando; se agregan tests por comportamiento nuevo.
- Accesibilidad: lectura para lector de pantalla, respetar "reducir movimiento", sin depender solo del color.

## 4. Imágenes (decidido por el dueño)

Regla: la imagen de una palabra es su **JPG de Canva** si existe; si no, el SVG; si no hay archivo, la palabra no se usa en actividades con dibujo.

Estado de los datos (ya corregido el 2026-11-15): las 259 palabras de `imagenes.json` apuntan a JPG cuando existe (37 reapuntadas) y los niveles listan 57 palabras más con dibujo en `palabrasConImagen`.

Dónde debe verse la ilustración:

| Lugar | Qué se muestra |
|---|---|
| Nodo del mapa | Ilustración de la primera palabra con dibujo del nivel dentro del círculo (borde del color del nivel), píldora con la etiqueta debajo, estrellas debajo si hecho, aro dorado si completado |
| Mira y escucha | Escena cielo/pasto, dibujo grande (230) que se mece, palabra en rosa grande, botón "Seguir ▶" |
| Aprende | Dibujo de la palabra pedida como vista previa; sílaba resaltada en rosa dentro de cada palabra |
| Imagen→palabra, Armar palabra | Dibujo de la palabra (150) con borde amarillo |
| Frases | Hasta 3 mini-dibujos (86) de palabras de la frase; al tocarlos se oye la palabra |
| Fin de nivel | Dibujo del nivel, "¡Ganaste un sticker!" |
| Álbum de stickers (final del mapa) | Un dibujo por nivel completado |

## 5. Jugabilidad (decidido por el dueño: igual al HTML)

Secuencia de un nivel (la genera `ActivityGenerator`, ya portado): Mira, Aprende, hasta 4 Escucha, hasta 3 Imagen→palabra, hasta 3 Armar, hasta 2 Frases (la primera con trazado).

Reglas comunes
- Mensaje de la actividad en el **globo del búho** (con botón 🔊 que repite la voz).
- Barra de avance rayada que sube tras cada actividad. Pausa de ~900 ms al acertar antes de avanzar.
- Acierto: el botón se pone verde y "salta"; salen ⭐✨🎉 como confeti; se dice "muy bien".
- Fallo: el botón tiembla; se cuenta el fallo; se marca la respuesta correcta con un latido (pista).
- Botones de respuesta de colores (naranja `#ff9f1c`, azul `#3a86ff`, rojo `#e8505b`, turquesa `#2a9d8f`, morado `#8e6bd8`).

Por actividad
1. **Mira y escucha**: dice la palabra al abrir y al tocar la imagen. "Seguir" avanza. No puntúa.
2. **Aprende**: cola mezclada de sílabas del nivel y hasta 12 palabras. Muestra "✔ n de total". Pide por voz "Toca la sílaba: X" / "Toca la palabra: X" (con dibujo si es palabra). Acierto: el elemento queda con ✔, se dice, se pasa al siguiente tras 900 ms. Fallo: el elemento se marca ✖ rojo ~700 ms, se dice "no" y cambia el mensaje; tras **2 fallos seguidos** late la respuesta correcta. Tocar algo ya hecho repite su voz. Al terminar todo: "¡Muy bien! Ya sabes todo" y se habilita "Practicar ▶". No puntúa.
3. **Escucha y toca**: dice la sílaba; 4 opciones (la correcta + 3 del nivel).
4. **Imagen→palabra**: dibujo + 3 opciones (la correcta + 2 distractores del nivel, o de todo el libro si faltan). Tocar el dibujo dice la palabra; el botón 🔊 dice "¿Cómo se llama?".
5. **Armar palabra**: dice la palabra al abrir; casillas con borde punteado "toca o arrastra"; las sílabas mezcladas se **tocan o se arrastran** a la casilla en orden; al colocar bien se dice la sílaba; al completar se dice la palabra.
6. **Frases**: dice la frase; mini-dibujos tocables; las palabras mezcladas se tocan en orden. Si es la primera: tras ordenarla, mensaje "Ahora cópiala" y **trazado**, tal como lo hace el HTML: título "Copia esta frase con el dedo ✏️"; lienzo de 210 de alto con borde punteado ámbar; la frase en gris `#d9d9d9`, negrita 44 (32 si ocupa más de 3 renglones), partida en renglones; el niño dibuja con el dedo en rojo `#e8505b` (trazo de 9, redondeado). Dos botones: 🧽 borra lo dibujado y repinta la frase, y "✔ Listo" continúa. **No hay validación**: no se mide cobertura ni forma y no puede fallar; es práctica de escritura libre.
7. **Fin**: confeti, estrellas por fallos (≤1 → 3★, ≤4 → 2★, más → 1★), "¡Ganaste un sticker!", botones ↻ (repetir), 🗺️ (mapa), ▶ (siguiente).

## 6. Lo que se conserva y lo que se decide yo

- **Conservar**: jugadores con alias y avatar, puntos (10 + 5 si a la primera), tutorial con práctica sin puntos la primera vez de cada tipo. *Decisión mía*: el tutorial se muestra antes del flujo del HTML y no lo altera.
- **Búho Lalo**: se extrae el SVG `LALO` embebido en el HTML a un asset (`assets/…/lalo.svg`) y reemplaza al emoji. *Decisión mía*: sirve mientras no exista `lalo.riv`.
- **Tipografía**: el HTML usa Trebuchet MS, que no existe en Android. *Decisión mía*: usar una fuente incluida en la app, redondeada y legible (por ejemplo Nunito o Andika, con licencia libre), para letras de un solo piso.
- **Mapa**: se agrega encabezado "Lalo y las sílabas" con sombra roja, chips 📘 n/45 y ⭐ total, sendero de tierra con puntitos, decoración y el búho junto al nivel actual.

## 7. Criterios de aceptación

- En el mapa y en "Mira y escucha" aparecen JPG de Canva (por ejemplo `mama.jpg` y no `mama.svg`).
- Un jugador automático puede completar el nivel `v` y el nivel `m` siguiendo el flujo del §5, incluida la pista a los 2 fallos y el trazado.
- Tras completar un nivel aparece su dibujo en el álbum.
- Las 6 actividades funcionan con toque; "Armar palabra" también con arrastre.
- Los 92 tests actuales siguen pasando y `flutter analyze` queda limpio.

## 9. Aclaraciones tras la revisión (decisiones mías, marcadas)

Un revisor leyó este documento como constructor y preguntó lo siguiente. Respuestas:

1. **¿Reescribir o adaptar?** *Mi decisión: adaptar.* La lógica ya coincide con el HTML (`ActivityGenerator`, silabeo, estrellas por fallos, desbloqueo, guardado de resultados); lo que cambia es sobre todo la **capa visual y de interacción**: dibujos, globo del búho, colores, pistas, arrastre, trazado, confeti y álbum. Se conservan el modelo de datos y las pantallas actuales y se modifican; no conviven dos flujos.
2. **Tutorial y flujo.** *Mi decisión:* el tutorial se muestra **una vez por jugador y por tipo de actividad**, justo antes de la primera vez que aparece ese tipo, y el ejercicio de esa primera vez es de práctica (sin puntos ni fallos). "Mira" y "Aprende" también lo tienen, pero como no puntúan, la práctica no cambia nada. Después de eso el nivel sigue el flujo del §5 sin interrupciones.
3. **Puntos y estrellas.** *Mi decisión: seguir al HTML.* En el HTML los fallos de "Aprende" **sí** cuentan para las estrellas del nivel (aunque no dé puntos). Hoy la app los ignora: se corrige. Los puntos (10 + 5 a la primera) siguen siendo solo de las actividades puntuables, medidos por actividad. Las prácticas del tutorial no cuentan ni puntos ni fallos.
4. **"Al detalle".** *Mi decisión:* manda lo escrito en este documento; si el HTML lo contradice en algo no listado en §6 (lo que se conserva o cambia a propósito), manda el HTML. Los sonidos de efectos no existen en el HTML (solo voz), por lo que no se agregan; los tiempos (≈900 ms, ≈700 ms, ≈450 ms) se replican. El jugador automático es un test de widgets que toca los botones como un niño (ya existe uno para el nivel `v`).
5. **Búho.** *Mi decisión:* extraer el SVG con `flutter_svg`; si no renderiza bien, redibujarlo con `CustomPaint`. No se vuelve al emoji.
6. **Niveles.** Son 45 en 3 mundos (24 / 9 / 12). `ActivityGenerator` ya corre sobre los 45 reales con un test; con pocas palabras con dibujo genera menos actividades de ese tipo, sin fallar. Tras la corrección de datos (§4) todos los niveles tienen más palabras con dibujo que antes.
7. **Trazado.** Resuelto en §5.6: sin validación y sin posibilidad de fallo.
8. **Fuente.** *Mi decisión:* incluir los archivos de la fuente en `assets` (no depender de la red), y respetar el tamaño de texto del sistema.

## 8. Qué se deja al implementador

- Cómo se organiza el código de cada actividad y del trazado.
- La librería o técnica del confeti y del trazado (preferir lo que ya está en el proyecto).
- El orden de entrega, siempre que se cumplan §4 y §5.
