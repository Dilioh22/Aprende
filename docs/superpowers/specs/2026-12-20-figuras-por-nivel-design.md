# Figuras animadas por nivel (piloto de 3 niveles)

Fecha: 2026-12-20. Origen: plan "Figuras animadas por nivel en Silabilandia" (claude.ai/artifact/MMasHzBbyQcPiPxuhuruig).

## Intención y por qué
Cada nivel tendrá una figura propia cuyo nombre empieza con la sílaba del nivel (Mono en M, Pato en P). Saluda, acompaña, reacciona a aciertos y errores y celebra al final. Sirve para que el niño oiga y vea la sílaba del nivel sin distraerse de la actividad. Se suma a Lalo y al avatar del jugador; no los reemplaza.

## Metas
- Infraestructura completa y reutilizable para los 45 niveles.
- Piloto con 3 figuras: Oso (nivel `v`, vocales), Mono (`m`) y Pato (`p`).
- Los niveles sin figura siguen funcionando igual que hoy.

## No metas
- No dibujar las otras 42 figuras en esta tanda.
- No usar Rive ni Lottie; no agregar paquetes.
- No fondos animados por mundo.

## Anti-metas (fracaso aunque "funcione")
- Que la figura tape opciones o palabra.
- Que una animación de acierto o error frene el ritmo (más de 1,5 s).
- Castigo visual o sonoro por el error.
- Parpadeos de más de 3 por segundo.

## Restricciones
- Respetar `MediaQuery.disableAnimationsOf`: con "reducir movimiento" la figura queda quieta.
- Figuras propias, sin marcas ni personajes de otros libros (CONTEXTO.md).
- SVG de menos de 30 KB, con grupos `cuerpo`, `cabeza`, `ojos`, `brazo_izq`, `brazo_der`.
- Colores salen del `color` del nivel en `niveles.json`.
- Estilo: el actual de la app (el de `assets/brand/lalo.svg` y los tokens de diseño).
- Voz: la misma de siempre (voz neuronal es-MX de `tools/gen_voz`).

## Enfoques considerados
1. **Piloto de 3 niveles + infraestructura completa (elegido por Dilio).** Poco riesgo: si el estilo no convence, solo se rehacen 3 dibujos.
2. Los 45 de una vez. Más rápido de terminar, pero rehacer 45 SVG si algo falla.
3. Emoji como los avatares. Inmediato, pero sin capas que animar; no cumple el plan.

## Diseño
- `lib/core/figura/figura_estado.dart`: enum `saludo`, `reposo`, `acierto`, `animo`, `fiesta`.
- `lib/core/figura/level_figure.dart`: widget `LevelFigure(levelId, estado, color)`. Carga `assets/figuras/<id>.svg` (flutter_svg), anima cada capa con flutter_animate. Si el SVG no existe no dibuja nada; con `disableAnimations` activo queda quieta.
- `niveles.json`: campo opcional `figura: { nombre, saludo }`. `Level` lo lee como opcional.
- `lesson_screen.dart`: `_Stage` suma la figura a la derecha del globo; `onMistake` -> `animo`, `onDone` -> `acierto`, `_finish` -> `fiesta`, resto del tiempo `reposo`.
- `tutorial_card.dart`: al entrar al nivel, `saludo` y suena la frase.
- `result_view.dart`: `fiesta` junto al sticker.
- Audio: frase de saludo por nivel con `tools/gen_voz`. Si no se puede generar el audio, el saludo se muestra sin voz.
- Pruebas: widget por estado, "todo nivel con campo `figura` tiene su SVG", golden de una figura (Windows), y que un nivel sin figura no cambia la pantalla.

## Elenco del piloto
| Nivel | Figura | Sílaba |
|-------|--------|--------|
| v (a e i o u) | Oso | o |
| m | Mono | mo |
| p | Pato | pa |

El elenco de los otros 42 queda como en el plan (sin cambios pedidos).

## Decisiones mías (a revisar)
- La figura mide unos 72 px en el escenario de la lección (el plan decía 120–160, pero el escenario es una fila con la mascota y el globo); puede crecer en el saludo y la fiesta.
- Los agentes `.claude/agents/educacion.md` y `animacion.md` se dejan para la tanda de los 42 niveles; el piloto se hace directamente.
- Los saludos del piloto se redactan en la ficha de cada nivel, de 10 palabras o menos.

## Queda para quien construya
Trazo exacto de los 3 SVG, tiempos finos de cada animación (siempre menos de 1,5 s en acierto y error) y textos finales de saludo.
