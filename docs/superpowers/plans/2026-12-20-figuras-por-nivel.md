# Figuras animadas por nivel (piloto) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que los niveles `v`, `m` y `p` muestren una figura animada (Oso, Mono, Pato) con 5 estados, y que cualquier otro nivel siga igual que hoy.

**Architecture:** Un campo opcional `figura` en `niveles.json` alimenta `Level.figura`. Un widget `LevelFigure` apila 5 SVG de capa (`cuerpo`, `cabeza`, `ojos`, `brazo_izq`, `brazo_der`) y anima cada capa con `flutter_animate` según un `FiguraEstado`. La pantalla de lección deriva el estado del `LaloMood` que ya existe.

**Tech Stack:** Flutter, `flutter_svg`, `flutter_animate`, `flutter_riverpod`; pruebas con `flutter_test`; voz con `tools/gen_voz` (Node).

**Spec:** `docs/superpowers/specs/2026-12-20-figuras-por-nivel-design.md`

Todos los comandos se corren desde `C:\Sistemas\aprende\app`.

## Global Constraints

- Idioma de todo texto visible y de commits: español.
- Con `MediaQuery.disableAnimationsOf(context)` activo la figura no se anima.
- Animación de acierto o error: menos de 1500 ms. Nada parpadea más de 3 veces por segundo.
- El error no se castiga: sin llanto, enojo ni sonido nuevo.
- SVG de capa: menos de 30 KB entre las 5 capas de una figura; mismo `viewBox="0 0 100 100"` en las 5.
- Nada de paquetes nuevos. Los colores de la figura salen de `Level.color`; el resto de colores, de los de `assets/brand/lalo.svg` (trazo `#4a3426`, ancho 3.5, `stroke-linejoin="round"`).
- Un nivel sin `figura` no cambia ni un píxel de la pantalla actual.
- Figuras propias: sin marcas ni personajes de otros libros (`CONTEXTO.md`).

## Review Focus

- Nivel sin campo `figura` (los otros 42): la lección y el resultado se ven exactamente como hoy.
- `figura` declarada pero su SVG falta: no se rompe la pantalla, no se dibuja nada y no hay excepción.
- "Reducir movimiento" activo: la figura queda quieta en todos los estados.
- Varios fallos o aciertos seguidos y rápidos: el estado vuelve a `reposo` y no quedan temporizadores vivos al salir de la pantalla.
- Saludo con el audio no generado: la frase se muestra y se dice con la voz del dispositivo, sin error.

---

### Task 1: Modelo y datos de la figura

**Files:**
- Modify: `lib/domain/book.dart` (clase `Level`, líneas 43-80)
- Modify: `assets/books/silabilandia/niveles.json` (niveles `v`, `m`, `p`)
- Test: `test/figura_model_test.dart`, `test/content_contract_test.dart`

**Interfaces:**
- Produces: `class Figura { const Figura({required String nombre, required String saludo}); final String nombre; final String saludo; factory Figura.fromJson(Map<String, dynamic> j); }` y `Level.figura` de tipo `Figura?`, ambos en `lib/domain/book.dart`.

- [ ] **Step 1: Escribir la prueba que falla** en `test/figura_model_test.dart`: `Level.fromJson` de un mapa con `"figura": {"nombre": "Mono", "saludo": "Soy el Mono. Ma, me, mi, mo, mu"}` da `level.figura!.nombre == 'Mono'`; el mismo mapa sin la clave da `level.figura == null`. Usar los demás campos obligatorios con valores mínimos (`orden: 2`, `id: 'm'`, `mundo: 1`, `etiqueta: 'M'`, listas vacías, `color: '#e8505b'`).
- [ ] **Step 2: Correr** `flutter test test/figura_model_test.dart`. Esperado: FALLA (`figura` no existe).
- [ ] **Step 3: Implementar** `Figura` y el campo opcional `Level.figura` en `lib/domain/book.dart`; `Level.fromJson` lo lee solo si la clave existe y no es nula. El constructor de `Level` recibe `this.figura` como parámetro nombrado opcional.
- [ ] **Step 4: Agregar a `niveles.json`** el campo `figura` en tres niveles, con estos textos exactos: `v` → `{"nombre": "Oso", "saludo": "Soy el Oso. A, e, i, o, u"}`; `m` → `{"nombre": "Mono", "saludo": "Soy el Mono. Ma, me, mi, mo, mu"}`; `p` → `{"nombre": "Pato", "saludo": "Soy el Pato. Pa, pe, pi, po, pu"}`.
- [ ] **Step 5: Agregar a `test/content_contract_test.dart`** una prueba "cada figura declarada tiene nombre, saludo de 10 palabras o menos y SVG de sus 5 capas": para cada nivel con `figura`, el saludo tiene `split(RegExp(r'\s+')).length <= 10` y existen los archivos `assets/figuras/<id>/{cuerpo,cabeza,ojos,brazo_izq,brazo_der}.svg`, cada uno con más de 0 bytes y la suma menor a 30720 bytes. (Esta prueba falla hasta la Task 2.)
- [ ] **Step 6: Correr** `flutter test test/figura_model_test.dart`. Esperado: PASA.
- [ ] **Step 7: Commit** `git add lib/domain/book.dart assets/books/silabilandia/niveles.json test/figura_model_test.dart test/content_contract_test.dart && git commit -m "feat: campo opcional figura en los niveles"`

