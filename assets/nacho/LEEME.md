# Juego NACHOS — contenido para la app Flutter

Origen: "Libro Nacho" (Susaeta). Contenido separado del código.

- `niveles.json` — 3 mundos y 45 niveles. Por nivel: orden, id, mundo, etiqueta, silabas, palabras, palabrasConImagen, frases, color.
- `imagenes.json` — palabra -> ruta de su dibujo (`assets/nacho/imagenes/<palabra>.jpg|svg`).
- `imagenes/` — dibujos de Canva (JPG, uno por palabra) y algunos SVG propios.
- `prototipo_html/nacho_prototipo.html` — prototipo web de referencia (sílabas, "Aprende", "Ordena la frase", voz).

En `pubspec.yaml`:
```
flutter:
  assets:
    - assets/nacho/niveles.json
    - assets/nacho/imagenes.json
    - assets/nacho/imagenes/
```
Estado: no todas las palabras tienen dibujo; las lecciones usan solo palabras con imagen.
