// lib/views/combat_screen.dart
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../controllers/encounter_manager.dart';
import '../l10n/app_localizations.dart';
import '../models/combatant.dart';
import '../models/condition.dart';
import '../models/dice_type.dart';
import '../models/encounter_preset.dart';
import '../models/faction.dart';
import '../models/sort_order.dart';
import '../providers/combat_provider.dart';
import '../theme/app_theme.dart';
import '../utils/hp_dice_parser.dart';

import 'presets_screen.dart';
import 'settings_dialog.dart';
import '../widgets/combatant_card.dart';
import '../widgets/dialogs/add_combatant_dialog.dart';
import '../widgets/dialogs/conditions_dialog.dart';
import '../widgets/dialogs/edit_combatant_dialog.dart';
import '../widgets/dialogs/hp_change_dialog.dart';
import '../widgets/language_selector.dart';

class CombatScreen extends StatefulWidget {
  const CombatScreen({super.key});

  @override
  State<CombatScreen> createState() => _CombatScreenState();
}

class _CombatScreenState extends State<CombatScreen> with SingleTickerProviderStateMixin {
  List<Combatant> _combatants = [];
  int _currentRoundIndex = 0;
  int _currentRound = 1;
  int _currentTurn = 1;
  int _roundsPerTurn = 10;
  int _roundDurationSeconds = 60; // Padrão: 1 min (60s) por rodada
  int _explorationTurnDurationSeconds = 600; // Padrão: 10 min (600s) por turno de exploração
  int _explorationIndex = 0;
  int _explorationTurn = 1;
  int _totalSeconds = 0; // Tempo total acumulado em segundos
  bool _hideMonsterHp = false;
  bool _allowNegativeHp = true;
  bool _removeDeadMonsters = false; // false = marca condição infinita Morto (padrão)
  bool _removeDeadCharacters = false; // false = marca condição infinita Morto (padrão)
  bool _autoRollOnAdd = false;

  final TextEditingController _explorationNotesController = TextEditingController();
  bool _isExplorationNotesExpanded = true;

  late TabController _tabController;
  SortOrder _sortOrder = SortOrder.ascending;
  DiceType _diceType = DiceType.d10;
  int _moraleDiceCount = 2;
  DiceType _moraleDiceType = DiceType.d10;

  final Random _random = Random();
  final EncounterManager _encounterManager = EncounterManager();

  List<Combatant> get _explorationCombatants {
    final party = _combatants.where((c) => c.faction != Faction.monstro).toList();
    party.sort(Combatant.compareMarchingOrder);
    return party;
  }

