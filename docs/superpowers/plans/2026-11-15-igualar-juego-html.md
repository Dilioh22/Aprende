# Igualar el juego HTML (imágenes y jugabilidad) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** La app Flutter muestra las ilustraciones de Canva en todos los lugares del juego HTML y reproduce su jugabilidad (pistas, arrastre, trazado, confeti, álbum).

**Architecture:** Se adapta la capa visual y de interacción existente (no se reescribe el dominio). Piezas puras nuevas en `lib/domain/` (con tests unitarios), un "HUD" de lección (globo del búho + altavoz) que cada actividad alimenta, y widgets nuevos reutilizables (`OptionButton` con estados, confeti, trazado).

**Tech Stack:** Flutter 3.44 / Dart 3.12, Riverpod, go_router, Drift, flutter_svg, flutter_animate, flutter_tts. App en `C:\Sistemas\Aprende\app`. Comandos desde esa carpeta.

**Spec:** `docs/superpowers/specs/2026-11-15-igualar-juego-html-design.md` (aprobado). Referencia viva: `assets/nacho/prototipo_html/nacho_prototipo.html` y capturas en `docs/superpowers/specs/reference/`.

## Global Constraints

- Imagen de una palabra: JPG de Canva si existe, si no SVG; palabra sin archivo no se usa en actividades con dibujo (los datos ya están corregidos: `app/assets/books/nacho/imagenes.json` apunta a JPG).
- Botones táctiles ≥ 64 dp (`Tokens.minTouch`). Respetar `MediaQuery.disableAnimations` (sin animaciones ni confeti). Lectura para lector de pantalla en todo control.
- Sin dependencias de red; todo offline. Voz = `SpeechService` (flutter_tts); no se agregan efectos de sonido.
- Paleta (valores exactos): cielo `#8fd3ff`, pasto `#6cc24a`, ámbar `#ffb703`, respuestas naranja `#ff9f1c`, azul `#3a86ff`, rojo `#e8505b`, turquesa `#2a9d8f`, morado `#8e6bd8`, rosa `#d6336c`, sílaba `#7cc6d6`, tarjeta crema `#fffdf4`, sendero `#c99a5b` con borde `#f5deb3`.
- Tiempos: avance tras acierto 900 ms; destello de error 450 ms (✖ en Aprende 700 ms); pista (latido) tras 2 fallos seguidos.
- Estrellas: ≤1 fallo → 3★, ≤4 → 2★, más → 1★. Puntos 10 por actividad puntuable + 5 si a la primera. Los fallos de "Aprende" cuentan para las estrellas, no dan puntos. Mira y Aprende no puntúan. La práctica del tutorial no cuenta puntos ni fallos.
- Tutorial por jugador y por tipo de actividad, sin cambios de comportamiento.
- Los 92 tests actuales deben seguir pasando; solo se modifican los que cubren un comportamiento que esta spec cambia a propósito. `flutter analyze` sin avisos al cerrar cada tarea.
- Notas de pruebas (ya aprendidas): en tests de widget con Drift hay que desmontar el árbol y hacer `pump(10 ms)` al final (Timer(0) de Drift); usar `BookRepository(bundle: PlatformAssetBundle())` por test; esperar carga con `runAsync` + `pump` en bucle; los tests se ejecutan con `flutter test <archivo> -r expanded`.

## Review Focus

1. Nivel cuyas palabras no tienen ninguna imagen utilizable: el nodo del mapa muestra la etiqueta en texto (no crashea ni queda vacío). → Task 12.
2. Palabras con tilde o ñ (`mamá`, `niña`) y sílabas del nivel sin tilde: el resaltado y las comparaciones ignoran tildes. → Task 3.
3. "Reducir movimiento" activo: el nivel completo se puede jugar sin animaciones ni confeti. → Task 4 y Task 15.
4. Salir de una actividad a mitad (botón ←) no deja temporizadores ni confeti pendientes. → Task 4 y Task 7.
5. Pantalla pequeña (360×640) con 4 opciones o 4 palabras de frase: sin desbordes. → Task 8 y Task 9.

---

### Task 0: Commit base

**Files:** Create `C:\Sistemas\Aprende\.gitignore` (ignora `.superpowers/`, `app/build/`, `*.apk`). Repo git ya iniciado en `C:\Sistemas\Aprende` sin commits.

**Interfaces:** Produces: un commit inicial sobre el que el resto mide sus diffs.