### Task 2: Widget de la figura y los 3 dibujos

**Files:**
- Create: `lib/core/figura/figura_estado.dart`
- Create: `lib/core/figura/level_figure.dart`
- Create: `assets/figuras/{v,m,p}/{cuerpo,cabeza,ojos,brazo_izq,brazo_der}.svg` (15 archivos)
- Modify: `pubspec.yaml` (sección `assets`: agregar `assets/figuras/v/`, `assets/figuras/m/`, `assets/figuras/p/`; Flutter no incluye subcarpetas)
- Test: `test/level_figure_test.dart`

**Interfaces:**
- Consumes: `LaloMood` de `lib/core/mascot/lalo_mood.dart`.
- Produces en `figura_estado.dart`: `enum FiguraEstado { saludo, reposo, acierto, animo, fiesta }` y `FiguraEstado figuraEstadoDeMood(LaloMood mood, {bool terminado = false})` (terminado → `fiesta`; `happy` → `acierto`; `sad` → `animo`; el resto → `reposo`).
- Produces en `level_figure.dart`: `class LevelFigure extends StatelessWidget { const LevelFigure({super.key, required String levelId, required FiguraEstado estado, double size = 72}); }`.

- [ ] **Step 1: Escribir las pruebas que fallan** en `test/level_figure_test.dart`: (a) `figuraEstadoDeMood` para `idle`, `happy`, `sad`, `thinking` y `terminado: true`; (b) `LevelFigure(levelId: 'm', estado: reposo)` dentro de un `MaterialApp` pinta 5 `SvgPicture`; (c) con `levelId: 'no-existe'` no lanza excepción y no pinta ningún `SvgPicture` (`tester.takeException()` es `null`); (d) con `MediaQuery(data: MediaQueryData(disableAnimations: true))`, tras `pump` de 3 s no queda ninguna animación en marcha (`tester.hasRunningAnimations` es falso); (e) tiene `Semantics(label: 'Figura del nivel')`.
- [ ] **Step 2: Correr** `flutter test test/level_figure_test.dart`. Esperado: FALLA.
- [ ] **Step 3: Dibujar los 15 SVG** (5 capas × Oso, Mono, Pato), `viewBox="0 0 100 100"`, trazo `#4a3426` de 3.5, relleno de `cuerpo` y `cabeza` con colores que combinen con `Level.color` del nivel (v `#8e6bd8`, m `#e8505b`, p `#f08a24`) más un tono natural del animal; en cada capa solo su parte. Pivotes de rotación: `brazo_izq` en (30,60) y `brazo_der` en (70,60). Cada figura debe leerse sin el texto: Oso (orejas redondas, hocico), Mono (cara clara, orejas grandes, cola), Pato (pico plano naranja, ala).
- [ ] **Step 4: Implementar `LevelFigure`**: un `Stack` de 5 `SvgPicture.asset('assets/figuras/$levelId/<capa>.svg')` de `size × size`. Para evitar excepción por asset faltante, comprobar existencia con `rootBundle.load` cacheado en un `FutureBuilder` (si falla, devolver `SizedBox.shrink()`). Animaciones por estado, todas con `flutter_animate` y sin bucle salvo `reposo`: `saludo` (brazo_der gira ±0.35 rad, 3 veces, 1200 ms), `reposo` (cuerpo y cabeza suben 3% y bajan, 2400 ms en bucle; ojos se cierran un instante cada 4 s), `acierto` (todo salta 12% hacia arriba y cae, 900 ms; ambos brazos suben), `animo` (cabeza se inclina 0.1 rad y regresa, brazo_der sube; 1200 ms), `fiesta` (salto repetido 3 veces, 2400 ms, brazos arriba). Con `disableAnimations` solo se muestran las capas sin ningún efecto.
- [ ] **Step 5: Registrar los assets** en `pubspec.yaml` y correr `flutter pub get`.
- [ ] **Step 6: Correr** `flutter test test/level_figure_test.dart test/content_contract_test.dart`. Esperado: PASAN.
- [ ] **Step 7: Commit** `git add lib/core/figura assets/figuras pubspec.yaml test/level_figure_test.dart && git commit -m "feat: LevelFigure con 5 estados y figuras Oso, Mono y Pato"`

### Task 3: Figura en la lección

**Files:**
- Modify: `lib/features/lesson/lesson_screen.dart` (estado `_mood`, `_Stage` en las líneas 363-420, `_finish`)
- Test: `test/lesson_figura_test.dart` (usar el montaje de `test/lesson_screen_test.dart` como base)

**Interfaces:**
- Consumes: `LevelFigure`, `FiguraEstado`, `figuraEstadoDeMood` (Task 2); `Level.figura` (Task 1).
- Produces: `_Stage` recibe `Figura? figura`, `String levelId` y `FiguraEstado figuraEstado`.

