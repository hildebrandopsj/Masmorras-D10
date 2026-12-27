enum DiceType {
  d4,
  d6,
  d8,
  d10,
  d12,
  d20,
  d100,
}

extension DiceTypeExtension on DiceType {
  int get sides {
    switch (this) {
      case DiceType.d4: return 4;
      case DiceType.d6: return 6;
      case DiceType.d8: return 8;
      case DiceType.d10: return 10;
      case DiceType.d12: return 12;
      case DiceType.d20: return 20;
      case DiceType.d100: return 100;
    }
  }

  String get displayName => name.toUpperCase();
}