- [ ] **Step 1:** `git status --short` debe listar el trabajo existente sin ignorar `app/` ni `docs/`.
- [ ] **Step 2:** Crear `.gitignore` con las tres líneas anteriores; `git add -A`; verificar con `git status --short | grep -c "^A"` > 0 y que NO aparezcan `app/build/` ni `silabilandia-v0.1.apk`.
- [ ] **Step 3:** `git commit -m "chore: baseline de la app Flutter y documentos"`. Ejecutar `cd app && flutter test` → "All tests passed" (92).

---

### Task 1: Búho Lalo como SVG

**Files:**
- Create: `app/assets/brand/lalo.svg`
- Modify: `app/pubspec.yaml` (agregar `- assets/brand/` a `flutter: assets:`), `app/lib/core/mascot/lalo_mascot.dart`
- Test: `app/test/lalo_mascot_test.dart`

**Interfaces:** Consumes: `LaloMascot({LaloMood mood, double size})`, `LaloMood`. Produces: mismo `LaloMascot`; el respaldo muestra el búho en lugar del emoji.

- [ ] **Step 1: Test que falla** en `lalo_mascot_test.dart`: `'muestra el búho SVG cuando no hay archivo Rive'` → `pumpWidget(MaterialApp(home: LaloMascot()))`, esperar 200 ms, `expect(find.byType(SvgPicture), findsOneWidget)` y `expect(find.text('🐴'), findsNothing)`. Actualizar los tests existentes que buscaban `LaloMood.<x>.emoji` para que busquen `SvgPicture`.
- [ ] **Step 2:** Ejecutar `flutter test test/lalo_mascot_test.dart` → FAIL.
- [ ] **Step 3: Extraer el SVG.** La constante `LALO` está en el HTML como template literal con `${O}` (atributos de trazo) y `${eye(...)}`. Obtener su valor ya expandido evaluando `LALO` en la página abierta del HTML (Chrome DevTools `evaluate_script`) o ejecutando el `<script>` en Node; guardar el resultado como SVG válido (quitar `class="mascot"`, dejar `viewBox="0 0 100 110"`) en `assets/brand/lalo.svg`. Comprobar que `flutter_svg` lo renderiza (test). Si algún elemento no es soportado, redibujar esa parte con formas equivalentes; no volver al emoji. En `lalo_mascot.dart`, el widget de respaldo usa `SvgPicture.asset('assets/brand/lalo.svg')` dentro del mismo `Semantics('Lalo, la mascota')`, con el vaivén de `flutter_animate` ya existente (`moveY` ±6% del tamaño, 900 ms, solo si no `disableAnimations`). `LaloMood.emoji` se elimina; `LaloMood.riveValue` se mantiene.
- [ ] **Step 4:** Test pasa; `flutter analyze` limpio.
- [ ] **Step 5:** `git add -A && git commit -m "feat: búho Lalo SVG como mascota"`.

---

### Task 2: Colores de respuesta y estados del botón

**Files:**
- Create: `app/lib/features/lesson/option_button.dart`
- Modify: `app/lib/core/theme/tokens.dart`, `app/lib/features/lesson/activity_views.dart` (quitar `OptionButton`/`OptionState`, importar el nuevo), `app/lib/features/lesson/tutorial_card.dart` y `app/lib/features/players/players_screen.dart` (cambiar import)
- Test: `app/test/option_button_test.dart`

**Interfaces:** Produces:
- `Tokens.optionColors` = `[Color(0xFFFF9F1C), Color(0xFF3A86FF), Color(0xFFE8505B), Color(0xFF2A9D8F), Color(0xFF8E6BD8)]`; además `Tokens.cream` `0xFFFFFDF4`, `Tokens.pink` `0xFFD6336C`, `Tokens.syllableBlue` `0xFF7CC6D6`, `Tokens.dirt` `0xFFC99A5B`, `Tokens.sand` `0xFFF5DEB3`.
- `enum OptionState { idle, right, wrong, hint, used }`.
- `class OptionButton extends StatefulWidget { const OptionButton({required String label, required VoidCallback? onTap, OptionState state = OptionState.idle, Color? color, double fontSize = 30, Key? key}) }`. `color` es el fondo base en `idle`/`hint` (por defecto `Tokens.white`; para respuestas se pasa `Tokens.optionColors[i % 5]`); texto blanco con sombra cuando `color != null`.

