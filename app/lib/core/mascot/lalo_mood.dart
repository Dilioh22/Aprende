/// Estados de ánimo de Lalo. El índice es el valor de la entrada numérica
/// `mood` de la máquina de estados Rive (`assets/rive/lalo.riv`).
enum LaloMood {
  idle(0),
  happy(1),
  sad(2),
  thinking(3);

  const LaloMood(this.riveValue);

  final int riveValue;
}
