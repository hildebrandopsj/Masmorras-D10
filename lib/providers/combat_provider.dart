// lib/providers/combat_provider.dart
import 'dart:math';
import 'package:flutter/material.dart';

import '../models/combatant.dart';
import '../models/condition.dart';
import '../models/dice_type.dart';
import '../models/faction.dart';
import '../models/sort_order.dart';
import '../utils/hp_dice_parser.dart';

class DamageOutcome {
  final Combatant? updatedCombatant;
  final bool died;
  final bool removedFromList;
  final bool becameUnconscious;

  const DamageOutcome({
    required this.updatedCombatant,
    required this.died,
    this.removedFromList = false,
    required this.becameUnconscious,
  });
}

class MoraleCheckResult {
  final String combatantName;
  final int morale;
  final int roll;
  final bool passed;

  const MoraleCheckResult({
    required this.combatantName,
    required this.morale,
    required this.roll,
    required this.passed,
  });
}

class CombatProvider extends ChangeNotifier {
  final List<Combatant> _combatants = [];
  int _currentRoundIndex = 0;
  int _currentRound = 1;
  int _currentTurn = 1;
  int _roundsPerTurn = 10;
  int _roundDurationSeconds = 60; // Padrão: 1 min (60 segundos) por rodada
  int _explorationTurnDurationSeconds = 600; // Padrão: 10 min (600 segundos) por turno de exploração
  int _explorationIndex = 0;
  int _explorationTurn = 1;
  int _totalSeconds = 0;
  bool _hideMonsterHp = false;
  bool _allowNegativeHp = true;
  bool _removeDeadMonsters = false;
  bool _removeDeadCharacters = false;
  final List<Combatant> _lastDiedCombatants = [];

  SortOrder _sortOrder = SortOrder.ascending;
  DiceType _diceType = DiceType.d10;
  int _moraleDiceCount = 2;
  DiceType _moraleDiceType = DiceType.d10;

  final Random _random = Random();

  List<Combatant> get combatants => List.unmodifiable(_combatants);
  List<Combatant> get lastDiedCombatants => List.unmodifiable(_lastDiedCombatants);
  List<Combatant> get explorationCombatants {
    final party = _combatants.where((c) => c.faction != Faction.monstro).toList();
    party.sort(Combatant.compareMarchingOrder);
    return List.unmodifiable(party);
  }
  int get currentRoundIndex => _currentRoundIndex;
  int get currentRound => _currentRound;
  int get currentTurn => _currentTurn;
  int get roundsPerTurn => _roundsPerTurn;
  int get roundDurationSeconds => _roundDurationSeconds;
  int get combatTurnDurationSeconds =>
      (_roundsPerTurn > 0 ? _roundsPerTurn : 1) * _roundDurationSeconds;
  int get explorationTurnDurationSeconds => _explorationTurnDurationSeconds;
  int get explorationIndex => _explorationIndex;
  int get explorationTurn => _explorationTurn;
  int get totalSeconds => _totalSeconds;
  int get totalMinutes => _totalSeconds ~/ 60;
  bool get hideMonsterHp => _hideMonsterHp;
  bool get allowNegativeHp => _allowNegativeHp;
  bool get removeDeadMonsters => _removeDeadMonsters;
  bool get removeDeadCharacters => _removeDeadCharacters;

  static String formatDurationUnit(int seconds, {bool isEnglish = false}) {
    if (seconds % 60 == 0) {
      final mins = seconds ~/ 60;
      return '$mins min';
    }
    return isEnglish ? '$seconds sec' : '$seconds seg';
  }

  static String formatTotalTimeSeconds(int totalSec, {bool isEnglish = false}) {
    final secLabel = isEnglish ? 'sec' : 'seg';
    if (totalSec < 60) {
      return totalSec == 0 ? '0 min' : '$totalSec $secLabel';
    }
    final hours = totalSec ~/ 3600;
    final mins = (totalSec % 3600) ~/ 60;
    final secs = totalSec % 60;

    if (hours > 0) {
      final base = '${hours}h ${mins.toString().padLeft(2, '0')}min';
      if (secs > 0) {
        return '$base ${secs.toString().padLeft(2, '0')}$secLabel';
      }
      return '$base (${totalSec ~/ 60} min)';
    }

    if (secs > 0) {
      return '$mins min ${secs.toString().padLeft(2, '0')} $secLabel';
    }
    return '$mins min';
  }