Comportamiento exacto: `right` → fondo `Tokens.success` y animación "pop" (escala 1→1.22→1, 500 ms); `wrong` → fondo `Tokens.danger` y "shake" horizontal ±10 px, 450 ms; `hint` → latido (escala 1→1.15, 700 ms, 3 repeticiones); `used` → opacidad 0.25 y `onTap` ignorado. Con `disableAnimations` no hay animación pero sí cambio de color.

- [ ] **Step 1: Tests que fallan** (`option_button_test.dart`): `'idle usa el color dado'` (Container con color `Tokens.optionColors[1]`), `'used ignora el toque'` (tap no llama a onTap), `'right cambia a verde'`, `'wrong muestra rojo'`, `'hint late y luego termina'` (tras `pump(2200 ms)` sin timers pendientes), `'con reducir movimiento no hay animación pero hay color'` (`MediaQuery(disableAnimations: true)`), `'semántica: label y botón'`.
- [ ] **Step 2:** `flutter test test/option_button_test.dart` → FAIL.
- [ ] **Step 3:** Implementar `OptionButton` (usar `flutter_animate` o `AnimationController` propio; cancelar en `dispose`). Mover el código; corregir imports en `tutorial_card.dart`, `players_screen.dart`, `activity_views.dart`.
- [ ] **Step 4:** `flutter test` completo → los 92 + nuevos pasan; `flutter analyze` limpio.
- [ ] **Step 5:** commit `feat: OptionButton con colores y estados del HTML`.

---

### Task 3: Funciones de dominio (fallos de Aprende, resaltado, ícono del nivel)

**Files:**
- Create: `app/lib/domain/highlight.dart`, `app/lib/domain/level_icon.dart`
- Modify: `app/lib/domain/scoring.dart`, `app/lib/domain/lesson_session.dart`
- Test: `app/test/highlight_test.dart`, `app/test/level_icon_test.dart`, `app/test/lesson_session_test.dart`, `app/test/scoring_test.dart`

**Interfaces:** Produces:
- `class Highlight { const Highlight(this.text, {required this.hit}); final String text; final bool hit; }`
- `List<Highlight> highlightSyllables(String word, List<String> levelSyllables)`: parte `word` con `syllabify` y marca `hit` las sílabas que, **sin tildes ni mayúsculas**, coinciden con alguna de `levelSyllables`. Si `levelSyllables.length < 2 && levelSyllables.first.length == 1` devuelve `[Highlight(word, hit: false)]` (regla del HTML).
- `String? levelIconWord(Level level, Map<String, String> imagenes)`: primera palabra de `level.palabrasConImagen` presente en `imagenes`; `null` si ninguna.
- `ScoreCalculator.addMistakes(int count)` suma fallos sin puntos.
- `LessonSession.complete({bool practice = false})`: para Mira/Aprende suma `_itemMistakes` a los fallos totales (vía `addMistakes`) cuando `!practice`; para las demás igual que hoy.

- [ ] **Step 1: Tests que fallan:**
  - `highlight_test`: `highlightSyllables('mamá', ['ma','me','mi','mo','mu'])` → `[Highlight('ma',true), Highlight('má',true)]`; `('amo', …)` → `[('a',false),('mo',true)]`; `('niña', ['ña','ñe'])` marca `ña`; nivel `['a']` → una sola pieza `hit:false`; palabra de una sílaba.
  - `level_icon_test`: devuelve la primera con imagen; salta palabras sin imagen; `null` si ninguna; lista vacía → `null`.
  - `lesson_session_test`: `'los fallos de Aprende cuentan para las estrellas'` (Look, Learn con 6 `mistake()` + complete, resto limpio → `result().stars == 1` y `points == 0` tras Learn); `'la práctica de Aprende no cuenta fallos'` (`complete(practice: true)` → `mistakes == 0`).
  - `scoring_test`: `addMistakes(3)` → `mistakes == 3`, `points` intacto.
- [ ] **Step 2:** ejecutarlos → FAIL.
- [ ] **Step 3:** Implementar. Reusar `syllabify`; normalizar con `NFD` y quitar marcas combinantes (`\u0300-\u036f`).
- [ ] **Step 4:** `flutter test` completo y `flutter analyze` limpios.
- [ ] **Step 5:** commit `feat: resaltado de sílabas, ícono de nivel y fallos de Aprende en estrellas`.

---

### Task 4: Confeti

**Files:**
- Create: `app/lib/features/lesson/confetti.dart`
- Test: `app/test/confetti_test.dart`

