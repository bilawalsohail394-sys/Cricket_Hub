String formatOvers(int legalBalls) {
  if (legalBalls < 0) {
    throw ArgumentError.value(legalBalls, 'legalBalls', 'Must not be negative');
  }
  return '${legalBalls ~/ 6}.${legalBalls % 6}';
}