  static String formatTotalTime(int minutes) {
    return formatTotalTimeSeconds(minutes * 60);
  }

  SortOrder get sortOrder => _sortOrder;
  DiceType get diceType => _diceType;
  int get moraleDiceCount => _moraleDiceCount;
  DiceType get moraleDiceType => _moraleDiceType;

  void setHideMonsterHp(bool hide) {
    _hideMonsterHp = hide;
    notifyListeners();
  }

  void setAllowNegativeHp(bool allow) {
    _allowNegativeHp = allow;
    notifyListeners();
  }

  void setRemoveDeadMonsters(bool remove) {
    _removeDeadMonsters = remove;
    notifyListeners();
  }

  void setRemoveDeadCharacters(bool remove) {
    _removeDeadCharacters = remove;
    notifyListeners();
  }

  void setRoundDurationSeconds(int seconds) {
    _roundDurationSeconds = seconds > 0 ? seconds : 60;
    notifyListeners();
  }

  void setExplorationTurnDurationSeconds(int seconds) {
    _explorationTurnDurationSeconds = seconds > 0 ? seconds : 600;
    notifyListeners();
  }

  void setRoundsPerTurn(int rounds) {
    _roundsPerTurn = rounds;
    if (_roundsPerTurn > 0) {
      _currentTurn = ((_currentRound - 1) ~/ _roundsPerTurn) + 1;
    }
    notifyListeners();
  }

  void setSortOrder(SortOrder order) {
    _sortOrder = order;
    sortCombatants();
  }

  void setDiceType(DiceType dice) {
    _diceType = dice;
    notifyListeners();
  }

  void setMoraleDice(int count, DiceType diceType) {
    _moraleDiceCount = count > 0 ? count : 1;
    _moraleDiceType = diceType;
    notifyListeners();
  }