**Interfaces:** Produces: `void burstConfetti(BuildContext origin, {int count = 8})`: inserta un `OverlayEntry` con `count` partículas (`⭐ ✨ 🎉` alternados, tamaño 32) que salen del centro del widget de `origin`, suben 140 px con rotación y desvanecen en 1 s, y se quitan solas. Sin efecto si `MediaQuery.disableAnimations`. Si el contexto se desmonta antes, no deja overlays ni timers.

- [ ] **Step 1: Tests que fallan:** `'aparecen partículas y desaparecen en ~1 s'` (tras llamar: `find.text('⭐'), findsWidgets`; tras `pump(1100 ms)`: `findsNothing`); `'sin animaciones no hay confeti'` (`disableAnimations: true` → `findsNothing`); `'desmontar el árbol no deja temporizadores'` (llamar y reemplazar el árbol por `SizedBox`, `pump(1200 ms)` sin excepción "Timer pending").
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Implementar con `Overlay.of(origin)` y `TweenAnimationBuilder`/`AnimationController`; cancelar y quitar en `dispose`/al terminar.
- [ ] **Step 4:** Pasa y `flutter analyze` limpio.
- [ ] **Step 5:** commit `feat: confeti`.

---

### Task 5: Estructura de la lección (HUD: globo del búho, altavoz, tarjeta)

**Files:**
- Create: `app/lib/features/lesson/lesson_hud.dart`
- Modify: `app/lib/features/lesson/lesson_screen.dart`, `app/lib/features/lesson/activity_views.dart` (todas las vistas), `app/lib/features/lesson/tutorial_card.dart`
- Test: `app/test/lesson_hud_test.dart`, actualizar `app/test/lesson_screen_test.dart`

**Interfaces:** Produces:
- `class LessonHud extends ChangeNotifier { String get message; VoidCallback? get onSpeak; void setMessage(String m); void setSpeaker(VoidCallback? f); }` (notifica solo si cambia).
- `ActivityContext` gana `final LessonHud hud` (requerido). Cada vista llama `ctx.hud.setMessage(...)` y `ctx.hud.setSpeaker(...)` en `initState` (vía `addPostFrameCallback`) en lugar de dibujar su propio título y botón 🔊 (se eliminan `_Prompt` y los `SpeakerButton` internos de las vistas).
- Mensajes exactos por actividad: Look "Mira y escucha"; Learn "Toca la sílaba: X"/"Toca la palabra: X"; Syllable "Escucha y toca"; Image "¿Cómo se llama?"; Build "Arma la palabra"; Sentence "Ordena la frase".

Layout de `LessonScreen` (arriba→abajo): fila con botón ← ámbar 64 dp (`Semantics('Salir al mapa')`) + barra de avance rayada verde (`#4cb963` / `#6fd882`, 22 de alto, borde blanco 3); escenario con búho (92) + globo blanco (radio 24, flecha a la izquierda) con botón 🔊 azul `#3a86ff` 64 dp y el mensaje del HUD (1.15 rem); debajo la tarjeta crema (`Tokens.cream`, borde blanco 5, radio 30, sombra 8 px) que contiene la actividad. Fondo: degradado cielo→pasto del HTML (`#8fd3ff`→`#d4f1ff` 45 % → `#9be37a`→`#6cc24a`).

- [ ] **Step 1: Tests que fallan:** `lesson_hud_test`: `setMessage` notifica una vez y no notifica si es igual; `setSpeaker(null)` limpia. En `lesson_screen_test`: tras abrir el nivel `v`, `expect(find.text('Mira y escucha'), findsOneWidget)` está dentro del globo (`find.descendant(of: find.byKey(const Key('lesson-bubble')), …)`), existe `find.bySemanticsLabel('Escuchar otra vez')` una sola vez, y el jugador automático sigue completando el nivel (ajustar sus selectores: el enunciado se lee del globo con `Key('lesson-bubble')`, no del `Text` de 22 pt).
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Implementar `LessonHud` y el layout; migrar las 6 vistas y `TutorialCard` (la tarjeta de tutorial no usa el HUD: oculta globo con mensaje "" o muestra su título).
- [ ] **Step 4:** `flutter test` completo y `flutter analyze` limpios.
- [ ] **Step 5:** commit `feat: lección con globo del búho, altavoz y tarjeta`.

---

### Task 6: Mira y escucha

**Files:** Modify `app/lib/features/lesson/activity_views.dart` (`LookView`). Test: `app/test/look_view_test.dart`.

**Interfaces:** Consumes: `WordImage`, `ActivityContext`, `OptionButton`, `Tokens.pink`.