  int get _roundsEquivalentPerExplorationTurn =>
      max(1, _explorationTurnDurationSeconds ~/ (_roundDurationSeconds > 0 ? _roundDurationSeconds : 60));

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadPresets();
    _loadSettings();
    _loadExplorationNotes();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _explorationNotesController.dispose();
    super.dispose();
  }

  Future<void> _loadPresets() async {
    await _encounterManager.loadPresets();
    setState(() {});
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      final orderIndex = prefs.getInt('sort_order');
      if (orderIndex != null && orderIndex < SortOrder.values.length) {
        _sortOrder = SortOrder.values[orderIndex];
      }
      final diceIndex = prefs.getInt('dice_type');
      if (diceIndex != null && diceIndex < DiceType.values.length) {
        _diceType = DiceType.values[diceIndex];
      }
      _moraleDiceCount = prefs.getInt('morale_dice_count') ?? 2;
      final moraleDiceIndex = prefs.getInt('morale_dice_type');
      if (moraleDiceIndex != null && moraleDiceIndex < DiceType.values.length) {
        _moraleDiceType = DiceType.values[moraleDiceIndex];
      }
      _roundsPerTurn = prefs.getInt('rounds_per_turn') ?? 10;
      _roundDurationSeconds = prefs.getInt('round_duration_seconds') ?? 60;
      _explorationTurnDurationSeconds = prefs.getInt('exploration_turn_duration_seconds') ?? 600;
      if (prefs.containsKey('total_seconds')) {
        _totalSeconds = prefs.getInt('total_seconds') ?? 0;
      } else {
        _totalSeconds = (prefs.getInt('total_minutes') ?? 0) * 60;
      }
      _hideMonsterHp = prefs.getBool('hide_monster_hp') ?? false;
      _allowNegativeHp = prefs.getBool('allow_negative_hp') ?? true;
      _removeDeadMonsters = prefs.getBool('remove_dead_monsters') ?? false;
      _removeDeadCharacters = prefs.getBool('remove_dead_characters') ?? false;
      _autoRollOnAdd = prefs.getBool('auto_roll_on_add') ?? false;
      if (_roundsPerTurn > 0) {
        _currentTurn = ((_currentRound - 1) ~/ _roundsPerTurn) + 1;
      }
    });
  }

  Future<void> _loadExplorationNotes() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _explorationNotesController.text = prefs.getString('exploration_notes') ?? '';
    });
  }

  Future<void> _saveExplorationNotes(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('exploration_notes', value);
  }

  Future<void> _saveTotalSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('total_seconds', _totalSeconds);
    await prefs.setInt('total_minutes', _totalSeconds ~/ 60);
  }

  Future<void> _saveSettings(
    SortOrder order,
    DiceType dice,
    int moraleDiceCount,
    DiceType moraleDiceType,
    int roundsPerTurn,
    int roundDurationSeconds,
    int explorationTurnDurationSeconds,
    bool hideMonsterHp,
    bool allowNegativeHp,
    bool removeDeadMonsters,
    bool removeDeadCharacters,
    bool autoRollOnAdd,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sort_order', order.index);
    await prefs.setInt('dice_type', dice.index);
    await prefs.setInt('morale_dice_count', moraleDiceCount);
    await prefs.setInt('morale_dice_type', moraleDiceType.index);
    await prefs.setInt('rounds_per_turn', roundsPerTurn);
    await prefs.setInt('round_duration_seconds', roundDurationSeconds);
    await prefs.setInt('exploration_turn_duration_seconds', explorationTurnDurationSeconds);
    await prefs.setBool('hide_monster_hp', hideMonsterHp);
    await prefs.setBool('allow_negative_hp', allowNegativeHp);
    await prefs.setBool('remove_dead_monsters', removeDeadMonsters);
    await prefs.setBool('remove_dead_characters', removeDeadCharacters);
    await prefs.setBool('auto_roll_on_add', autoRollOnAdd);
  }

  void _sortCombatants() {
    setState(() {
      _combatants.sort((a, b) => CombatProvider.compareInitiative(a, b, _sortOrder));
    });
  }

  void _rollAllInitiatives() {
    setState(() {
      _combatants = _combatants.map((c) {
        final roll = _random.nextInt(_diceType.sides) + 1;
        return c.copyWith(d10Roll: roll, hasRolled: true);
      }).toList();
      _sortCombatants();
      _currentRoundIndex = 0;
    });
  }

  void _rollSingleInitiative(int index) {
    final roll = _random.nextInt(_diceType.sides) + 1;
    setState(() {
      _combatants[index] = _combatants[index].copyWith(
        d10Roll: roll,
        hasRolled: true,
      );
      _sortCombatants();
    });
  }

  void _rollMonstersMorale() {
    final loc = AppLocalizations.of(context);
    final moraleFormula = '$_moraleDiceCount${_moraleDiceType.displayName}';
    final results = <MoraleCheckResult>[];

    setState(() {
      results.addAll(
        CombatProvider.applyMoraleChecks(
          _combatants,
          random: _random,
          fleeingLabel: loc.translate('fleeing'),
          diceCount: _moraleDiceCount,
          diceSides: _moraleDiceType.sides,
        ),
      );
    });

    if (results.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.translate('noMonstersWithMorale')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.flag, color: AppTheme.primaryGold),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                loc.translate('moraleResultsTitle'),
                style: GoogleFonts.cinzel(
                  color: AppTheme.primaryGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: results.map((r) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      r.passed ? Icons.check_circle : Icons.directions_run,
                      size: 18,
                      color: r.passed ? Colors.greenAccent : Colors.orangeAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${r.combatantName}: $moraleFormula = ${r.roll} / ${loc.translate('morale')} ${r.morale} — '
                        '${r.passed ? loc.translate('moralePassed') : loc.translate('fleeing')}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: r.passed ? FontWeight.normal : FontWeight.bold,
                          color: r.passed ? Colors.white : Colors.orangeAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showExpiredConditionsDialog(List<ExpiredCondition> expired) {
    if (!mounted || expired.isEmpty) return;
    final loc = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.notifications_active, color: AppTheme.primaryGold),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                loc.translate('effectEndedTitle'),
                style: GoogleFonts.cinzel(
                  color: AppTheme.primaryGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                expired.length == 1
                    ? loc.translate('effectEndedMessage')
                    : loc.translate('effectEndedMessagePlural'),
                style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[300]),
              ),
              const SizedBox(height: 10),
              ...expired.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.hourglass_empty, size: 16, color: item.condition.color),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${item.condition.name} (${item.combatantName}) ${loc.translate('effectEndedSuffix')}',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showDeathDialog(List<Combatant> diedCombatants) {
    if (!mounted || diedCombatants.isEmpty) return;
    final loc = AppLocalizations.of(context);
    final hasMonster = diedCombatants.any((c) => c.faction == Faction.monstro);
    final hasCharacter = diedCombatants.any((c) => c.faction != Faction.monstro);

    final String titleText;
    if (hasCharacter && !hasMonster) {
      titleText = loc.translate('characterDiedTitle');
    } else if (hasMonster && !hasCharacter) {
      titleText = loc.translate('monsterDiedTitle');
    } else {
      titleText = '${loc.translate('monsterDiedTitle')} / ${loc.translate('characterDiedTitle')}';
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.dangerous, color: Colors.redAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                titleText,
                style: GoogleFonts.cinzel(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: diedCombatants.map((c) {
            final isMonster = c.faction == Faction.monstro;
            final String msg;
            if (isMonster) {
              msg = _removeDeadMonsters
                  ? '${c.name} ${loc.translate('monsterDiedMessage')}'
                  : '${c.name} ${loc.translate('monsterMarkedDeadMessage')}';
            } else if (_removeDeadCharacters) {
              final charDeathMsgKey = _allowNegativeHp
                  ? 'characterDiedMessage'
                  : 'characterDiedZeroMessage';
              msg = '${c.name} ${loc.translate(charDeathMsgKey)}';
            } else {
              final charMarkedKey = _allowNegativeHp
                  ? 'characterMarkedDeadMessage'
                  : 'characterMarkedDeadZeroMessage';
              msg = '${c.name} ${loc.translate(charMarkedKey)}';
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.heart_broken, size: 16, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      msg,
                      style: GoogleFonts.inter(fontSize: 14, color: Colors.white),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[800]),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _nextTurn() {
    if (_combatants.isEmpty) return;
    final loc = AppLocalizations.of(context);
    final expired = <ExpiredCondition>[];
    final died = <Combatant>[];

    setState(() {
      _currentRoundIndex++;
      bool wrappedTable = false;
      if (_currentRoundIndex >= _combatants.length) {
        _currentRoundIndex = 0;
        wrappedTable = true;
      }

      if (wrappedTable) {
        _currentRound++;
        _totalSeconds += _roundDurationSeconds;
        expired.addAll(
          CombatProvider.adjustConditions(_combatants, DecrementType.perRound, -1),
        );

        died.addAll(
          CombatProvider.applyEndOfRoundBleeding(
            _combatants,
            allowNegativeHp: _allowNegativeHp,
            removeDeadCharacters: _removeDeadCharacters,
            deadLabel: loc.translate('dead'),
            onRemovedAt: (removedIdx) {
              if (removedIdx < _currentRoundIndex) {
                _currentRoundIndex = max(0, _currentRoundIndex - 1);
              } else if (_currentRoundIndex >= _combatants.length) {
                _currentRoundIndex = 0;
              }
            },
          ),
        );
        final partyLen = _explorationCombatants.length;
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
          expired.addAll(
            CombatProvider.adjustConditions(_combatants, DecrementType.perTurn, -1),
          );
        }
      }
    });

    if (expired.isNotEmpty) {
      _showExpiredConditionsDialog(expired);
    }
    if (died.isNotEmpty) {
      _showDeathDialog(died);
    }
    _saveTotalSeconds();
  }

  void _previousTurn() {
    if (_combatants.isEmpty) return;
    if (_currentRound <= 1 && _currentRoundIndex == 0) return;

    setState(() {
      if (_currentRoundIndex > 0) {
        _currentRoundIndex--;
        return;
      }

      _currentRoundIndex = _combatants.length - 1;
      _currentRound--;
      _totalSeconds = max(0, _totalSeconds - _roundDurationSeconds);
      CombatProvider.adjustConditions(_combatants, DecrementType.perRound, 1);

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
        CombatProvider.adjustConditions(_combatants, DecrementType.perTurn, 1);
      }
    });
    _saveTotalSeconds();
  }

  void _nextExplorationTurn() {
    final party = _explorationCombatants;
    if (party.isEmpty) return;
    final expired = <ExpiredCondition>[];

    setState(() {
      _explorationIndex++;
      bool wrappedParty = false;
      if (_explorationIndex >= party.length) {
        _explorationIndex = 0;
        wrappedParty = true;
      }

      if (wrappedParty) {
        _explorationTurn++;
        _totalSeconds += _explorationTurnDurationSeconds;
        expired.addAll(
          CombatProvider.adjustConditions(
            _combatants,
            DecrementType.perTurn,
            -1,
            onlyNonMonsters: true,
          ),
        );
        expired.addAll(
          CombatProvider.adjustConditions(
            _combatants,
            DecrementType.perRound,
            -_roundsEquivalentPerExplorationTurn,
            onlyNonMonsters: true,
          ),
        );
      }
    });

    if (expired.isNotEmpty) {
      _showExpiredConditionsDialog(expired);
    }
    _saveTotalSeconds();
  }

  void _previousExplorationTurn() {
    final party = _explorationCombatants;
    if (party.isEmpty) return;
    if (_explorationTurn <= 1 && _explorationIndex == 0) return;

    setState(() {
      if (_explorationIndex > 0) {
        _explorationIndex--;
        return;
      }

      _explorationIndex = party.length - 1;
      _explorationTurn--;
      _totalSeconds = max(0, _totalSeconds - _explorationTurnDurationSeconds);
      CombatProvider.adjustConditions(
        _combatants,
        DecrementType.perTurn,
        1,
        onlyNonMonsters: true,
      );
      CombatProvider.adjustConditions(
        _combatants,
        DecrementType.perRound,
        _roundsEquivalentPerExplorationTurn,
        onlyNonMonsters: true,
      );
    });
    _saveTotalSeconds();
  }

  void _resetTotalTimeCounter() {
    final loc = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          loc.translate('resetTotalTimeTitle'),
          style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
        ),
        content: Text(loc.translate('confirmResetTotalTime')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _totalSeconds = 0;
              });
              _saveTotalSeconds();
              Navigator.of(ctx).pop();
            },
            child: Text(loc.translate('reset')),
          ),
        ],
      ),
    );
  }

  void _resetExplorationTurnCounter() {
    final loc = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          loc.translate('resetExplorationTitle'),
          style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
        ),
        content: Text(loc.translate('confirmResetExploration')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _explorationTurn = 1;
                _explorationIndex = 0;
              });
              Navigator.of(ctx).pop();
            },
            child: Text(loc.translate('reset')),
          ),
        ],
      ),
    );
  }

  void _resetTurnCounter() {
    final loc = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          loc.translate('resetTurnsTitle'),
          style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
        ),
        content: Text(loc.translate('confirmResetTurns')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _currentTurn = 1;
                _currentRound = 1;
                _currentRoundIndex = 0;
              });
              Navigator.of(ctx).pop();
            },
            child: Text(loc.translate('reset')),
          ),
        ],
      ),
    );
  }

  void _updateHp(int index, num delta) {
    if (index < 0 || index >= _combatants.length) return;
    final loc = AppLocalizations.of(context);
    final c = _combatants[index];
    final outcome = CombatProvider.applyHpDelta(
      c,
      delta.toInt(),
      allowNegativeHp: _allowNegativeHp,
      removeDeadMonsters: _removeDeadMonsters,
      removeDeadCharacters: _removeDeadCharacters,
      deadLabel: loc.translate('dead'),
      unconsciousLabel: loc.translate('unconscious'),
    );

    if (outcome.removedFromList) {
      _deleteCombatantAt(index);
      if (outcome.died) _showDeathDialog([c]);
      return;
    }

    if (outcome.updatedCombatant != null) {
      setState(() {
        _combatants[index] = outcome.updatedCombatant!;
      });
      if (outcome.died) {
        _showDeathDialog([outcome.updatedCombatant!]);
      }
    }
  }

  void _openHpChangeDialog(int index) {
    final c = _combatants[index];
    final currentHp = c.hpCurrent ?? 0;
    final maxHp = c.hpMax ?? currentHp;
    final hideHp = _hideMonsterHp && c.faction == Faction.monstro;

    showDialog(
      context: context,
      builder: (ctx) => HpChangeDialog(
        combatantName: c.name,
        currentHp: currentHp,
        maxHp: maxHp,
        hideHp: hideHp,
        allowNegativeHp: _allowNegativeHp && c.faction != Faction.monstro,
        onApplyDamage: (amount) => _updateHp(index, -amount),
        onApplyHeal: (amount) => _updateHp(index, amount),
      ),
    );
  }

  void _addSingleCombatant(Combatant combatant, bool autoRoll) {
    var newCombatant = combatant.copyWith(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
    );

    if (autoRoll) {
      final roll = _random.nextInt(_diceType.sides) + 1;
      newCombatant = newCombatant.copyWith(d10Roll: roll, hasRolled: true);
    }

    setState(() {
      _combatants.add(newCombatant);
      _sortCombatants();
    });
  }

  void _addBatchCombatants({
    required String baseName,
    required int count,
    required int weaponSpeed,
    required Faction faction,
    int? hp,
    String? hpExpression,
    int? ac,
    int? morale,
  }) {
    final newBatch = <Combatant>[];
    for (int i = 1; i <= count; i++) {
      final calculatedHp = hpExpression != null && hpExpression.isNotEmpty
          ? HpDiceParser.parseAndRoll(hpExpression)
          : hp;

      final roll = _autoRollOnAdd ? (_random.nextInt(_diceType.sides) + 1) : null;

      newBatch.add(
        Combatant(
          id: '${DateTime.now().millisecondsSinceEpoch}_$i',
          name: count > 1 ? '$baseName $i' : baseName,
          faction: faction,
          weaponSpeed: weaponSpeed,
          d10Roll: roll,
          hasRolled: _autoRollOnAdd,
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

    setState(() {
      _combatants.addAll(newBatch);
      _sortCombatants();
    });
  }

  void _addCondition(int index, Condition condition) {
    setState(() {
      final c = _combatants[index];
      final updatedConditions = List<Condition>.from(c.conditions)..add(condition);
      _combatants[index] = c.copyWith(conditions: updatedConditions);
    });
  }

  void _removeCondition(int index, Condition condition) {
    setState(() {
      final c = _combatants[index];
      final updatedConditions = List<Condition>.from(c.conditions)
        ..removeWhere((item) => item.id == condition.id);
      _combatants[index] = c.copyWith(conditions: updatedConditions);
    });
  }

  void _clearCombat() {
    final loc = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          loc.translate('clearCombatTitle'),
          style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
        ),
        content: Text(loc.translate('confirmClearCombat')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() {
                _combatants.clear();
                _currentRoundIndex = 0;
                _currentRound = 1;
                _currentTurn = 1;
                _explorationIndex = 0;
                _explorationTurn = 1;
                _totalSeconds = 0;
              });
              _saveTotalSeconds();
              Navigator.of(ctx).pop();
            },
            child: Text(loc.translate('clear')),
          ),
        ],
      ),
    );
  }

  void _openEncounterDialog({bool allowEncounters = true}) async {
    final selectedPreset = await Navigator.of(context).push<EncounterPreset>(
      MaterialPageRoute(
        builder: (ctx) => PresetsScreen(
          encounterManager: _encounterManager,
          currentCombatants: _combatants,
          allowEncounters: allowEncounters,
        ),
      ),
    );

    if (selectedPreset != null && selectedPreset.combatants.isNotEmpty) {
      var incoming = _encounterManager.preparePresetCombatants(
        selectedPreset,
        reRollHpForMonsters: selectedPreset.type == PresetType.encounter,
      );

      if (!allowEncounters) {
        final hasMonsters = incoming.any((c) => c.faction == Faction.monstro);
        incoming = incoming.where((c) => c.faction != Faction.monstro).toList();
        if (hasMonsters && mounted) {
          final loc = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(loc.translate('monstersNotAllowedInExploration')),
              backgroundColor: Colors.orange,
            ),
          );
        }
        if (incoming.isEmpty) return;
      }

      final existingNames = _combatants.map((c) => c.name.toLowerCase()).toSet();
      final duplicateCombatants = incoming
          .where((c) => existingNames.contains(c.name.toLowerCase()))
          .toList();

      if (duplicateCombatants.isNotEmpty && mounted) {
        final loc = AppLocalizations.of(context);

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(loc.translate('duplicateWarningTitle')),
            content: Text(
              '${loc.translate('duplicateWarningMessage')}\n\n'
              '${duplicateCombatants.map((c) => '• ${c.name}').join('\n')}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
              ),
              TextButton(
                onPressed: () {
                  final newOnly = incoming
                      .where((c) => !existingNames.contains(c.name.toLowerCase()))
                      .toList();

                  setState(() {
                    _combatants.addAll(newOnly);
                    _sortCombatants();
                  });
                  Navigator.of(ctx).pop();
                },
                child: Text(loc.translate('ignoreDuplicates')),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _combatants.addAll(incoming);
                    _sortCombatants();
                  });
                  Navigator.of(ctx).pop();
                },
                child: Text(loc.translate('addAnyway')),
              ),
            ],
          ),
        );
      } else {
        setState(() {
          _combatants.addAll(incoming);
          _sortCombatants();
        });
      }
    }
  }

  void _openSettingsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => SettingsDialog(
        currentSortOrder: _sortOrder,
        currentDiceType: _diceType,
        currentMoraleDiceCount: _moraleDiceCount,
        currentMoraleDiceType: _moraleDiceType,
        currentRoundsPerTurn: _roundsPerTurn,
        currentRoundDurationSeconds: _roundDurationSeconds,
        currentExplorationTurnDurationSeconds: _explorationTurnDurationSeconds,
        hideMonsterHp: _hideMonsterHp,
        allowNegativeHp: _allowNegativeHp,
        removeDeadMonsters: _removeDeadMonsters,
        removeDeadCharacters: _removeDeadCharacters,
        autoRollOnAdd: _autoRollOnAdd,
        onSave: (
          order,
          dice,
          moraleDiceCount,
          moraleDiceType,
          roundsPerTurn,
          roundDurationSeconds,
          explorationTurnDurationSeconds,
          hideMonsterHp,
          allowNegativeHp,
          removeDeadMonsters,
          removeDeadCharacters,
          autoRollOnAdd,
        ) {
          setState(() {
            _sortOrder = order;
            _diceType = dice;
            _moraleDiceCount = moraleDiceCount;
            _moraleDiceType = moraleDiceType;
            _roundsPerTurn = roundsPerTurn;
            _roundDurationSeconds = roundDurationSeconds;
            _explorationTurnDurationSeconds = explorationTurnDurationSeconds;
            _hideMonsterHp = hideMonsterHp;
            _allowNegativeHp = allowNegativeHp;
            _removeDeadMonsters = removeDeadMonsters;
            _removeDeadCharacters = removeDeadCharacters;
            _autoRollOnAdd = autoRollOnAdd;
            if (_roundsPerTurn > 0) {
              _currentTurn = ((_currentRound - 1) ~/ _roundsPerTurn) + 1;
            }
            _sortCombatants();
          });
          _saveSettings(
            order,
            dice,
            moraleDiceCount,
            moraleDiceType,
            roundsPerTurn,
            roundDurationSeconds,
            explorationTurnDurationSeconds,
            hideMonsterHp,
            allowNegativeHp,
            removeDeadMonsters,
            removeDeadCharacters,
            autoRollOnAdd,
          );
        },
      ),
    );
  }

  void _openSetInitiativeDialog(int index) {
    final combatant = _combatants[index];
    final loc = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: combatant.d10Roll?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final parsedRoll = int.tryParse(controller.text.trim()) ?? 0;
            final calculatedTotal = parsedRoll + combatant.weaponSpeed;

            return AlertDialog(
              title: Text(
                '${loc.translate('enterInitiative')} - ${combatant.name}',
                style: GoogleFonts.cinzel(
                  color: AppTheme.primaryGold,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${loc.translate('action')}: ${combatant.weaponSpeed}',
                    style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[400]),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      labelText: loc.translate('diceValue'),
                      hintText: 'Ex: 1 a ${_diceType.sides}',
                      helperText: '${loc.translate('total')}: $calculatedTotal ($parsedRoll + ${combatant.weaponSpeed})',
                      prefixIcon: const Icon(Icons.casino, color: AppTheme.primaryGold),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () {
                    final roll = int.tryParse(controller.text.trim());
                    if (roll != null) {
                      setState(() {
                        _combatants[index] = combatant.copyWith(
                          d10Roll: roll,
                          hasRolled: true,
                        );
                        _sortCombatants();
                      });
                    }
                    Navigator.of(ctx).pop();
                  },
                  child: Text(loc.translate('save')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openEditDialog(int index) {
    final loc = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => EditCombatantDialog(
        combatant: _combatants[index],
        onSave: (updated) {
          final adjusted = CombatProvider.syncHealthConditions(
            updated,
            allowNegativeHp: _allowNegativeHp,
            deadLabel: loc.translate('dead'),
            unconsciousLabel: loc.translate('unconscious'),
          );
          setState(() {
            _combatants[index] = adjusted;
            _sortCombatants();
          });
        },
      ),
    );
  }

  void _openConditionsDialog(int index) {
    showDialog(
      context: context,
      builder: (ctx) => ConditionsDialog(
        onAddCondition: (condition) => _addCondition(index, condition),
      ),
    );
  }

  void _openAddCombatantDialog({bool allowMonsters = true}) {
    showDialog(
      context: context,
      builder: (ctx) => AddCombatantDialog(
        allowMonsters: allowMonsters,
        autoRollOnAdd: _autoRollOnAdd,
        onAddSingle: _addSingleCombatant,
        onAddBatch: _addBatchCombatants,
      ),
    );
  }

  void _deleteCombatantAt(int realIndex) {
    if (realIndex < 0 || realIndex >= _combatants.length) return;
    setState(() {
      _combatants.removeAt(realIndex);
      if (realIndex < _currentRoundIndex) {
        _currentRoundIndex = max(0, _currentRoundIndex - 1);
      } else if (_currentRoundIndex >= _combatants.length) {
        _currentRoundIndex = max(0, _combatants.length - 1);
      }
      final partyLen = _explorationCombatants.length;
      if (_explorationIndex >= partyLen) {
        _explorationIndex = max(0, partyLen - 1);
      }
    });
  }

  Widget _buildCombatTab(AppLocalizations loc) {
    final moraleFormula = '$_moraleDiceCount${_moraleDiceType.displayName}';
    final hasMonstersWithMorale = _combatants.any(
      (c) =>
          c.faction == Faction.monstro &&
          c.morale != null &&
          !c.conditions.any(Condition.isDeadCondition),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.casino),
                    label: Text(
                      '${loc.translate('rollInitiative')} (${_diceType.displayName})',
                      style: GoogleFonts.cinzel(fontSize: 14, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: _combatants.isEmpty ? null : _rollAllInitiatives,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.flag),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange[800],
                      foregroundColor: Colors.white,
                    ),
                    label: Text(
                      '${loc.translate('rollMorale')} ($moraleFormula)',
                      style: GoogleFonts.cinzel(fontSize: 14, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: hasMonstersWithMorale ? _rollMonstersMorale : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    '${loc.translate('turnLabel')}: $_currentTurn (${loc.translate('roundLabel')}: $_currentRound)',
                    style: GoogleFonts.cinzel(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.restart_alt, size: 20, color: AppTheme.primaryGold),
                    tooltip: loc.translate('resetTurnsTitle'),
                    onPressed: _combatants.isEmpty ? null : _resetTurnCounter,
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.directions_walk, size: 18, color: AppTheme.primaryGold),
                    tooltip: loc.translate('sortByMarchingOrder'),
                    onPressed: _combatants.isEmpty
                        ? null
                        : () {
                            setState(() {
                              _combatants.sort(Combatant.compareMarchingOrder);
                              _currentRoundIndex = 0;
                            });
                          },
                  ),
                  Text(
                    _sortOrder.shortName(context),
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _combatants.isEmpty
              ? Center(
                  child: Text(
                    loc.translate('emptyCombat'),
                    style: GoogleFonts.inter(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: _combatants.length,
                  itemBuilder: (context, index) {
                    final combatant = _combatants[index];
                    return CombatantCard(
                      combatant: combatant,
                      rankIndex: index + 1,
                      isActiveTurn: index == _currentRoundIndex,
                      hideMonsterHp: _hideMonsterHp,
                      allowNegativeHp: _allowNegativeHp,
                      onRollD10: () => _rollSingleInitiative(index),
                      onSetInitiative: () => _openSetInitiativeDialog(index),
                      onEdit: () => _openEditDialog(index),
                      onDelete: () => _deleteCombatantAt(index),
                      onAddCondition: () => _openConditionsDialog(index),
                      onRemoveCondition: (cond) => _removeCondition(index, cond),
                      onHpChange: (delta) => _updateHp(index, delta.toInt()),
                      onOpenHpDialog: () => _openHpChangeDialog(index),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildExplorationTab(AppLocalizations loc) {
    final party = _explorationCombatants;
    final safeActiveIndex = party.isEmpty ? 0 : _explorationIndex.clamp(0, party.length - 1);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    '${loc.translate('explorationTurnLabel')}: $_explorationTurn',
                    style: GoogleFonts.cinzel(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.restart_alt, size: 20, color: AppTheme.primaryGold),
                    tooltip: loc.translate('resetExplorationTitle'),
                    onPressed: party.isEmpty ? null : _resetExplorationTurnCounter,
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.directions_walk, size: 16, color: AppTheme.primaryGold),
                  const SizedBox(width: 4),
                  Text(
                    loc.translate('marchingOrder'),
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[300]),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          decoration: BoxDecoration(
            color: AppTheme.surfaceLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.primaryGold.withAlpha(90)),
          ),
          child: Column(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  setState(() {
                    _isExplorationNotesExpanded = !_isExplorationNotesExpanded;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.edit_note, size: 20, color: AppTheme.primaryGold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          loc.translate('explorationNotes'),
                          style: GoogleFonts.cinzel(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGold,
                          ),
                        ),
                      ),
                      if (_explorationNotesController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear, size: 16, color: Colors.grey),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: loc.translate('clear'),
                          onPressed: () {
                            setState(() {
                              _explorationNotesController.clear();
                            });
                            _saveExplorationNotes('');
                          },
                        ),
                      const SizedBox(width: 8),
                      Icon(
                        _isExplorationNotesExpanded ? Icons.expand_less : Icons.expand_more,
                        color: AppTheme.primaryGold,
                      ),
                    ],
                  ),
                ),
              ),
              if (_isExplorationNotesExpanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: TextField(
                    controller: _explorationNotesController,
                    maxLines: 3,
                    minLines: 2,
                    onChanged: (val) {
                      setState(() {});
                      _saveExplorationNotes(val);
                    },
                    style: GoogleFonts.inter(fontSize: 13, color: Colors.white),
                    decoration: InputDecoration(
                      hintText: loc.translate('explorationNotesHint'),
                      hintStyle: GoogleFonts.inter(fontSize: 12, color: Colors.grey[500]),
                      isDense: true,
                      filled: true,
                      fillColor: AppTheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: party.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      loc.translate('emptyExploration'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(color: Colors.grey),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: party.length,
                  itemBuilder: (context, index) {
                    final combatant = party[index];
                    final realIndex = _combatants.indexWhere((c) => c.id == combatant.id);
                    return CombatantCard(
                      combatant: combatant,
                      rankIndex: index + 1,
                      isActiveTurn: index == safeActiveIndex,
                      isExplorationMode: true,
                      allowNegativeHp: _allowNegativeHp,
                      onRollD10: () {},
                      onEdit: () {
                        if (realIndex != -1) _openEditDialog(realIndex);
                      },
                      onDelete: () => _deleteCombatantAt(realIndex),
                      onAddCondition: () {
                        if (realIndex != -1) _openConditionsDialog(realIndex);
                      },
                      onRemoveCondition: (cond) {
                        if (realIndex != -1) _removeCondition(realIndex, cond);
                      },
                      onHpChange: (delta) {
                        if (realIndex != -1) _updateHp(realIndex, delta.toInt());
                      },
                      onOpenHpDialog: () {
                        if (realIndex != -1) _openHpChangeDialog(realIndex);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final isEnglish = loc.locale.languageCode == 'en';
    final isExplorationTab = _tabController.index == 1;
    final party = _explorationCombatants;
    final appTitleText = loc.translate('appTitle');
    final isCompactScreen = MediaQuery.of(context).size.width < 600;
    final roundDurationText = CombatProvider.formatDurationUnit(
      _roundDurationSeconds,
      isEnglish: isEnglish,
    );
    final expDurationText = CombatProvider.formatDurationUnit(
      _explorationTurnDurationSeconds,
      isEnglish: isEnglish,
    );
    final timeScaleText = isEnglish
        ? '1 Turn = $expDurationText • 1 Round = $roundDurationText'
        : '1 Turno = $expDurationText • 1 Rodada = $roundDurationText';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          appTitleText.isNotEmpty ? appTitleText : 'Masmorra D10',
          style: GoogleFonts.cinzel(fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        actions: isCompactScreen
            ? [
                const LanguageSelector(),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    if (value == 'presets') {
                      _openEncounterDialog(allowEncounters: !isExplorationTab);
                    } else if (value == 'clear' && _combatants.isNotEmpty) {
                      _clearCombat();
                    } else if (value == 'hide_hp') {
                      setState(() {
                        _hideMonsterHp = !_hideMonsterHp;
                      });
                      _saveSettings(
                        _sortOrder,
                        _diceType,
                        _moraleDiceCount,
                        _moraleDiceType,
                        _roundsPerTurn,
                        _roundDurationSeconds,
                        _explorationTurnDurationSeconds,
                        _hideMonsterHp,
                        _allowNegativeHp,
                        _removeDeadMonsters,
                        _removeDeadCharacters,
                        _autoRollOnAdd,
                      );
                    } else if (value == 'settings') {
                      _openSettingsDialog();
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'presets',
                      child: ListTile(
                        leading: const Icon(Icons.bookmark, color: AppTheme.primaryGold),
                        title: Text(loc.translate('presets')),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'hide_hp',
                      child: ListTile(
                        leading: Icon(
                          _hideMonsterHp ? Icons.visibility_off : Icons.visibility,
                          color: AppTheme.primaryGold,
                        ),
                        title: Text(loc.translate('hideMonsterHp')),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'settings',
                      child: ListTile(
                        leading: const Icon(Icons.settings, color: AppTheme.primaryGold),
                        title: Text(loc.translate('settings')),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    if (_combatants.isNotEmpty)
                      PopupMenuItem(
                        value: 'clear',
                        child: ListTile(
                          leading: const Icon(Icons.delete_sweep, color: Colors.redAccent),
                          title: Text(loc.translate('clear')),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                  ],
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.bookmark),
                  tooltip: loc.translate('presets'),
                  onPressed: () => _openEncounterDialog(allowEncounters: !isExplorationTab),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_sweep),
                  tooltip: loc.translate('clear'),
                  onPressed: _combatants.isEmpty ? null : _clearCombat,
                ),
                IconButton(
                  icon: Icon(_hideMonsterHp ? Icons.visibility_off : Icons.visibility),
                  tooltip: loc.translate('hideMonsterHp'),
                  onPressed: () {
                    setState(() {
                      _hideMonsterHp = !_hideMonsterHp;
                    });
                    _saveSettings(
                      _sortOrder,
                      _diceType,
                      _moraleDiceCount,
                      _moraleDiceType,
                      _roundsPerTurn,
                      _roundDurationSeconds,
                      _explorationTurnDurationSeconds,
                      _hideMonsterHp,
                      _allowNegativeHp,
                      _removeDeadMonsters,
                      _removeDeadCharacters,
                      _autoRollOnAdd,
                    );
                  },
                ),
                const LanguageSelector(),
                IconButton(
                  icon: const Icon(Icons.settings),
                  tooltip: loc.translate('settings'),
                  onPressed: _openSettingsDialog,
                ),
              ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryGold,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppTheme.primaryGold,
          tabs: [
            Tab(icon: const Icon(Icons.shield), text: loc.translate('combatTab')),
            Tab(icon: const Icon(Icons.explore), text: loc.translate('explorationTab')),
          ],
        ),
      ),
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.space) {
              if (isExplorationTab) {
                if (party.isNotEmpty) {
                  _nextExplorationTurn();
                  return KeyEventResult.handled;
                }
              } else if (_combatants.isNotEmpty) {
                _nextTurn();
                return KeyEventResult.handled;
              }
            } else if (event.logicalKey == LogicalKeyboardKey.keyR) {
              if (!isExplorationTab && _combatants.isNotEmpty) {
                _rollAllInitiatives();
                return KeyEventResult.handled;
              }
            } else if (event.logicalKey == LogicalKeyboardKey.keyN) {
              _openAddCombatantDialog(allowMonsters: !isExplorationTab);
              return KeyEventResult.handled;
            } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                event.logicalKey == LogicalKeyboardKey.backspace) {
              if (isExplorationTab) {
                if (party.isNotEmpty && !(_explorationTurn == 1 && _explorationIndex == 0)) {
                  _previousExplorationTurn();
                  return KeyEventResult.handled;
                }
              } else if (_combatants.isNotEmpty && !(_currentRound == 1 && _currentRoundIndex == 0)) {
                _previousTurn();
                return KeyEventResult.handled;
              }
            }
          }
          return KeyEventResult.ignored;
        },
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(
                      bottom: BorderSide(color: AppTheme.primaryGold.withAlpha(80)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.hourglass_bottom, size: 18, color: AppTheme.primaryGold),
                          const SizedBox(width: 6),
                          Text(
                            '${loc.translate('totalTimeLabel')}: ${CombatProvider.formatTotalTimeSeconds(_totalSeconds, isEnglish: isEnglish)}',
                            style: GoogleFonts.cinzel(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryGold,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.timer_off_outlined, size: 18, color: Colors.grey),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            constraints: const BoxConstraints(),
                            tooltip: loc.translate('resetTotalTimeTitle'),
                            onPressed: _totalSeconds == 0 ? null : _resetTotalTimeCounter,
                          ),
                        ],
                      ),
                      Flexible(
                        child: Text(
                          timeScaleText,
                          style: GoogleFonts.inter(fontSize: 11, color: Colors.grey[400]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildCombatTab(loc),
                      _buildExplorationTab(loc),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'prevTurnBtn',
            onPressed: isExplorationTab
                ? ((party.isEmpty || (_explorationTurn == 1 && _explorationIndex == 0))
                    ? null
                    : _previousExplorationTurn)
                : ((_combatants.isEmpty || (_currentRound == 1 && _currentRoundIndex == 0))
                    ? null
                    : _previousTurn),
            tooltip: loc.translate('previousTurn'),
            backgroundColor: Colors.grey[800],
            foregroundColor: AppTheme.primaryGold,
            child: const Icon(Icons.skip_previous),
          ),
          const SizedBox(width: 8),
          FloatingActionButton.extended(
            heroTag: 'nextTurnBtn',
            onPressed: isExplorationTab
                ? (party.isEmpty ? null : _nextExplorationTurn)
                : (_combatants.isEmpty ? null : _nextTurn),
            icon: const Icon(Icons.skip_next),
            label: Text(
              isExplorationTab ? loc.translate('nextExploration') : loc.translate('nextTurn'),
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            backgroundColor: AppTheme.primaryGold,
            foregroundColor: Colors.black,
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            heroTag: 'addCombatantBtn',
            onPressed: () => _openAddCombatantDialog(allowMonsters: !isExplorationTab),
            backgroundColor: AppTheme.primaryGold,
            foregroundColor: Colors.black,
            child: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}