  /// Comparador compartilhado de iniciativa (suporta Ordem de Marcha antes de rolar e desempate por Destreza + Nome).
  static int compareInitiative(Combatant a, Combatant b, SortOrder sortOrder) {
    if (!a.hasRolled && !b.hasRolled) {
      return Combatant.compareMarchingOrder(a, b);
    }
    if (!a.hasRolled) return 1;
    if (!b.hasRolled) return -1;

    final initA = a.totalInitiative;
    final initB = b.totalInitiative;

    if (initA != initB) {
      return sortOrder == SortOrder.ascending
          ? initA.compareTo(initB)
          : initB.compareTo(initA);
    }

    final dexCmp = b.dexterity.compareTo(a.dexterity);
    if (dexCmp != 0) return dexCmp;

    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  void sortCombatants() {
    _combatants.sort((a, b) => compareInitiative(a, b, _sortOrder));
    notifyListeners();
  }

  void sortByMarchingOrder() {
    _combatants.sort(Combatant.compareMarchingOrder);
    _currentRoundIndex = 0;
    notifyListeners();
  }

  void addCombatant(Combatant combatant, {bool autoRollD10 = false}) {
    var newCombatant = combatant;
    if (autoRollD10) {
      final roll = _random.nextInt(_diceType.sides) + 1;
      newCombatant = combatant.copyWith(d10Roll: roll, hasRolled: true);
    }
    _combatants.add(newCombatant);
    sortCombatants();
  }

  void addBatchMonsters({
    required String baseName,
    required int count,
    required int weaponSpeed,
    required Faction faction,
    int? hp,
    String? hpExpression,
    int? ac,
    int? morale,
    bool autoRoll = false,
  }) {
    for (int i = 1; i <= count; i++) {
      final calculatedHp = hpExpression != null && hpExpression.isNotEmpty
          ? HpDiceParser.parseAndRoll(hpExpression)
          : hp;

      final roll = autoRoll ? (_random.nextInt(_diceType.sides) + 1) : null;

      _combatants.add(
        Combatant(
          id: '${DateTime.now().millisecondsSinceEpoch}_$i',
          name: count > 1 ? '$baseName $i' : baseName,
          faction: faction,
          weaponSpeed: weaponSpeed,
          d10Roll: roll,
          hasRolled: autoRoll,
          hpCurrent: calculatedHp,
          hpMax: calculatedHp,
          hpExpression: (hpExpression != null && hpExpression.toLowerCase().contains('d'))
              ? hpExpression
              : null,
          ac: ac,
          morale: faction == Faction.monstro ? morale : null,
        ),
      );
    }
    sortCombatants();
  }

  bool addExplorationCombatant(Combatant combatant) {
    if (combatant.faction == Faction.monstro) return false;
    _combatants.add(combatant);
    sortCombatants();
    return true;
  }

  static List<MoraleCheckResult> applyMoraleChecks(
    List<Combatant> combatants, {
    Random? random,
    String fleeingLabel = 'Fugindo',
    int diceCount = 2,
    int diceSides = 10,
  }) {
    final rng = random ?? Random();
    final results = <MoraleCheckResult>[];
    final safeCount = diceCount > 0 ? diceCount : 1;
    final safeSides = diceSides > 0 ? diceSides : 10;

    for (int i = 0; i < combatants.length; i++) {
      final c = combatants[i];
      if (c.faction != Faction.monstro) continue;
      if (c.morale == null) continue;
      if (c.conditions.any(Condition.isDeadCondition)) continue;

      int roll = 0;
      for (int d = 0; d < safeCount; d++) {
        roll += rng.nextInt(safeSides) + 1;
      }
      final passed = roll <= c.morale!;

      if (!passed && !c.conditions.any(Condition.isFleeingCondition)) {
        final updatedConditions = List<Condition>.from(c.conditions)
          ..add(Condition.fleeingCondition.copyWith(name: fleeingLabel));
        combatants[i] = c.copyWith(conditions: updatedConditions);
      }

      results.add(
        MoraleCheckResult(
          combatantName: c.name,
          morale: c.morale!,
          roll: roll,
          passed: passed,
        ),
      );
    }

    return results;
  }

  List<MoraleCheckResult> rollMoraleForMonsters({String fleeingLabel = 'Fugindo'}) {
    final results = applyMoraleChecks(
      _combatants,
      random: _random,
      fleeingLabel: fleeingLabel,
      diceCount: _moraleDiceCount,
      diceSides: _moraleDiceType.sides,
    );
    if (results.isNotEmpty) {
      notifyListeners();
    }
    return results;
  }

  static List<ExpiredCondition> adjustConditions(
    List<Combatant> combatants,
    DecrementType targetType,
    int delta, {
    bool onlyNonMonsters = false,
  }) {
    final expired = <ExpiredCondition>[];
    for (int i = 0; i < combatants.length; i++) {
      final combatant = combatants[i];
      if (onlyNonMonsters && combatant.faction == Faction.monstro) continue;
      if (combatant.conditions.isEmpty) continue;

      final updated = <Condition>[];
      for (final cond in combatant.conditions) {
        if (cond.decrementType == targetType && cond.durationRounds < 99) {
          final newDuration = cond.durationRounds + delta;
          if (newDuration > 0) {
            updated.add(cond.copyWith(durationRounds: newDuration));
          } else {
            expired.add(ExpiredCondition(combatantName: combatant.name, condition: cond));
          }
        } else {
          updated.add(cond);
        }
      }
      combatants[i] = combatant.copyWith(conditions: updated);
    }
    return expired;
  }

  static Combatant _markAsDead(
    Combatant combatant, {
    required int deathHp,
    required String deadLabel,
  }) {
    final withoutUnconscious = combatant.conditions
        .where((c) => !Condition.isUnconsciousCondition(c))
        .toList();
    final alreadyDead = withoutUnconscious.any(Condition.isDeadCondition);
    if (!alreadyDead) {
      withoutUnconscious.add(
        Condition.deadCondition.copyWith(name: deadLabel),
      );
    }
    return combatant.copyWith(
      hpCurrent: deathHp,
      conditions: withoutUnconscious,
    );
  }

  /// Sincroniza as condições Morto/Inconsciente após edição manual de PV.
  static Combatant syncHealthConditions(
    Combatant combatant, {
    required bool allowNegativeHp,
    String deadLabel = 'Morto',
    String unconsciousLabel = 'Inconsciente',
  }) {
    final hp = combatant.hpCurrent;
    if (hp == null) return combatant;

    final isMonster = combatant.faction == Faction.monstro;
    final deathThreshold = (isMonster || !allowNegativeHp) ? 0 : -10;
    final conds = List<Condition>.from(combatant.conditions);

    if (hp <= deathThreshold) {
      conds.removeWhere(Condition.isUnconsciousCondition);
      if (!conds.any(Condition.isDeadCondition)) {
        conds.add(Condition.deadCondition.copyWith(name: deadLabel));
      }
    } else if (!isMonster && allowNegativeHp && hp <= 0) {
      conds.removeWhere(Condition.isDeadCondition);
      if (!conds.any(Condition.isUnconsciousCondition)) {
        conds.add(Condition.unconsciousCondition.copyWith(name: unconsciousLabel));
      }
    } else {
      conds.removeWhere(Condition.isDeadCondition);
      conds.removeWhere(Condition.isUnconsciousCondition);
    }

    return combatant.copyWith(conditions: conds);
  }

  static DamageOutcome applyHpDelta(
    Combatant combatant,
    int delta, {
    bool allowNegativeHp = true,
    bool removeDeadMonsters = false,
    bool removeDeadCharacters = false,
    String deadLabel = 'Morto',
    String unconsciousLabel = 'Inconsciente',
  }) {
    final currentHp = combatant.hpCurrent ?? 0;
    final maxHp = combatant.hpMax ?? currentHp;
    final isMonster = combatant.faction == Faction.monstro;

    if (delta < 0) {
      final rawNewHp = currentHp + delta;

      if (isMonster || !allowNegativeHp) {
        if (rawNewHp <= 0) {
          final shouldRemove = isMonster ? removeDeadMonsters : removeDeadCharacters;
          final alreadyDead = combatant.conditions.any(Condition.isDeadCondition);
          if (shouldRemove) {
            return const DamageOutcome(
              updatedCombatant: null,
              died: true,
              removedFromList: true,
              becameUnconscious: false,
            );
          }
          return DamageOutcome(
            updatedCombatant: _markAsDead(combatant, deathHp: 0, deadLabel: deadLabel),
            died: !alreadyDead,
            removedFromList: false,
            becameUnconscious: false,
          );
        }
        return DamageOutcome(
          updatedCombatant: combatant.copyWith(hpCurrent: rawNewHp),
          died: false,
          removedFromList: false,
          becameUnconscious: false,
        );
      }

      if (rawNewHp <= -10) {
        final alreadyDead = combatant.conditions.any(Condition.isDeadCondition);
        if (removeDeadCharacters) {
          return const DamageOutcome(
            updatedCombatant: null,
            died: true,
            removedFromList: true,
            becameUnconscious: false,
          );
        }
        return DamageOutcome(
          updatedCombatant: _markAsDead(combatant, deathHp: -10, deadLabel: deadLabel),
          died: !alreadyDead,
          removedFromList: false,
          becameUnconscious: false,
        );
      }

      if (rawNewHp <= 0) {
        final alreadyUnconscious = combatant.conditions.any(Condition.isUnconsciousCondition);
        final updatedConditions = alreadyUnconscious
            ? combatant.conditions
            : (List<Condition>.from(combatant.conditions)
              ..add(Condition.unconsciousCondition.copyWith(name: unconsciousLabel)));

        return DamageOutcome(
          updatedCombatant: combatant.copyWith(
            hpCurrent: rawNewHp,
            conditions: updatedConditions,
          ),
          died: false,
          removedFromList: false,
          becameUnconscious: !alreadyUnconscious,
        );
      }

      return DamageOutcome(
        updatedCombatant: combatant.copyWith(hpCurrent: rawNewHp),
        died: false,
        removedFromList: false,
        becameUnconscious: false,
      );
    }

    final newHp = min(maxHp, currentHp + delta);
    final deathThreshold = (isMonster || !allowNegativeHp) ? 0 : -10;
    var updatedConditions = List<Condition>.from(combatant.conditions);

    if (newHp > deathThreshold) {
      updatedConditions.removeWhere(Condition.isDeadCondition);
    }
    if (newHp > 0) {
      updatedConditions.removeWhere(Condition.isUnconsciousCondition);
    } else if (!isMonster && allowNegativeHp && newHp > -10) {
      if (!updatedConditions.any(Condition.isUnconsciousCondition)) {
        updatedConditions.add(
          Condition.unconsciousCondition.copyWith(name: unconsciousLabel),
        );
      }
    }

    return DamageOutcome(
      updatedCombatant: combatant.copyWith(
        hpCurrent: newHp,
        conditions: updatedConditions,
      ),
      died: false,
      removedFromList: false,
      becameUnconscious: false,
    );
  }

  static List<Combatant> applyEndOfRoundBleeding(
    List<Combatant> combatants, {
    bool allowNegativeHp = true,
    bool removeDeadCharacters = false,
    String deadLabel = 'Morto',
    void Function(int removedIndex)? onRemovedAt,
  }) {
    if (!allowNegativeHp) return const [];
    final died = <Combatant>[];
    for (int i = combatants.length - 1; i >= 0; i--) {
      final c = combatants[i];
      if (c.faction != Faction.monstro &&
          c.hpCurrent != null &&
          c.hpCurrent! <= 0 &&
          !c.conditions.any(Condition.isDeadCondition) &&
          c.conditions.any(Condition.isUnconsciousCondition)) {
        final newHp = c.hpCurrent! - 1;
        if (newHp <= -10) {
          died.insert(0, c);
          if (removeDeadCharacters) {
            combatants.removeAt(i);
            onRemovedAt?.call(i);
          } else {
            combatants[i] = _markAsDead(c, deathHp: -10, deadLabel: deadLabel);
          }
        } else {
          combatants[i] = c.copyWith(hpCurrent: newHp);
        }
      }
    }
    return died;
  }

  DamageOutcome applyCombatantHpDelta(
    int index,
    int delta, {
    String deadLabel = 'Morto',
    String unconsciousLabel = 'Inconsciente',
  }) {
    final combatant = _combatants[index];
    final outcome = applyHpDelta(
      combatant,
      delta,
      allowNegativeHp: _allowNegativeHp,
      removeDeadMonsters: _removeDeadMonsters,
      removeDeadCharacters: _removeDeadCharacters,
      deadLabel: deadLabel,
      unconsciousLabel: unconsciousLabel,
    );
    if (outcome.removedFromList) {
      _combatants.removeAt(index);
      if (index < _currentRoundIndex) {
        _currentRoundIndex = max(0, _currentRoundIndex - 1);
      } else if (_currentRoundIndex >= _combatants.length) {
        _currentRoundIndex = 0;
      }
      final partyLen = explorationCombatants.length;
      if (_explorationIndex >= partyLen) {
        _explorationIndex = max(0, partyLen - 1);
      }
    } else if (outcome.updatedCombatant != null) {
      _combatants[index] = outcome.updatedCombatant!;
    }
    notifyListeners();
    return outcome;
  }

  List<ExpiredCondition> nextTurn({String deadLabel = 'Morto'}) {
    if (_combatants.isEmpty) return const [];
    final expired = <ExpiredCondition>[];
    _lastDiedCombatants.clear();

    _currentRoundIndex++;
    bool wrappedTable = false;
    if (_currentRoundIndex >= _combatants.length) {
      _currentRoundIndex = 0;
      wrappedTable = true;
    }

    if (wrappedTable) {
      _currentRound++;
      _totalSeconds += _roundDurationSeconds;
      expired.addAll(adjustConditions(_combatants, DecrementType.perRound, -1));

      final bledOut = applyEndOfRoundBleeding(
        _combatants,
        allowNegativeHp: _allowNegativeHp,
        removeDeadCharacters: _removeDeadCharacters,
        deadLabel: deadLabel,
        onRemovedAt: (removedIdx) {
          if (removedIdx < _currentRoundIndex) {
            _currentRoundIndex = max(0, _currentRoundIndex - 1);
          } else if (_currentRoundIndex >= _combatants.length) {
            _currentRoundIndex = 0;
          }
        },
      );
      _lastDiedCombatants.addAll(bledOut);
      final partyLen = explorationCombatants.length;
      if (_explorationIndex >= partyLen) {
        _explorationIndex = max(0, partyLen - 1);
      }

      bool isNewTurn = false;
      if (_roundsPerTurn <= 0) {
        _currentTurn++;
        isNewTurn = true;
      } else {
        final calculatedTurn = ((_currentRound - 1) ~/ _roundsPerTurn) + 1;
        if (calculatedTurn > _currentTurn) {
          _currentTurn = calculatedTurn;
          isNewTurn = true;
        }
      }

      if (isNewTurn) {
        expired.addAll(adjustConditions(_combatants, DecrementType.perTurn, -1));
      }
    }

    notifyListeners();
    return expired;
  }

  void previousTurn() {
    if (_combatants.isEmpty) return;
    if (_currentRound <= 1 && _currentRoundIndex == 0) return;

    if (_currentRoundIndex > 0) {
      _currentRoundIndex--;
      notifyListeners();
      return;
    }

    _currentRoundIndex = _combatants.length - 1;
    _currentRound--;
    _totalSeconds = max(0, _totalSeconds - _roundDurationSeconds);
    adjustConditions(_combatants, DecrementType.perRound, 1);

    bool isTurnReversed = false;
    if (_roundsPerTurn <= 0) {
      if (_currentTurn > 1) {
        _currentTurn--;
        isTurnReversed = true;
      }
    } else {
      final prevCalculatedTurn = ((_currentRound - 1) ~/ _roundsPerTurn) + 1;
      if (prevCalculatedTurn < _currentTurn) {
        isTurnReversed = true;
      }
      _currentTurn = prevCalculatedTurn;
    }

    if (isTurnReversed) {
      adjustConditions(_combatants, DecrementType.perTurn, 1);
    }

    notifyListeners();
  }

  int get _roundsEquivalentPerExplorationTurn =>
      max(1, _explorationTurnDurationSeconds ~/ (_roundDurationSeconds > 0 ? _roundDurationSeconds : 60));

  List<ExpiredCondition> nextExplorationTurn() {
    final party = explorationCombatants;
    if (party.isEmpty) return const [];
    final expired = <ExpiredCondition>[];

    _explorationIndex++;
    bool wrappedParty = false;
    if (_explorationIndex >= party.length) {
      _explorationIndex = 0;
      wrappedParty = true;
    }

    if (wrappedParty) {
      _explorationTurn++;
      _totalSeconds += _explorationTurnDurationSeconds;
      expired.addAll(adjustConditions(_combatants, DecrementType.perTurn, -1, onlyNonMonsters: true));
      expired.addAll(
        adjustConditions(
          _combatants,
          DecrementType.perRound,
          -_roundsEquivalentPerExplorationTurn,
          onlyNonMonsters: true,
        ),
      );
    }

    notifyListeners();
    return expired;
  }

  void previousExplorationTurn() {
    final party = explorationCombatants;
    if (party.isEmpty) return;
    if (_explorationTurn <= 1 && _explorationIndex == 0) return;

    if (_explorationIndex > 0) {
      _explorationIndex--;
      notifyListeners();
      return;
    }

    _explorationIndex = party.length - 1;
    _explorationTurn--;
    _totalSeconds = max(0, _totalSeconds - _explorationTurnDurationSeconds);
    adjustConditions(_combatants, DecrementType.perTurn, 1, onlyNonMonsters: true);
    adjustConditions(
      _combatants,
      DecrementType.perRound,
      _roundsEquivalentPerExplorationTurn,
      onlyNonMonsters: true,
    );
    notifyListeners();
  }

  void resetExplorationTurns() {
    _explorationTurn = 1;
    _explorationIndex = 0;
    notifyListeners();
  }

  void resetTurns() {
    _currentTurn = 1;
    _currentRound = 1;
    _currentRoundIndex = 0;
    notifyListeners();
  }

  void resetTotalTime() {
    _totalSeconds = 0;
    notifyListeners();
  }

  void clearCombat() {
    _combatants.clear();
    _currentRoundIndex = 0;
    _currentRound = 1;
    _currentTurn = 1;
    _explorationIndex = 0;
    _explorationTurn = 1;
    _totalSeconds = 0;
    notifyListeners();
  }
}