Comportamiento: escena (degradado cielo `#bfe9ff`→`#e8f8ff` 55 % → pasto `#8fdc6a`→`#6cc24a`, radio 26, borde blanco 5) con el dibujo de la palabra a **230**, que se mece (`moveY` ±8, 2.2 s, repetido; quieto con `disableAnimations`); tocar el dibujo dice la palabra; debajo la palabra en rosa `Tokens.pink`, negrita 48, dentro de una píldora blanca con borde `#ffe08a` 4; botón turquesa `Tokens.optionColors[3]` "Seguir ▶" que llama `onDone`. Dice la palabra al abrir.

- [ ] **Step 1: Tests que fallan:** `'muestra el dibujo, la palabra en rosa y Seguir'` (nivel `m`: `find.text('mamá')` con `style.color == Tokens.pink`, `find.text('Seguir ▶')`); `'tocar el dibujo vuelve a decir la palabra'` (FakeSpeech registra 2 veces `mamá`); `'Seguir llama onDone'`; `'usa el JPG'` (el `Image` del dibujo tiene `AssetImage` que termina en `mama.jpg`).
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** pasa + analyze. **Step 5:** commit `feat: Mira y escucha como el HTML`.

---

### Task 7: Aprende

**Files:** Modify `app/lib/features/lesson/activity_views.dart` (`LearnView`), `app/lib/features/lesson/lesson_screen.dart` (pasar fallos al `LessonSession`: ya ocurre con `ctx.onMistake`). Test: `app/test/learn_view_test.dart`.

**Interfaces:** Consumes: `highlightSyllables`, `WordImage`, `OptionButton`, `LessonHud`, `Tokens.syllableBlue`, `Tokens.pink`.

Comportamiento: cola mezclada = sílabas del nivel + hasta **12** `palabrasConImagen`; contador "✔ n de total" (píldora verde clara); fila de botones de sílaba (fondo `Tokens.syllableBlue`, letra rosa, 76×76); vista previa del dibujo (120) solo cuando se pide una **palabra**; cuadrícula de 3 columnas con las palabras, la(s) sílaba(s) del nivel resaltadas en rosa (`highlightSyllables`). Mensaje del HUD: "Toca la sílaba: X" / "Toca la palabra: X", y se dice. Acierto: el elemento queda `done` (verde claro con insignia ✔), se dice, avanza a los 900 ms. Fallo: el elemento se marca ✖ rojo 700 ms, se dice "no", `ctx.onMistake()`, mensaje "Ups, esa no es. Intenta otra vez" (tras el 2.º fallo seguido: "Inténtalo otra vez. Escucha: X"); desde el 2.º fallo seguido el correcto entra en estado `hint`. Tocar un elemento ya hecho solo repite su voz. Al terminar: mensaje "¡Muy bien! Ya sabes todo", se dice "Muy bien", aparece el botón turquesa "Practicar ▶" (antes deshabilitado, opacidad .35) que llama `onDone`.

- [ ] **Step 1: Tests que fallan:** `'muestra el contador y pide el primer elemento'`; `'una palabra pedida muestra su dibujo; una sílaba no'`; `'la sílaba del nivel se resalta en rosa dentro de las palabras'` (en nivel `m`, un `Text.rich` de `loma` tiene un span rosa con `ma`); `'acierto marca ✔ y avanza tras 900 ms'`; `'fallo marca ✖, dice "no" y cuenta un fallo'` (onMistake llamado 1 vez); `'tras 2 fallos seguidos late la respuesta correcta'`; `'tocar un hecho repite la voz sin contar fallo'`; `'Practicar está deshabilitado hasta terminar'` y `'se habilita al terminar y llama onDone'`; `'salir a mitad no deja timers'` (desmontar y `pump(2 s)` sin excepción).
- [ ] **Step 2:** FAIL. **Step 3:** Implementar (cancelar todos los `Timer` en `dispose`). **Step 4:** pasa + analyze. **Step 5:** commit `feat: Aprende con contador, resaltado, pista y Practicar`.

---

### Task 8: Escucha y toca + Imagen a palabra

**Files:** Modify `activity_views.dart` (`SyllableListenView`, `ImageToWordView`). Test: `app/test/choice_views_test.dart`.

**Interfaces:** Consumes: `OptionButton`, `Tokens.optionColors`, `WordImage`, `burstConfetti`, `LessonHud`.

