# Instrucciones habladas, sílabas completas y pronunciación — diseño

Fecha: 2026-11-26 · Rama: `feature/igualar-juego-html` · Idioma de todo: español latinoamericano (`es-MX`).

## Intención
Niños de 4-7 años que no leen bien aún deben ENTENDER qué hacer sin leer el globo de Lalo, y lo que oyen debe sonar bien. Tres problemas reportados por el usuario con capturas del teléfono:
1. Las pantallas no dicen la instrucción en voz alta.
2. Hay familias de sílabas incompletas (nivel Z: `za zo zu`, faltan `ze`, `zi`).
3. Algunas sílabas se pronuncian mal: "lle" se deletrea ("ele, ele, e") en vez de decirse "ye".

## Metas
- Cada pantalla de actividad dice su instrucción al empezar, una sola vez, y luego el objetivo.
- Los niveles de consonante + vocales muestran las cinco vocales a, e, i, o, u.
- Ninguna sílaba ni palabra se deletrea; las que antes fallaban suenan como se leen en Latinoamérica.

## No metas / anti-metas
- No cambiar la voz elegida (`es-MX-DaliaNeural`, estilo "exclama") ni el recorte de silencios.
- No repetir la instrucción en cada turno (cansa al niño).
- No fusionar ni partir niveles: el libro tiene 45 niveles (`content_contract_test`).
- No agregar palabras sin imagen a `palabrasConImagen`.

## Enfoques considerados
- **A. Instrucción + objetivo con una espera fija** (elegido): se dice la instrucción y, tras una espera mayor a su duración, el objetivo; igual que el resto de la app. Cambio pequeño, con pruebas de orden.
- **B. Cola de audios con espera real** (`speakAll` que espere el fin del clip): más robusto pero cambia el sistema de voz entero; descartado para este ajuste.
- **C. Un audio combinado "instrucción + sílaba"** por cada sílaba: explota el número de audios; descartado.
Pronunciación: **reescritura fonética** en ortografía normal (diccionario `pronunciaciones.json`, texto→texto hablado) porque el servicio gratuito de Edge solo acepta `<prosody>` (no `<phoneme>`). Descartado: grabar a mano (fuera de alcance).

## Diseño

### 1. Instrucciones habladas
| Pantalla (archivo) | Texto del globo | Voz: instrucción → objetivo |
|---|---|---|
| Aprende, sílabas (`learn_view.dart`) | Toca la sílaba: X | "Escucha y toca la sílaba correcta" → X |
| Escucha y toca (`syllable_listen_view.dart`) | Escucha y toca la sílaba correcta | igual → la sílaba |
| Aprende, palabras (`learn_view.dart`) | Toca la palabra: X | "Toca la palabra correcta" → X |
| Ordena la frase (`order_sentence_view.dart`) | Escucha y ordena la frase | igual → la frase |
| Arma la palabra (`build_word_view.dart`) | Ordena la palabra | igual → la palabra |
- Una vez al empezar la pantalla; en Aprende se repite solo al pasar de sílabas a palabras. El botón del altavoz repite solo el objetivo.
- Frases nuevas en `phrases.dart` (constantes) y en `tools/gen_voz/textos_fijos.json`; audio nuevo con `node generar.mjs` (solo crea los faltantes).
- La espera entre instrucción y objetivo debe superar la duración del clip de la instrucción (~2,2 s) y respetar `kDoneDelay`/temporizadores (que la vista no se cierre antes: ver error corregido en `aa2de64`).

### 2. Sílabas completas
- Nivel 18 `z`: `silabas = ["za","ze","zi","zo","zu"]` en `app/assets/books/nacho/niveles.json` Y `assets/nacho/niveles.json` (copias idénticas).
- Audio de `ze` y `zi`. Sin palabras nuevas (no hay imágenes de zeta/zigzag/zinc).
- Niveles `c`, `g`, `gu`, `ce`, `qu`, `ge`: se dejan; son pares ortográficos complementarios (`ca co cu` + `ce ci`). Excepciones documentadas en una prueba de contrato nueva: toda familia consonante+vocales debe traer las 5 vocales salvo la lista de excepciones.

### 3. Pronunciación
- `tools/gen_voz/pronunciaciones.json`: texto original → texto hablado (p. ej. `lle`→`ye`, `lla`→`ya`...). La clave del archivo de audio sigue siendo `audioKey(texto original)`. `generar.mjs` lo aplica antes de enviar el SSML.
- Detección objetiva: duración del clip por letra (un clip deletreado dura mucho más); script de revisión reutilizable `tools/gen_voz/revisar_duraciones.mjs` que lista sospechosos. Lo que no se pueda decidir por duración queda en una lista para que el usuario lo escuche.

## Qué se deja al implementador
Redacción exacta de las frases nuevas dentro de lo tabulado, constantes de espera, y el reparto en tareas con TDD.
