# Animaciones Rive

Coloca aquí `lalo.riv`, diseñado en el editor de Rive (https://rive.app).

Contrato que debe cumplir el archivo:

| Elemento | Valor |
|---|---|
| Artboard | por defecto |
| Data Binding | view model por defecto con propiedad numérica `mood` |
| Valores de `mood` | 0 = reposo, 1 = feliz, 2 = triste, 3 = pensando |

Se usa Data Binding (recomendado por Rive) en lugar de las entradas de la
máquina de estados, que están marcadas como obsoletas.

Mientras el archivo no exista, la app muestra un respaldo animado
(`LaloMascot` en `lib/core/mascot/lalo_mascot.dart`).

Otras animaciones (estrellas, confeti, sticker ganado) pueden agregarse como
archivos `.riv` adicionales siguiendo el mismo patrón.