Comportamiento: ambas usan botones de colores `Tokens.optionColors[i % 5]`. Escucha: emoji 👂 grande (48) sobre las opciones; dice la sílaba al abrir; 🔊 del globo la repite. Imagen: dibujo 150 con borde `#ffe08a` 4; tocar el dibujo dice la palabra; el 🔊 del globo dice "¿Cómo se llama?"; fuente de las opciones 28. Acierto: botón `right` (pop), `burstConfetti(context)`, se dice "muy bien" (Escucha) o la palabra (Imagen), avanza a los 900 ms. Fallo: botón `wrong` (shake 450 ms), `ctx.onMistake()`, y el botón correcto pasa a `hint` (latido). Las opciones no se desbordan con 4 botones en 360×640.

- [ ] **Step 1: Tests que fallan:** `'opciones con colores distintos'`; `'acierto: pop, confeti y avanza a 900 ms'`; `'fallo: wrong, cuenta fallo y el correcto late'`; `'Imagen: tocar el dibujo dice la palabra'`; `'no se desborda en 360x640'` (`tester.view.physicalSize = Size(720, 1280)`, `devicePixelRatio = 2`, sin excepciones de overflow).
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** pasa + analyze. **Step 5:** commit `feat: Escucha e Imagen con colores, pista y confeti`.

---

### Task 9: Armar palabra (tocar o arrastrar)

**Files:** Modify `activity_views.dart` (`BuildWordView`). Test: `app/test/build_word_view_test.dart`.

**Interfaces:** Consumes: `OptionButton`, `burstConfetti`, `Draggable`/`DragTarget` de Flutter.

Comportamiento: dibujo 150; casillas en un contenedor de borde punteado ámbar `#ffb703` (radio 26, fondo `#fff8dc`) con el texto tenue "toca o arrastra" hasta colocar la primera sílaba; las sílabas mezcladas son `Draggable<String>` (feedback con sombra 12) y también se aceptan por toque; el `DragTarget` es el contenedor de casillas. Colocar la sílaba correcta (la siguiente esperada): queda `used`, aparece como casilla verde con animación pop, se dice la sílaba; incorrecta: `wrong` + `ctx.onMistake()` + la sílaba esperada pasa a `hint`. Soltar fuera del contenedor no hace nada y la ficha vuelve. Al completar: se dice la palabra a los 450 ms, `burstConfetti`, `onDone` a los 900 ms.

- [ ] **Step 1: Tests que fallan:** `'tocar sílabas en orden completa la palabra'`; `'arrastrar la sílaba correcta al contenedor la coloca'` (`tester.drag`/`timedDrag` de la ficha al `Key('build-slots')`); `'arrastrar fuera no coloca ni cuenta fallo'`; `'sílaba incorrecta cuenta fallo y la esperada late'`; `'dice cada sílaba al colocarla y la palabra al terminar'` (FakeSpeech); `'no se desborda con 3 sílabas en 360x640'`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** pasa + analyze. **Step 5:** commit `feat: Armar palabra con arrastre`.

---

### Task 10: Frases con mini-dibujos y trazado

**Files:**
- Create: `app/lib/features/lesson/trace_pad.dart`
- Modify: `activity_views.dart` (`OrderSentenceView`)
- Test: `app/test/trace_pad_test.dart`, `app/test/order_sentence_view_test.dart`

**Interfaces:** Produces: `class TracePad extends StatefulWidget { const TracePad({required String phrase, required VoidCallback onDone, Key? key}); }`. Consumes: `OptionButton`, `LessonHud`, `WordImage`.

`TracePad`: título "Copia esta frase con el dedo ✏️"; lienzo (`CustomPaint` + `GestureDetector`/`Listener`) de **210** de alto, borde punteado ámbar 4, fondo blanco, radio 20; la frase en gris `#d9d9d9`, negrita **44** (si ocupa más de 3 renglones, **32**), partida en renglones por ancho (margen 16) y centrada verticalmente; trazo del dedo rojo `Tokens.danger`, ancho 9, extremos redondeados (un toque suelto deja un punto). Botón 🧽 (`OptionButton`, rojo `optionColors[2]`) borra los trazos y repinta la frase; botón "✔ Listo" (verde) llama `onDone`. Sin validación; no puede fallar.

