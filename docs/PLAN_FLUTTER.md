# Plan de migración a Flutter — "Lalo y las sílabas" (Libro Nacho)

Fecha: 2026-11-15 · Estado: **BORRADOR, pendiente de aprobación**

## 1. Diagnóstico del sistema actual

| Elemento | Hallazgo |
|---|---|
| Contenido | 3 mundos, 45 niveles (24 / 9 / 12), 256 palabras (217 con dibujo), 193 frases, 259 entradas en `imagenes.json`. Rutas íntegras (0 rotas, 0 sin mapeo). |
| Assets | 249 JPG + 47 SVG (~1.5 MB) |
| Prototipo | `nacho_prototipo.html` (1.1 MB, imágenes en base64, todo en un archivo) |
| Actividades | Aprende (ver + escuchar), Escucha-sílaba, Imagen→palabra, Armar palabra (arrastrar sílabas), Ordenar frase, Trazar frase (canvas) |
| Puntaje | 1–3 estrellas por nivel según fallos (≤1 → 3, ≤4 → 2, resto → 1); álbum de stickers; progreso en `localStorage` |
| Voz | `speechSynthesis` es-ES, rate 0.75 |
| Silabeo | algoritmo propio en JS (`silabas()`) con grupos consonánticos |
| Mapa | camino en zigzag por mundo, nodo "siguiente" |

### Problemas detectados
1. **Inconsistencia de nombre**: carpeta "Nacho", prototipo "Lalo". Definir un solo nombre/mascota.
2. **Licencia (riesgo alto)**: el contenido proviene del "Libro Nacho" (Susaeta). Publicar en tiendas requiere autorización o reescribir contenido y dibujos propios. Resolverlo ANTES de publicar.
3. **Imágenes mezcladas**: JPG de Canva + SVG propios + emojis de respaldo. Unificar estilo.
4. **Datos duplicados**: el prototipo tiene el contenido embebido; la fuente de verdad debe ser `niveles.json`.
5. **Sin registro de jugador**: solo un progreso anónimo local.
6. **Sin tutorial**: el niño no sabe cómo jugar cada actividad.

## 2. Requisitos

- Perfiles de jugador (varios niños por dispositivo), con avatar, sin datos personales sensibles.
- Puntaje: estrellas por nivel, puntos totales, racha, stickers; historial por actividad.
- Animaciones: mascota, confeti, transiciones, feedback correcto/incorrecto.
- Introducción y **tutorial interactivo** con ejercicio de ejemplo guiado por actividad.
- **Multi-libro**: agregar libros nuevos solo con datos/paquetes, sin tocar código.
- Voz en español, offline.
- Usado por niños: privacidad, accesibilidad, sin anuncios ni enlaces externos.

## 3. Stack tecnológico recomendado

| Capa | Tecnología | Por qué |
|---|---|---|
| Framework | Flutter 3.x estable + Dart 3 (null safety, sealed classes) | Multiplataforma Android/iOS/web/desktop |
| Estado | **Riverpod 2** (`riverpod_generator`) | Testeable, sin context, escalable |
| Navegación | `go_router` | Rutas declarativas, deep links |
| Modelos | `freezed` + `json_serializable` | Inmutables, parseo de JSON seguro |
| Persistencia local | **Drift** (SQLite) | Perfiles, intentos, estrellas, historial consultable; migraciones |
| Preferencias | `shared_preferences` | Solo ajustes simples (volumen, perfil activo) |
| Voz | `flutter_tts` (es-ES/es-419) + audios pregrabados opcionales por libro | TTS offline; audios grabados dan mejor calidad pedagógica |
| Animaciones | `flutter_animate` + **Rive** (mascota con estados: feliz, triste, pensando) + `confetti` | Mascota expresiva y ligera |
| SVG | `flutter_svg` | Dibujos propios vectoriales |
| Trazado | `CustomPainter` + `GestureDetector` | Reemplaza el canvas |
| Arrastrar | `Draggable`/`DragTarget` | Armar palabras/frases |
| Sonido | `just_audio` o `audioplayers` | Efectos |
| i18n | `flutter_localizations` + ARB | Interfaz en es, ampliable |
| Calidad | `very_good_analysis`, `mocktail`, goldens, `integration_test` | Pruebas |
| CI/CD | GitHub Actions + Fastlane/Codemagic | Build y tiendas |
| Nube (fase opcional) | Supabase (auth de padre/tutor, sincronización) | Solo si se requiere sync |

Nota: **Go (`/go-test`) no aplica** a este proyecto; su equivalente es `flutter test` (ver sección 9).

## 4. Arquitectura

Clean Architecture por *features*, con el contenido de los libros desacoplado del motor.