- [ ] **Step 1: Escribir las pruebas que fallan** en `test/lesson_figura_test.dart`: (a) en el nivel `m` aparece un `LevelFigure` (por `Key('lesson-figura')`) en el escenario, y en un nivel sin `figura` (por ejemplo `s`) no aparece; (b) al abrir el nivel `m` la figura está en `saludo` y, pasados 2600 ms, en `reposo`; (c) tras una respuesta equivocada el estado es `animo` y vuelve a `reposo` a los 700 ms; (d) al salir de la pantalla con un temporizador pendiente no queda ningún `Timer` activo (`pumpWidget(SizedBox())` y `pump` no lanzan).
- [ ] **Step 2: Correr** `flutter test test/lesson_figura_test.dart`. Esperado: FALLA.
- [ ] **Step 3: Implementar**: `_LessonScreenState` guarda un booleano `_saludando` (true al entrar si el nivel tiene `figura`; un `Timer` de 2600 ms lo apaga y se cancela en `dispose`); el estado que recibe `_Stage` es `saludo` mientras `_saludando`, si no `figuraEstadoDeMood(_mood, terminado: s.isFinished)`. Al entrar al nivel, una sola vez, `speech.speak(figura.saludo)`. En `_Stage`, la figura va como último hijo de la `Row`, a la derecha del globo, `Key('lesson-figura')`, tamaño 72 y solo si `figura != null`.
- [ ] **Step 4: Correr** `flutter test test/lesson_figura_test.dart test/lesson_screen_test.dart test/lesson_flow_test.dart`. Esperado: PASAN (las pruebas viejas no cambian).
- [ ] **Step 5: Commit** `git add lib/features/lesson/lesson_screen.dart test/lesson_figura_test.dart && git commit -m "feat: la figura del nivel acompaña la lección y saluda al entrar"`

### Task 4: Fiesta en el resultado

**Files:**
- Modify: `lib/features/lesson/result_view.dart` (arriba de las estrellas, junto al sticker)
- Test: `test/result_view_figura_test.dart` (base: la prueba existente de `ResultView`)

**Interfaces:**
- Consumes: `LevelFigure`, `FiguraEstado.fiesta`; `widget.level.figura`.

- [ ] **Step 1: Escribir las pruebas que fallan**: con el nivel `m` el resultado contiene un `LevelFigure` con `Key('result-figura')` y `estado == FiguraEstado.fiesta`; con un nivel sin figura no hay ninguno; el resto de widgets de la pantalla (estrellas, puntos, botones) siguen presentes.
- [ ] **Step 2: Correr** `flutter test test/result_view_figura_test.dart`. Esperado: FALLA.
- [ ] **Step 3: Implementar** la figura (tamaño 96) en `ResultView` solo si `widget.level.figura != null`, con la `Key` indicada.
- [ ] **Step 4: Correr** `flutter test test/result_view_figura_test.dart`, luego `flutter test` completo. Esperado: PASAN.
- [ ] **Step 5: Commit** `git add lib/features/lesson/result_view.dart test/result_view_figura_test.dart && git commit -m "feat: la figura celebra al terminar el nivel"`

### Task 5: Voz, golden y APK

**Files:**
- Modify: `../tools/gen_voz/textos_fijos.json` (agregar los 3 saludos)
- Modify: `assets/audio/index.json` y `assets/audio/v_*.mp3` (los genera el script)
- Test: `test/figura_golden_test.dart`, `test/goldens/figura_mono.png`

**Interfaces:**
- Consumes: todo lo anterior.

- [ ] **Step 1: Agregar** a `textos_fijos.json` los tres saludos exactos de la Task 1.
- [ ] **Step 2: Correr** `flutter test test/audio_coverage_test.dart`. Esperado: FALLA con los 3 saludos "sin audio".
- [ ] **Step 3: Generar el audio** con `cd ../tools/gen_voz && node generar.mjs` (idempotente, solo crea lo que falta; necesita internet en este PC). Volver a `app` y correr la prueba. Esperado: PASA. Si el host de voz no responde, anotarlo y seguir: el saludo usa la voz del dispositivo.
- [ ] **Step 4: Golden**: `test/figura_golden_test.dart` pinta `LevelFigure(levelId: 'm', estado: FiguraEstado.reposo, size: 160)` sobre fondo `Tokens.sky` y compara con `goldens/figura_mono.png`; generar con `flutter test --update-goldens test/figura_golden_test.dart` y revisar la imagen a ojo (que se lea Mono y no esté cortado).
- [ ] **Step 5: Verificación final**: `flutter analyze` (esperado: sin problemas) y `flutter test` (esperado: todo pasa).
- [ ] **Step 6: APK**: `flutter build apk --release` y copiar a `C:\Sistemas\aprende\silabilandia-v2.2.apk`. Probar a mano en el teléfono: niveles `v`, `m` y `p` con figura; cualquier otro nivel sin cambios; con "reducir movimiento" la figura queda quieta.
- [ ] **Step 7: Commit** `git add ../tools/gen_voz/textos_fijos.json assets/audio test/figura_golden_test.dart test/goldens/figura_mono.png && git commit -m "feat: voz de los saludos, golden de la figura"` (el APK no se sube al repo).
