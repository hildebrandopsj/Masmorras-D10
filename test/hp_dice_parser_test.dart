import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_d10/utils/hp_dice_parser.dart';

void main() {
  group('HpDiceParser Tests', () {
    test('Deve converter valor fixo numérico', () {
      final hp = HpDiceParser.parseAndRoll('15');
      expect(hp, equals(15));
    });

    test('Deve rolar expressão válida dentro dos limites esperados', () {
      // 2d6 varia de 2 a 12, com +3 varia de 5 a 15
      final hp = HpDiceParser.parseAndRoll('2d6+3');
      expect(hp, greaterThanOrEqualTo(5));
      expect(hp, lessThanOrEqualTo(15));
    });

    test('Deve retornar valor seguro ou nulo para entradas inválidas', () {
      final hp = HpDiceParser.parseAndRoll('invalid_text');
      expect(hp, isNull);
    });
  });
}