```
lib/
  core/            # tema, tokens de diseño, router, errores, utilidades, tts, audio
  data/
    content/       # BookRepository: lee paquetes de libro (JSON + assets)
    db/            # Drift: tablas y DAOs
  domain/          # entidades (Book, World, Level, Word, Activity, Player, Attempt) y casos de uso
  features/
    onboarding/    # bienvenida + tutorial
    players/       # crear/elegir perfil
    library/       # selector de libros
    map/           # mapa de mundos y niveles
    lesson/        # motor de actividades (una clase por tipo)
    rewards/       # estrellas, stickers, álbum
    settings/      # volumen, voz, controles de padres
assets/books/<book_id>/  # manifest.json, niveles.json, imagenes.json, imagenes/, audio/
```

### Motor de actividades (clave para escalar)
`ActivityGenerator` genera la secuencia de un nivel a partir de datos (igual que `acts()` del prototipo) y cada tipo es un widget que implementa una interfaz común:

```dart
sealed class Activity { ... }   // Learn, SyllableListen, ImageToWord, BuildWord, OrderSentence, TraceSentence
```
Agregar un tipo nuevo = una clase + registro, sin tocar el resto.

### Multi-libro
Cada libro es un **paquete de contenido**:
```
assets/books/nacho/manifest.json   # id, título, versión, mascota, paleta, idioma, orden de mundos, licencia
```
- `BookRepository` carga el manifest; la pantalla "Biblioteca" lista libros.
- El progreso se guarda por `(playerId, bookId, levelId)`.
- Fase posterior: libros descargables (zip firmado) desde Supabase Storage/CDN, con verificación de hash y versionado de esquema (`schemaVersion`).

## 5. Modelo de datos (Drift)

| Tabla | Campos clave |
|---|---|
| `players` | id, nombre (alias), avatar, fechaCreación, edadRango (opcional) |
| `level_progress` | playerId, bookId, levelId, estrellas(0–3), mejorPuntaje, intentos, completadoEn |
| `attempts` | id, playerId, bookId, levelId, activityType, itemId, correcto, ms, fecha |
| `stickers` | playerId, bookId, levelId, ganadoEn |
| `settings` | playerId, volumen, ttsRate, vozPreferida |

Puntaje propuesto (calibrable): base por actividad correcta (+10), bonus sin error (+5), multiplicador de racha; las estrellas conservan la regla actual (fallos ≤1 → 3★, ≤4 → 2★, resto → 1★). `attempts` permite luego un **panel para padres** (palabras que más cuestan).

## 6. Diseño visual y de UX (design-system)

Basado en el prototipo (cielo celeste / pasto verde, botones redondos con borde blanco y sombra "física").

- **Tokens** (`design-tokens.json` → `ThemeExtension`): paleta (colores por nivel ya definidos en `niveles.json`), escala de espaciado 4/8/16/24, radios, sombras, duración de animaciones.
- **Tipografía**: fuente legible para lectoescritura inicial (p. ej. *Andika*, letras de forma infantil: a, g, q de un piso). Reemplazar Trebuchet.
- **Accesibilidad**: objetivos táctiles ≥ 64 dp, contraste AA, `Semantics` en todo, modo de movimiento reducido, no depender solo del color (correcto/incorrecto con icono + sonido).
- **Auditoría en 10 dimensiones** sobre la app Flutter terminada (con goldens): color, tipografía, espaciado, componentes, responsive (teléfono/tableta), modo oscuro opcional, animación con propósito, accesibilidad, densidad, pulido (estados vacíos/carga).
- **Anti-"AI slop"**: mascota propia, sin degradados morado-azul genéricos, animaciones solo con función pedagógica.

## 7. Introducción y tutorial

1. **Bienvenida**: la mascota saluda (Rive) y pide crear jugador (alias + avatar).
2. **Tutorial por actividad** (se muestra la primera vez que aparece ese tipo; repetible desde "?"):
   - La mascota demuestra con un ejemplo animado (mano-guía que toca/arrastra).
   - **Ejercicio de práctica sin puntaje**: p. ej. "Toca la sílaba **ma**" → feedback → "¡Ahora tú!".
   - Pistas progresivas: 1.er error: sacudida; 2.º error: se resalta la respuesta (ya existe como `hint`).
3. Botón de altavoz siempre visible para repetir la instrucción en voz.
4. Estado `tutorialVisto[tipoActividad]` guardado por jugador.

## 8. Seguridad y privacidad (security-scan)

El escáner AgentShield revisa configuración de agentes `.claude/`, **no** código Flutter; no aplica a este proyecto. Se sustituye por este checklist:

- **Niños**: cumplir COPPA / GDPR-K / ley local de datos personales (p. ej. Ley 1581 en Colombia). Datos mínimos: alias, sin correo ni foto del niño; consentimiento de padre/tutor si hay nube.
- Sin anuncios, sin analítica de terceros que identifique al menor, sin enlaces externos; "puerta para padres" (operación aritmética) para ajustes.
- Datos locales; si se sincroniza: Supabase con **RLS** por tutor, solo claves `anon`/publishable en el cliente, nunca `service_role`.
- Descarga de libros: HTTPS + verificación de hash/firma.
- CI: `flutter pub outdated`, `osv-scanner`, `gitleaks`, `flutter analyze` estricto.
- Permisos mínimos (sin cámara/micrófono/ubicación).
- Políticas de tienda: Google Play "Familias" y App Store "Kids Category".

## 9. Estrategia de pruebas (equivalente a go-test, en Dart)

TDD sobre la lógica pura primero:
- **Unit**: silabeo (portar `silabas()` con tabla de casos: *paloma, pelota, cebolla, guitarra, triste*…), `ActivityGenerator`, cálculo de estrellas/puntaje, parseo de JSON.
- **Contrato de contenido**: valida cada paquete de libro (esquema, rutas, sin duplicados); protege al agregar libros.
- **Widget**: cada actividad (correcto/incorrecto/pista).
- **Golden**: mapa, tarjeta de nivel, actividades, en 2 tamaños.
- **Integration**: crear jugador → tutorial → completar nivel → estrellas persisten tras reinicio.
- Cobertura ≥ 80 % (100 % en puntaje y silabeo).
- Comandos: `flutter analyze`, `flutter test --coverage`, `flutter test integration_test`.

### Evaluación de agentes (agent-eval)
Opcional: definir 3–5 tareas YAML reproducibles (p. ej. "portar silabeo", "generar `ActivityGenerator`", "pantalla de mapa") con juez determinista (`flutter test`) y 3 corridas por agente. Requiere instalar la herramienta tras revisar su código.

## 10. Fases de implementación

| Fase | Entregable | Complejidad |
|---|---|---|
| 0. Preparación | Instalar Flutter (no detectado en este equipo), repo Git, lints, CI, decisión de nombre/licencia | Baja |
| 1. Fundamentos | Proyecto, tema/tokens, router, carga de paquete de libro, tests de contrato de contenido | Media |
| 2. Dominio | Entidades, silabeo portado con TDD, `ActivityGenerator`, puntaje | Media |
| 3. Persistencia y jugadores | Drift, perfiles, progreso por jugador/libro | Media |
| 4. Mapa y navegación | Mapa en zigzag por mundo, nodos, desbloqueo secuencial | Media |
| 5. Actividades | Las 6 actividades con TTS, arrastrar, trazado, feedback | Alta |
| 6. Animación y recompensas | Mascota Rive, confeti, estrellas, álbum de stickers | Media |
| 7. Onboarding y tutorial | Bienvenida + práctica guiada por actividad | Media |
| 8. Multi-libro | Biblioteca, manifest, segundo libro de prueba para validar el diseño | Media |
| 9. Calidad y seguridad | Auditoría de diseño, accesibilidad, seguridad, rendimiento (60 fps en gama baja) | Media |
| 10. Publicación | Íconos, capturas, políticas de privacidad, tiendas Kids | Media |
| 11. (Opcional) Nube | Supabase: cuentas de tutor, sync, descarga de libros | Alta |

Estimación orientativa: MVP jugable (fases 0–7) ≈ 6–8 semanas con una persona; multi-libro y publicación ≈ 3–4 semanas más.

## 11. Riesgos

| Riesgo | Prob. | Impacto | Mitigación |
|---|---|---|---|
| Derechos del libro Susaeta | Alta | Alto | Autorización escrita o contenido/ilustraciones propias antes de publicar |
| Calidad del TTS en español según dispositivo | Media | Medio | Audios pregrabados como prioridad, TTS de respaldo |
| Silabeo incorrecto en casos raros | Media | Medio | Sílabas precalculadas en JSON por libro + algoritmo de respaldo |
| Trazado impreciso en pantallas pequeñas | Media | Bajo | Trazado tolerante, sin evaluar forma exacta en v1 |
| Cumplimiento normativo infantil | Media | Alto | Revisión legal, datos mínimos, puerta de padres |
| Palabras sin dibujo (39 de 256) | Alta | Bajo | Ya se usan solo las que tienen imagen; completar con el tiempo |

## 12. Decisiones pendientes

1. Nombre final: ¿**Nacho** o **Lalo**?
2. ¿Hay permiso/licencia de Susaeta, o se rehará el contenido?
3. Plataformas objetivo: ¿solo Android, o también iOS/tableta/web?
4. ¿Nube y cuenta de padres desde el inicio, o 100 % offline en v1?
5. Rango de edad objetivo (define tamaños, vocabulario y dificultad).
6. ¿Voz TTS o audios grabados con voz humana?