`OrderSentenceView`: hasta **3** mini-dibujos (86, borde `#ffe08a` 3) de las palabras de la frase que tengan imagen (sin repetir), tocar uno dice la palabra; si ninguna tiene imagen, 📖 grande. Palabras mezcladas como botones de colores `optionColors[i % 5]`; se tocan en orden: correcta → `used` + aparece en las casillas (borde punteado ámbar, "toca en orden" hasta la primera); incorrecta → `wrong` + `ctx.onMistake()` + la esperada late. Al completar: se dice la frase, `burstConfetti`; si `activity.trace` mensaje del HUD "Ahora cópiala" y se muestra `TracePad(phrase: sentence, onDone: ctx.onDone)`; si no, `onDone` a los 900 ms.

- [ ] **Step 1: Tests que fallan:** `trace_pad_test`: `'dibujar con el dedo deja trazos (CustomPaint repinta)'` (drag sobre el lienzo; el painter reporta ≥1 trazo); `'un toque suelto deja un punto'`; `'🧽 borra los trazos'`; `'✔ Listo llama onDone aunque no se haya dibujado'`; `'una frase larga usa fuente 32'` (más de 3 renglones a 360 de ancho). `order_sentence_view_test`: `'muestra hasta 3 mini-dibujos y al tocarlos dice la palabra'`; `'orden correcto completa y, con trace, muestra Ahora cópiala'`; `'sin trace continúa solo'`; `'palabra incorrecta cuenta fallo'`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** pasa + analyze. **Step 5:** commit `feat: frases con mini-dibujos y trazado`.

---

### Task 11: Fin de nivel

**Files:** Modify `lesson_screen.dart` (`_ResultView`, `_finish`). Test: actualizar `lesson_screen_test.dart`.

**Interfaces:** Consumes: `levelIconWord`, `burstConfetti`, `WordImage`.

Comportamiento: pantalla final con el dibujo del nivel (130, borde `#ffe08a`; si el nivel no tiene dibujo, no se muestra), estrellas grandes animadas, "¡Felicitaciones!", puntos, "¡Ganaste un sticker!", y botones circulares ↻ (repetir), 🗺️ (mapa) y ▶ (siguiente si existe). Al entrar: `burstConfetti` y se dice "Felicitaciones". El mensaje del globo es "¡Felicitaciones!".

- [ ] **Step 1: Test que falla:** extender `'juega un nivel completo y guarda el resultado'` con: al final existe un `Image` cuyo `AssetImage` termina en `.jpg` (dibujo del nivel `v`), el texto "¡Ganaste un sticker!" y los 3 botones (por semántica 'Repetir', 'Mapa', 'Siguiente').
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** `flutter test` completo + analyze. **Step 5:** commit `feat: fin de nivel con dibujo, confeti y sticker`.

---

### Task 12: Nodos del mapa con ilustración

**Files:** Modify `app/lib/features/map/level_node.dart`, `app/lib/features/map/map_screen.dart`. Test: `app/test/map_screen_test.dart`, `app/test/level_node_test.dart` (nuevo).

**Interfaces:** Consumes: `levelIconWord`. `LevelNode` gana `final String? imagePath` (ruta de asset del dibujo; `null` → muestra `etiqueta` como texto).

Comportamiento: círculo de 96 con el dibujo recortado (JPG con `BoxFit.cover`, SVG con `flutter_svg`), borde de 6 con el color del nivel (gris `#b8b8b8` si bloqueado, dibujo atenuado y con candado encima), debajo píldora con la etiqueta (fondo color del nivel, borde blanco 3, radio 14); si el nivel está completado, aro dorado `#ffc107` y las estrellas (hasta 3) debajo; si es el actual, late (ya existe) y conserva la burbuja "¡Juega!".

- [ ] **Step 1: Tests que fallan:** `level_node_test`: `'con imagePath muestra la imagen y la etiqueta en píldora'`; `'sin imagePath muestra la etiqueta como texto'`; `'bloqueado muestra candado y no abre'`; `'completado muestra estrellas y aro dorado'`. `map_screen_test`: `'el nodo del primer nivel usa el JPG de su primera palabra'` (`find.byType(Image)` incluye un `AssetImage` que termina en `anillo.jpg` para el nivel `v`); los conteos de candados existentes siguen valiendo; regenerar el golden con `--update-goldens` y revisarlo.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar; `MapScreen` calcula `imagePath = book.imagenes[levelIconWord(level, book.imagenes)]`. **Step 4:** `flutter test` completo + analyze. **Step 5:** commit `feat: nodos del mapa con ilustración`.

---

### Task 13: Encabezado, sendero, búho y álbum del mapa

**Files:**
- Create: `app/lib/features/map/sticker_album.dart`
- Modify: `app/lib/features/map/map_screen.dart`, `app/lib/features/map/path_painter.dart`
- Test: `app/test/sticker_album_test.dart`, `app/test/map_screen_test.dart`

