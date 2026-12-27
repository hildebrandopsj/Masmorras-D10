import 'dart:math';

class HpDiceParser {
  static final _random = Random();

  static int? parseAndRoll(String input) {
    final clean = input.replaceAll(' ', '').toLowerCase();
    if (clean.isEmpty) return null;

    final directValue = int.tryParse(clean);
    if (directValue != null) return directValue;

    final regExp = RegExp(r'^(\d+)d(\d+)([\+\-]\d+)?$');
    final match = regExp.firstMatch(clean);

    if (match != null) {
      final count = int.parse(match.group(1)!);
      final faces = int.parse(match.group(2)!);
      final modifierStr = match.group(3);
      final modifier = modifierStr != null ? int.parse(modifierStr) : 0;

      if (count <= 0 || faces <= 0) return null;

      int total = 0;
      for (int i = 0; i < count; i++) {
        total += _random.nextInt(faces) + 1;
      }
      total += modifier;

      return total < 1 ? 1 : total;
    }

    return null;
  }
}
