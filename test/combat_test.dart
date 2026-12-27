import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:masmorra_d10/models/combatant.dart';
import 'package:masmorra_d10/models/condition.dart';
import 'package:masmorra_d10/models/dice_type.dart';
import 'package:masmorra_d10/models/faction.dart';
import 'package:masmorra_d10/models/sort_order.dart';
import 'package:masmorra_d10/providers/combat_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Mecânica de Iniciativa d10 + Velocidade da Arma', () {
    test('Cálculo da iniciativa total d10 + velocidade', () {
      const c = Combatant(
        id: '1',
        name: 'Thorin',
        faction: Faction.pj,
        weaponSpeed: 4,
        d10Roll: 5,
        hasRolled: true,
      );

      expect(c.totalInitiative, equals(9)); // 5 (d10) + 4 (velocidade) = 9
    });

    test('Facções são restritas a PJ, PdM e Monstro', () {
      expect(Faction.values.length, equals(3));
      expect(Faction.pj.name, equals('pj'));
      expect(Faction.pdm.name, equals('pdm'));
      expect(Faction.monstro.name, equals('monstro'));
    });

    test('Ordenação com Menor Valor Primeiro (Old-School AD&D)', () {
      final provider = CombatProvider();

      const pj = Combatant(
        id: 'pj1',
        name: 'Aragorn',
        faction: Faction.pj,
        weaponSpeed: 3,
        d10Roll: 2, // Total = 5
        hasRolled: true,
      );

      const monstro = Combatant(
        id: 'm1',
        name: 'Orc',
        faction: Faction.monstro,
        weaponSpeed: 6,
        d10Roll: 4, // Total = 10
        hasRolled: true,
      );

      provider.addCombatant(pj, autoRollD10: false);
      provider.addCombatant(monstro, autoRollD10: false);
      provider.setSortOrder(SortOrder.ascending);

      // Com menor valor primeiro, 5 (Aragorn) vem antes de 10 (Orc)
      expect(provider.combatants.first.name, equals('Aragorn'));
      expect(provider.combatants.last.name, equals('Orc'));
    });

    test('Desempate por Ordem Alfabética quando a iniciativa empata', () {
      final provider = CombatProvider();

      const c1 = Combatant(
        id: '1',
        name: 'Ladino Rápido',
        faction: Faction.pj,
        weaponSpeed: 2,
        d10Roll: 4, // Total = 6
        hasRolled: true,
      );

      const c2 = Combatant(
        id: '2',
        name: 'Guerreiro Lento',
        faction: Faction.pdm,
        weaponSpeed: 3,
        d10Roll: 3, // Total = 6
        hasRolled: true,
      );

      provider.addCombatant(c1, autoRollD10: false);
      provider.addCombatant(c2, autoRollD10: false);

      provider.setSortOrder(SortOrder.ascending);
      provider.sortCombatants();

      // Com empate na iniciativa (6 = 6), "Guerreiro" (G) vem antes de "Ladino" (L)
      expect(provider.combatants.first.name, equals('Guerreiro Lento'));
      expect(provider.combatants.last.name, equals('Ladino Rápido'));
    });

    test('Geração de bando de monstros cria combatentes aguardando rolagem de iniciativa', () {
      final provider = CombatProvider();

      provider.addBatchMonsters(
        baseName: 'Goblin',
        count: 4,
        weaponSpeed: 3,
        faction: Faction.monstro,
        hp: 10,
        ac: 12,
      );

      expect(provider.combatants.length, equals(4));
      expect(provider.combatants.any((c) => c.name == 'Goblin 1'), isTrue);
      expect(provider.combatants.any((c) => c.name == 'Goblin 4'), isTrue);
      expect(provider.combatants.every((c) => !c.hasRolled && c.d10Roll == null), isTrue);
    });

    test('Redução de duração de efeito perRound ao finalizar a passagem de todos na lista', () {
      final provider = CombatProvider();

      const cond = Condition(
        id: 'cond1',
        name: 'Atordoado',
        durationRounds: 1,
        colorValue: 0xFFFF9800,
        decrementType: DecrementType.perRound,
      );

      const hero = Combatant(
        id: 'h1',
        name: 'Hero',
        faction: Faction.pj,
        weaponSpeed: 2,
        d10Roll: 1,
        hasRolled: true,
        conditions: [cond],
      );
      const orc = Combatant(
        id: 'm1',
        name: 'Orc',
        faction: Faction.monstro,
        weaponSpeed: 4,
        d10Roll: 2,
        hasRolled: true,
      );

      provider.addCombatant(hero, autoRollD10: false);
      provider.addCombatant(orc, autoRollD10: false);

      expect(provider.combatants.first.conditions.length, equals(1));

      // Passa a vez do primeiro participante (Hero -> Orc): rodada ainda NÃO terminou
      provider.nextTurn();
      expect(provider.currentRound, equals(1));
      expect(provider.combatants.first.conditions.length, equals(1));

      // Passa a vez do último participante (Orc -> Hero): fim da lista, rodada 1 completa
      provider.nextTurn();
      expect(provider.currentRound, equals(2));
      expect(provider.combatants.first.conditions.isEmpty, isTrue);
    });

    test('Rodada contabilizada ao final da passagem de todos na lista e 1 turno = 10 rodadas (padrão)', () {
      final provider = CombatProvider();

      // Padrão de Masmorra D10 deve ser 10 rodadas por turno
      expect(provider.roundsPerTurn, equals(10));

      provider.addCombatant(
        const Combatant(id: '1', name: 'G1', faction: Faction.pj, weaponSpeed: 1, d10Roll: 1, hasRolled: true),
        autoRollD10: false,
      );
      provider.addCombatant(
        const Combatant(id: '2', name: 'M1', faction: Faction.monstro, weaponSpeed: 1, d10Roll: 2, hasRolled: true),
        autoRollD10: false,
      );

      expect(provider.currentRound, equals(1));
      expect(provider.currentTurn, equals(1));
      expect(provider.currentRoundIndex, equals(0));

      // Passa G1 -> vai para M1; rodada continua 1
      provider.nextTurn();
      expect(provider.currentRoundIndex, equals(1));
      expect(provider.currentRound, equals(1));
      expect(provider.currentTurn, equals(1));

      // Passa M1 -> volta para G1; final da lista completa Rodada 1 -> vai para Rodada 2
      provider.nextTurn();
      expect(provider.currentRoundIndex, equals(0));
      expect(provider.currentRound, equals(2));
      expect(provider.currentTurn, equals(1));

      // Completa mais 8 rodadas (16 cliques com 2 combatentes) -> chega à Rodada 10
      for (int i = 0; i < 16; i++) {
        provider.nextTurn();
      }
      expect(provider.currentRound, equals(10));
      expect(provider.currentTurn, equals(1)); // Ainda no Turno 1

      // Passa G1 na Rodada 10
      provider.nextTurn();
      expect(provider.currentRound, equals(10));
      expect(provider.currentTurn, equals(1));

      // Passa M1 na Rodada 10 -> completa a 10ª rodada -> avança para Rodada 11, Turno 2!
      provider.nextTurn();
      expect(provider.currentRound, equals(11));
      expect(provider.currentTurn, equals(2));

      // Testa previousTurn desfazendo a virada de rodada e turno
      provider.previousTurn();
      expect(provider.currentRound, equals(10));
      expect(provider.currentTurn, equals(1));
      expect(provider.currentRoundIndex, equals(1));
    });

    test('Condição perTurn decrementa somente após completar 10 rodadas (1 turno)', () {
      final provider = CombatProvider();

      const cond = Condition(
        id: 'spell1',
        name: 'Bênção',
        durationRounds: 1,
        colorValue: 0xFF2196F3,
        decrementType: DecrementType.perTurn,
      );

      provider.addCombatant(
        const Combatant(
          id: '1',
          name: 'Clérigo',
          faction: Faction.pj,
          weaponSpeed: 1,
          d10Roll: 1,
          hasRolled: true,
          conditions: [cond],
        ),
        autoRollD10: false,
      );
      provider.addCombatant(
        const Combatant(
          id: '2',
          name: 'Orc',
          faction: Faction.monstro,
          weaponSpeed: 2,
          d10Roll: 2,
          hasRolled: true,
        ),
        autoRollD10: false,
      );

      // Avança 9 rodadas completas (18 passos com 2 participantes)
      for (int i = 0; i < 18; i++) {
        provider.nextTurn();
        expect(provider.combatants.first.conditions.isNotEmpty, isTrue);
      }
      expect(provider.currentRound, equals(10));
      expect(provider.currentTurn, equals(1));

      // 10ª rodada completa (2 passos) avança o Turno para 2 -> expira condição perTurn
      provider.nextTurn();
      expect(provider.combatants.first.conditions.isNotEmpty, isTrue);
      provider.nextTurn();
      expect(provider.currentRound, equals(11));
      expect(provider.currentTurn, equals(2));
      expect(provider.combatants.first.conditions.isEmpty, isTrue);
    });

    test('Ordem de Marcha dos PJs é serializada e usada para ordenar PJs sem iniciativa', () {
      final provider = CombatProvider();

      const pj3 = Combatant(
        id: '3',
        name: 'Mago',
        faction: Faction.pj,
        marchingOrder: '10',
      );
      const pj1 = Combatant(
        id: '1',
        name: 'Guerreiro',
        faction: Faction.pj,
        marchingOrder: '1',
      );
      const pj2 = Combatant(
        id: '2',
        name: 'Ladino',
        faction: Faction.pj,
        marchingOrder: '2',
      );

      final roundTrip = Combatant.fromJson(pj1.toJson());
      expect(roundTrip.marchingOrder, equals('1'));

      provider.addCombatant(pj3, autoRollD10: false);
      provider.addCombatant(pj1, autoRollD10: false);
      provider.addCombatant(pj2, autoRollD10: false);

      expect(provider.combatants[0].name, equals('Guerreiro'));
      expect(provider.combatants[1].name, equals('Ladino'));
      expect(provider.combatants[2].name, equals('Mago'));
    });

    test('Guia de Exploração rejeita monstros, ordena por ordem de marcha e avança turno ao final da lista', () {
      final provider = CombatProvider();

      // Rejeita monstro na exploração
      final addedMonster = provider.addExplorationCombatant(
        const Combatant(id: 'm1', name: 'Goblin', faction: Faction.monstro),
      );
      expect(addedMonster, isFalse);

      // Adiciona um monstro via combate para garantir que exploração o ignora
      provider.addCombatant(
        const Combatant(id: 'm2', name: 'Orc', faction: Faction.monstro, d10Roll: 1, hasRolled: true),
        autoRollD10: false,
      );

      const torch = Condition(
        id: 'c_torch',
        name: 'Tocha',
        durationRounds: 1,
        colorValue: 0xFFFF9800,
        decrementType: DecrementType.perTurn,
      );

      expect(
        provider.addExplorationCombatant(
          const Combatant(
            id: 'p2',
            name: 'Mago',
            faction: Faction.pj,
            marchingOrder: '2',
            conditions: [torch],
          ),
        ),
        isTrue,
      );
      expect(
        provider.addExplorationCombatant(
          const Combatant(
            id: 'p1',
            name: 'Guerreiro',
            faction: Faction.pj,
            marchingOrder: '1',
          ),
        ),
        isTrue,
      );

      // Lista de exploração contém apenas PJs ordenados pela Ordem de Marcha
      expect(provider.explorationCombatants.length, equals(2));
      expect(provider.explorationCombatants[0].name, equals('Guerreiro'));
      expect(provider.explorationCombatants[1].name, equals('Mago'));
      expect(provider.explorationTurn, equals(1));

      // Primeiro passo: Guerreiro -> Mago (turno continua 1, nenhum efeito expirou)
      var expired = provider.nextExplorationTurn();
      expect(provider.explorationTurn, equals(1));
      expect(provider.explorationIndex, equals(1));
      expect(expired, isEmpty);

      // Segundo passo (todos na lista passaram): turno de exploração sobe para 2 e Tocha expira
      expired = provider.nextExplorationTurn();
      expect(provider.explorationTurn, equals(2));
      expect(provider.explorationIndex, equals(0));
      expect(expired.length, equals(1));
      expect(expired.first.combatantName, equals('Mago'));
      expect(expired.first.condition.name, equals('Tocha'));
      expect(provider.explorationCombatants[1].conditions, isEmpty);

      // Voltar turno de exploração restaura índice e turno
      provider.previousExplorationTurn();
      expect(provider.explorationTurn, equals(1));
      expect(provider.explorationIndex, equals(1));
    });

    test('Contador de tempo total acumula 10 min por turno de exploração e 1 min por rodada de combate', () {
      final provider = CombatProvider();

      provider.addCombatant(
        const Combatant(id: 'pj1', name: 'Guerreiro', faction: Faction.pj, weaponSpeed: 2, d10Roll: 3, hasRolled: true),
        autoRollD10: false,
      );
      provider.addCombatant(
        const Combatant(id: 'm1', name: 'Orc', faction: Faction.monstro, weaponSpeed: 4, d10Roll: 5, hasRolled: true),
        autoRollD10: false,
      );

      expect(provider.totalMinutes, equals(0));
      expect(CombatProvider.formatTotalTime(0), equals('0 min'));

      // 1 turno de exploração (1 único PJ na guia exploração -> 1 passo) = +10 min
      provider.nextExplorationTurn();
      expect(provider.explorationTurn, equals(2));
      expect(provider.totalMinutes, equals(10));

      // 1 rodada de combate (2 participantes: Guerreiro e Orc) = +1 min -> total 11 min
      provider.nextTurn();
      expect(provider.totalMinutes, equals(10));
      provider.nextTurn();
      expect(provider.totalMinutes, equals(11));

      // Mais 5 turnos de exploração (+50 min) = 61 min -> 1h 01min (61 min)
      for (int i = 0; i < 5; i++) {
        provider.nextExplorationTurn();
      }
      expect(provider.totalMinutes, equals(61));
      expect(CombatProvider.formatTotalTime(61), equals('1h 01min (61 min)'));

      // Retroceder combate (-1 min) -> 60 min; retroceder exploração (-10 min) -> 50 min
      provider.previousTurn();
      expect(provider.totalMinutes, equals(60));
      provider.previousExplorationTurn();
      expect(provider.totalMinutes, equals(50));
    });

    test('Duração customizada da rodada e do turno de exploração ajustam o relógio corretamente', () {
      final provider = CombatProvider();
      provider.setRoundsPerTurn(6);
      provider.setRoundDurationSeconds(6);
      provider.setExplorationTurnDurationSeconds(300); // 5 min

      expect(provider.combatTurnDurationSeconds, equals(36));

      provider.addCombatant(
        const Combatant(id: 'pj1', name: 'Guerreiro', faction: Faction.pj, weaponSpeed: 2, d10Roll: 3, hasRolled: true),
        autoRollD10: false,
      );

      // 1 rodada = +6 seg
      provider.nextTurn();
      expect(provider.totalSeconds, equals(6));

      // 1 turno de exploração = +300 seg (5 min) -> total 306 seg (5 min 06 seg)
      provider.nextExplorationTurn();
      expect(provider.totalSeconds, equals(306));
      expect(CombatProvider.formatTotalTimeSeconds(provider.totalSeconds), equals('5 min 06 seg'));
    });

    test('Padrão: monstro e personagem permanecem na lista marcados como Morto (∞) ao morrer', () {
      final provider = CombatProvider();
      expect(provider.removeDeadMonsters, isFalse);
      expect(provider.removeDeadCharacters, isFalse);

      provider.addCombatant(
        const Combatant(
          id: 'm1',
          name: 'Esqueleto',
          faction: Faction.monstro,
          hpCurrent: 5,
          hpMax: 5,
          d10Roll: 1,
          hasRolled: true,
        ),
        autoRollD10: false,
      );
      provider.addCombatant(
        const Combatant(
          id: 'p1',
          name: 'Paladino',
          faction: Faction.pj,
          hpCurrent: 10,
          hpMax: 10,
          d10Roll: 2,
          hasRolled: true,
        ),
        autoRollD10: false,
      );

      // Mata o monstro -> permanece na lista com 0 PV e condição Morto (99)
      final mOutcome = provider.applyCombatantHpDelta(0, -8);
      expect(mOutcome.died, isTrue);
      expect(mOutcome.removedFromList, isFalse);
      expect(provider.combatants.length, equals(2));
      expect(provider.combatants[0].hpCurrent, equals(0));
      expect(provider.combatants[0].conditions.any(Condition.isDeadCondition), isTrue);

      // Mata o personagem (-20 de dano) -> permanece na lista com -10 PV, sem Inconsciente e com Morto
      final pOutcome = provider.applyCombatantHpDelta(1, -20);
      expect(pOutcome.died, isTrue);
      expect(pOutcome.removedFromList, isFalse);
      expect(provider.combatants[1].hpCurrent, equals(-10));
      expect(provider.combatants[1].conditions.any(Condition.isDeadCondition), isTrue);
      expect(provider.combatants[1].conditions.any(Condition.isUnconsciousCondition), isFalse);

      // Avançar rodada não faz personagem morto sangrar abaixo de -10
      provider.nextTurn();
      provider.nextTurn();
      expect(provider.combatants[1].hpCurrent, equals(-10));
    });

    test('Monstro morre e é removido quando removeDeadMonsters está ativado', () {
      final provider = CombatProvider();
      provider.setRemoveDeadMonsters(true);
      provider.addCombatant(
        const Combatant(
          id: 'm1',
          name: 'Orc',
          faction: Faction.monstro,
          hpCurrent: 8,
          hpMax: 8,
          d10Roll: 3,
          hasRolled: true,
        ),
        autoRollD10: false,
      );

      final outcome = provider.applyCombatantHpDelta(0, -10);
      expect(outcome.died, isTrue);
      expect(outcome.removedFromList, isTrue);
      expect(provider.combatants, isEmpty);
    });

    test('Personagem pode ficar negativo até -10, recebe Inconsciente, perde 1 PV por rodada e morre em -10', () {
      final provider = CombatProvider();
      provider.setRemoveDeadCharacters(true);
      provider.addCombatant(
        const Combatant(
          id: 'p1',
          name: 'Guerreiro',
          faction: Faction.pj,
          hpCurrent: 5,
          hpMax: 20,
          d10Roll: 2,
          hasRolled: true,
        ),
        autoRollD10: false,
      );
      provider.addCombatant(
        const Combatant(
          id: 'm1',
          name: 'Goblin',
          faction: Faction.monstro,
          hpCurrent: 7,
          hpMax: 7,
          d10Roll: 5,
          hasRolled: true,
        ),
        autoRollD10: false,
      );

      // Dano de 13 em personagem com 5 PV -> -8 PV, condição Inconsciente atribuída
      final outcome = provider.applyCombatantHpDelta(0, -13);
      expect(outcome.died, isFalse);
      expect(outcome.becameUnconscious, isTrue);
      expect(provider.combatants.first.hpCurrent, equals(-8));
      expect(
        provider.combatants.first.conditions.any(Condition.isUnconsciousCondition),
        isTrue,
      );

      // Avança 1 rodada completa (2 combatentes) -> perde 1 PV -> vai para -9 PV
      provider.nextTurn();
      expect(provider.combatants.first.hpCurrent, equals(-8));
      provider.nextTurn();
      expect(provider.combatants.first.hpCurrent, equals(-9));
      expect(provider.lastDiedCombatants, isEmpty);

      // Avança 2ª rodada completa -> atinge -10 PV -> morre e é removido da lista!
      provider.nextTurn();
      provider.nextTurn();
      expect(provider.lastDiedCombatants.length, equals(1));
      expect(provider.lastDiedCombatants.first.name, equals('Guerreiro'));
      expect(provider.combatants.any((c) => c.name == 'Guerreiro'), isFalse);
    });

    test('Cura acima de 0 PV remove condição Inconsciente e dano direto <= -10 mata personagem', () {
      final provider = CombatProvider();
      provider.setRemoveDeadCharacters(true);
      provider.addCombatant(
        const Combatant(
          id: 'p1',
          name: 'Clérigo',
          faction: Faction.pj,
          hpCurrent: 4,
          hpMax: 15,
          d10Roll: 1,
          hasRolled: true,
        ),
        autoRollD10: false,
      );

      // Cai a -2 PV
      provider.applyCombatantHpDelta(0, -6);
      expect(provider.combatants.first.hpCurrent, equals(-2));
      expect(provider.combatants.first.conditions.any(Condition.isUnconsciousCondition), isTrue);

      // Curado em +5 -> +3 PV, remove Inconsciente
      provider.applyCombatantHpDelta(0, 5);
      expect(provider.combatants.first.hpCurrent, equals(3));
      expect(provider.combatants.first.conditions.any(Condition.isUnconsciousCondition), isFalse);

      // Dano massivo de 20 (3 - 20 = -17 <= -10) -> morre na hora
      final lethal = provider.applyCombatantHpDelta(0, -20);
      expect(lethal.died, isTrue);
      expect(provider.combatants, isEmpty);
    });

    test('Personagem morre imediatamente em 0 PV quando allowNegativeHp está desativado', () {
      final provider = CombatProvider();
      provider.setAllowNegativeHp(false);
      provider.setRemoveDeadCharacters(true);
      provider.addCombatant(
        const Combatant(
          id: 'p1',
          name: 'Mago',
          faction: Faction.pj,
          hpCurrent: 6,
          hpMax: 6,
          d10Roll: 1,
          hasRolled: true,
        ),
        autoRollD10: false,
      );

      final outcome = provider.applyCombatantHpDelta(0, -6);
      expect(outcome.died, isTrue);
      expect(outcome.removedFromList, isTrue);
      expect(provider.combatants, isEmpty);
    });
  });

  group('Mecânica de Moral dos Monstros (2d10 e dados customizados)', () {
    test('Serializa e desserializa o campo morale em Combatant', () {
      const goblin = Combatant(
        id: 'm1',
        name: 'Goblin',
        faction: Faction.monstro,
        morale: 12,
      );

      final roundTrip = Combatant.fromJson(goblin.toJson());
      expect(roundTrip.morale, equals(12));

      final cleared = goblin.copyWith(clearMorale: true);
      expect(cleared.morale, isNull);
    });

    test('Sucesso: 2d10 menor ou igual à Moral não aplica condição Fugindo', () {
      // nextInt(10) + 1 -> 5 + 1 = 6 e 5 + 1 = 6 => total 12 (igual à Moral 12 -> passa)
      final rng = _FixedRandom([5, 5]);
      final combatants = <Combatant>[
        const Combatant(
          id: 'm1',
          name: 'Orc',
          faction: Faction.monstro,
          morale: 12,
          hpCurrent: 8,
          hpMax: 8,
        ),
      ];

      final results = CombatProvider.applyMoraleChecks(
        combatants,
        random: rng,
      );

      expect(results.length, equals(1));
      expect(results.first.combatantName, equals('Orc'));
      expect(results.first.roll, equals(12));
      expect(results.first.morale, equals(12));
      expect(results.first.passed, isTrue);
      expect(combatants.first.conditions.any(Condition.isFleeingCondition), isFalse);
    });

    test('Falha: 2d10 maior que a Moral marca monstro como Fugindo sem duplicar condição', () {
      // Primeiro teste: nextInt(10)+1 => 6+1=7 e 6+1=7 => 14 > 10 (falha)
      final rng = _FixedRandom([6, 6, 8, 8]);
      final combatants = <Combatant>[
        const Combatant(
          id: 'm1',
          name: 'Goblin',
          faction: Faction.monstro,
          morale: 10,
          hpCurrent: 5,
          hpMax: 5,
        ),
      ];

      final firstResults = CombatProvider.applyMoraleChecks(
        combatants,
        random: rng,
        fleeingLabel: 'Fugindo',
      );

      expect(firstResults.length, equals(1));
      expect(firstResults.first.roll, equals(14));
      expect(firstResults.first.passed, isFalse);
      expect(
        combatants.first.conditions.where(Condition.isFleeingCondition).length,
        equals(1),
      );
      expect(combatants.first.conditions.first.name, equals('Fugindo'));
      expect(combatants.first.conditions.first.durationRounds, equals(99));

      // Segundo teste falho (9 + 9 = 18 > 10): não duplica a condição Fugindo
      final secondResults = CombatProvider.applyMoraleChecks(
        combatants,
        random: rng,
        fleeingLabel: 'Fugindo',
      );

      expect(secondResults.first.passed, isFalse);
      expect(
        combatants.first.conditions.where(Condition.isFleeingCondition).length,
        equals(1),
      );
    });

    test('Suporta dados de moral customizados (ex: 2d6 e 1d20)', () {
      final provider = CombatProvider();
      provider.setMoraleDice(2, DiceType.d6);
      expect(provider.moraleDiceCount, equals(2));
      expect(provider.moraleDiceType, equals(DiceType.d6));

      final combatants = <Combatant>[
        const Combatant(
          id: 'm1',
          name: 'Kobold',
          faction: Faction.monstro,
          morale: 7,
          hpCurrent: 4,
          hpMax: 4,
        ),
      ];

      // 2d6: nextInt(6)+1 -> 2+1=3 e 3+1=4 => total 7 (<= 7 -> passa)
      final passResults = CombatProvider.applyMoraleChecks(
        combatants,
        random: _FixedRandom([2, 3]),
        diceCount: 2,
        diceSides: 6,
      );
      expect(passResults.first.roll, equals(7));
      expect(passResults.first.passed, isTrue);

      // 1d20: nextInt(20)+1 -> 11+1=12 (> 7 -> falha e marca Fugindo)
      final failResults = CombatProvider.applyMoraleChecks(
        combatants,
        random: _FixedRandom([11]),
        diceCount: 1,
        diceSides: 20,
      );
      expect(failResults.first.roll, equals(12));
      expect(failResults.first.passed, isFalse);
      expect(combatants.first.conditions.any(Condition.isFleeingCondition), isTrue);
    });

    test('Ignora monstros mortos, monstros sem moral e personagens (PJ/PdM)', () {
      final rng = _FixedRandom([9, 9]); // Sempre 18 (falharia qualquer moral < 18)
      final combatants = <Combatant>[
        const Combatant(
          id: 'm_dead',
          name: 'Esqueleto Morto',
          faction: Faction.monstro,
          morale: 8,
          hpCurrent: 0,
          hpMax: 6,
          conditions: [Condition.deadCondition],
        ),
        const Combatant(
          id: 'm_no_morale',
          name: 'Zumbi Sem Moral',
          faction: Faction.monstro,
          morale: null,
          hpCurrent: 10,
          hpMax: 10,
        ),
        const Combatant(
          id: 'pj1',
          name: 'Guerreiro',
          faction: Faction.pj,
          morale: 10,
          hpCurrent: 12,
          hpMax: 12,
        ),
        const Combatant(
          id: 'pdm1',
          name: 'Guia',
          faction: Faction.pdm,
          morale: 9,
          hpCurrent: 7,
          hpMax: 7,
        ),
        const Combatant(
          id: 'm_alive',
          name: 'Kobold Vivo',
          faction: Faction.monstro,
          morale: 11,
          hpCurrent: 4,
          hpMax: 4,
        ),
      ];

      final results = CombatProvider.applyMoraleChecks(
        combatants,
        random: rng,
      );

      // Apenas o Kobold vivo com moral definida deve ser testado
      expect(results.length, equals(1));
      expect(results.first.combatantName, equals('Kobold Vivo'));
      expect(results.first.passed, isFalse);

      expect(combatants[0].conditions.any(Condition.isFleeingCondition), isFalse);
      expect(combatants[1].conditions.any(Condition.isFleeingCondition), isFalse);
      expect(combatants[2].conditions.any(Condition.isFleeingCondition), isFalse);
      expect(combatants[3].conditions.any(Condition.isFleeingCondition), isFalse);
      expect(combatants[4].conditions.any(Condition.isFleeingCondition), isTrue);
    });
  });
}

class _FixedRandom implements Random {
  final List<int> _values;
  int _index = 0;

  _FixedRandom(this._values);

  @override
  int nextInt(int max) {
    final value = _values[_index % _values.length];
    _index++;
    return value;
  }

  @override
  double nextDouble() => throw UnimplementedError();

  @override
  bool nextBool() => throw UnimplementedError();
}