**Interfaces:** Produces: `class StickerAlbum extends StatelessWidget { const StickerAlbum({required List<String> imagePaths}); }` (título "🎟️ Mis stickers (n)"; cada sticker 56×56 con fondo `#fff8dc` y radio 14; vacío: "Gana estrellas para llenar tu álbum").

Cambios en el mapa: encabezado "Lalo y las sílabas" (blanco, 2.3 rem, sombra roja `#e8505b` 0/3 px), fila de chips "📘 n/45" (niveles completados) y "⭐ total" (suma de estrellas); la barra con saludo/jugador y mascota se mantiene debajo, compacta. `PathPainter`: sendero de tierra `Tokens.dirt` (ancho 34) con borde `Tokens.sand` y línea de puntos blancos al centro; el tramo recorrido conserva el aspecto pero con marcas verdes. Búho (`LaloMascot`, 70) junto al nivel actual: si su x < 50 % va a +22 %, si no a −22 %, 30 px arriba del nodo. Álbum al final del mapa con las imágenes de los niveles completados (`levelIconWord`).

- [ ] **Step 1: Tests que fallan:** `sticker_album_test`: `'vacío muestra la invitación'`; `'con 2 rutas muestra 2 stickers y el título (2)'`. `map_screen_test`: `'muestra el título y los chips 0/45 y 0'`; `'con 1 nivel completado el álbum tiene 1 sticker y el chip dice 1/45'`; `'hay un búho (SvgPicture) junto al nivel actual'`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** `flutter test` completo + analyze; regenerar y revisar el golden. **Step 5:** commit `feat: mapa con encabezado, sendero, búho y álbum`.

---

### Task 14: Fuente

**Files:** Create `app/assets/fonts/Nunito-Regular.ttf`, `Nunito-Bold.ttf` (licencia OFL, descargados del repositorio oficial de Nunito; guardar la licencia en `app/assets/fonts/OFL.txt`); Modify `app/pubspec.yaml` (`fonts:` con familia `Nunito`, pesos 400 y 700), `app/lib/core/theme/app_theme.dart`. Test: `app/test/theme_test.dart`.

**Interfaces:** Produces: `buildTheme()` con `fontFamily: 'Nunito'`.

- [ ] **Step 1: Test que falla:** `'el tema usa Nunito'` (`buildTheme().textTheme.bodyMedium?.fontFamily == 'Nunito'`) y `'el texto respeta el tamaño del sistema'` (un `Text` bajo `MediaQuery(textScaler: TextScaler.linear(1.5))` crece).
- [ ] **Step 2:** FAIL. **Step 3:** Agregar archivos y tema; no usar `google_fonts` (offline). **Step 4:** pasa; revisar que los golden no cambian de forma inesperada (regenerar y revisar). **Step 5:** commit `feat: fuente Nunito incluida`.

---

### Task 15: Jugador automático en `v` y `m`, y APK

**Files:** Modify `app/test/lesson_screen_test.dart`. Crear `C:\Sistemas\Aprende\silabilandia-v0.2.apk` (no se versiona).

- [ ] **Step 1: Tests que fallan/pasan:** `'juega el nivel v completo'` y `'juega el nivel m completo'` con el jugador automático: resuelve Mira (Seguir), Aprende (toca lo pedido; en un elemento comete 2 fallos seguidos y comprueba que el correcto pasa a `hint`), Escucha, Imagen (prueba opciones), Armar (toque y, en una, arrastre), Frases (con `trace`: tras ordenar aparece "Ahora cópiala", dibuja un trazo y pulsa "✔ Listo"). Comprobar: resultado guardado con 1–3 estrellas, los fallos de Aprende bajan las estrellas esperadas, y el álbum del mapa (en otro test) muestra el sticker.
- [ ] **Step 2: Reducir movimiento:** un test repite el nivel `v` con `MediaQuery(disableAnimations: true)` y debe completarse (sin confeti pendiente ni timers).
- [ ] **Step 3:** `flutter analyze` limpio y `flutter test` completo en verde. Compilar: `flutter build apk --release --no-pub`; copiar `app/build/app/outputs/flutter-apk/app-release.apk` a `C:\Sistemas\Aprende\silabilandia-v0.2.apk` y comprobar el tamaño.
- [ ] **Step 4:** commit `test: jugador automático en v y m` (el APK no se agrega).
