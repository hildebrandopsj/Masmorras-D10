// lib/views/settings_dialog.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/app_localizations.dart';
import '../models/dice_type.dart';
import '../models/sort_order.dart';
import '../providers/combat_provider.dart';
import '../theme/app_theme.dart';

class SettingsDialog extends StatefulWidget {
  final SortOrder currentSortOrder;
  final DiceType currentDiceType;
  final int currentMoraleDiceCount;
  final DiceType currentMoraleDiceType;
  final int currentRoundsPerTurn;
  final int currentRoundDurationSeconds;
  final int currentExplorationTurnDurationSeconds;
  final bool hideMonsterHp;
  final bool allowNegativeHp;
  final bool removeDeadMonsters;
  final bool removeDeadCharacters;
  final bool autoRollOnAdd;
  final Function(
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
  ) onSave;

  const SettingsDialog({
    super.key,
    required this.currentSortOrder,
    required this.currentDiceType,
    this.currentMoraleDiceCount = 2,
    this.currentMoraleDiceType = DiceType.d10,
    required this.currentRoundsPerTurn,
    this.currentRoundDurationSeconds = 60,
    this.currentExplorationTurnDurationSeconds = 600,
    required this.hideMonsterHp,
    required this.allowNegativeHp,
    this.removeDeadMonsters = false,
    this.removeDeadCharacters = false,
    this.autoRollOnAdd = false,
    required this.onSave,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late SortOrder _selectedOrder;
  late DiceType _selectedDice;
  late TextEditingController _moraleDiceCountController;
  late DiceType _selectedMoraleDice;
  late TextEditingController _roundsController;
  late TextEditingController _durationController;
  late bool _durationInMinutes;
  late TextEditingController _explorationDurationController;
  late bool _explorationDurationInMinutes;
  late bool _hideMonsterHp;
  late bool _allowNegativeHp;
  late bool _removeDeadMonsters;
  late bool _removeDeadCharacters;
  late bool _autoRollOnAdd;

  @override
  void initState() {
    super.initState();
    _selectedOrder = widget.currentSortOrder;
    _selectedDice = widget.currentDiceType;
    _moraleDiceCountController = TextEditingController(
      text: widget.currentMoraleDiceCount > 0
          ? widget.currentMoraleDiceCount.toString()
          : '2',
    );
    _selectedMoraleDice = widget.currentMoraleDiceType;
    _roundsController = TextEditingController(
      text: widget.currentRoundsPerTurn > 0 ? widget.currentRoundsPerTurn.toString() : '10',
    );
    final sec = widget.currentRoundDurationSeconds > 0 ? widget.currentRoundDurationSeconds : 60;
    _durationInMinutes = sec % 60 == 0;
    _durationController = TextEditingController(
      text: (_durationInMinutes ? (sec ~/ 60) : sec).toString(),
    );
    final expSec = widget.currentExplorationTurnDurationSeconds > 0
        ? widget.currentExplorationTurnDurationSeconds
        : 600;
    _explorationDurationInMinutes = expSec % 60 == 0;
    _explorationDurationController = TextEditingController(
      text: (_explorationDurationInMinutes ? (expSec ~/ 60) : expSec).toString(),
    );
    _hideMonsterHp = widget.hideMonsterHp;
    _allowNegativeHp = widget.allowNegativeHp;
    _removeDeadMonsters = widget.removeDeadMonsters;
    _removeDeadCharacters = widget.removeDeadCharacters;
    _autoRollOnAdd = widget.autoRollOnAdd;
  }

  @override
  void dispose() {
    _moraleDiceCountController.dispose();
    _roundsController.dispose();
    _durationController.dispose();
    _explorationDurationController.dispose();
    super.dispose();
  }

  int get _computedRoundSeconds {
    final raw = int.tryParse(_durationController.text.trim()) ?? 1;
    final safe = raw > 0 ? raw : 1;
    return _durationInMinutes ? safe * 60 : safe;
  }

  int get _computedCombatTurnSeconds {
    final rawRounds = int.tryParse(_roundsController.text.trim()) ?? 10;
    final safeRounds = rawRounds > 0 ? rawRounds : 10;
    return safeRounds * _computedRoundSeconds;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final isEnglish = loc.locale.languageCode == 'en';
    final combatTurnFormatted = CombatProvider.formatTotalTimeSeconds(
      _computedCombatTurnSeconds,
      isEnglish: isEnglish,
    );

    return AlertDialog(
      title: Text(
        loc.translate('settings'),
        style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.translate('initiativeOrder'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            RadioGroup<SortOrder>(
              groupValue: _selectedOrder,
              onChanged: (val) {
                if (val != null) setState(() => _selectedOrder = val);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: SortOrder.values.map((order) {
                  return RadioListTile<SortOrder>(
                    title: Text(order.displayName(context)),
                    value: order,
                    activeColor: AppTheme.primaryGold,
                    contentPadding: EdgeInsets.zero,
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 24),
            Text(
              loc.translate('initiativeDice'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DiceType.values.map((dice) {
                final isSelected = _selectedDice == dice;
                return ChoiceChip(
                  label: Text(dice.displayName),
                  selected: isSelected,
                  selectedColor: AppTheme.primaryGold,
                  labelStyle: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.black : Colors.white,
                  ),
                  onSelected: (selected) {
                    if (selected) setState(() => _selectedDice = dice);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: Text(loc.translate('rollAuto')),
              subtitle: Text(
                loc.translate('saveOnGenerate'),
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[400]),
              ),
              value: _autoRollOnAdd,
              activeThumbColor: AppTheme.primaryGold,
              contentPadding: EdgeInsets.zero,
              onChanged: (val) => setState(() => _autoRollOnAdd = val),
            ),
            const Divider(height: 24),
            Text(
              loc.translate('moraleDice'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 120,
                  child: TextField(
                    key: const Key('moraleDiceCountField'),
                    controller: _moraleDiceCountController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: loc.translate('moraleDiceCount'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${(int.tryParse(_moraleDiceCountController.text.trim()) ?? 2).clamp(1, 20)}${_selectedMoraleDice.displayName}',
                  style: GoogleFonts.cinzel(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryGold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DiceType.values.map((dice) {
                final isSelected = _selectedMoraleDice == dice;
                return ChoiceChip(
                  label: Text(dice.displayName),
                  selected: isSelected,
                  selectedColor: AppTheme.primaryGold,
                  labelStyle: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.black : Colors.white,
                  ),
                  onSelected: (selected) {
                    if (selected) setState(() => _selectedMoraleDice = dice);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
            Text(
              loc.translate('moraleDiceHelper'),
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[400]),
            ),
            const Divider(height: 24),
            Text(
              loc.translate('roundsPerTurn'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('roundsPerTurnField'),
              controller: _roundsController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                helperText: loc.translate('roundsPerTurnHelper'),
                prefixIcon: const Icon(Icons.timer, color: AppTheme.primaryGold),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              loc.translate('roundDuration'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('roundDurationField'),
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      helperText: loc.translate('roundDurationHelper'),
                      prefixIcon: const Icon(Icons.schedule, color: AppTheme.primaryGold),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SegmentedButton<bool>(
                  key: const Key('roundDurationUnitSegmented'),
                  segments: [
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(loc.translate('secondsShort')),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(loc.translate('minutesShort')),
                    ),
                  ],
                  selected: {_durationInMinutes},
                  onSelectionChanged: (set) {
                    setState(() {
                      _durationInMinutes = set.first;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${loc.translate('combatTurnTotalLabel')}: $combatTurnFormatted',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryGold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              loc.translate('explorationTurnDuration'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('explorationDurationField'),
                    controller: _explorationDurationController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      helperText: loc.translate('explorationTurnDurationHelper'),
                      prefixIcon: const Icon(Icons.explore, color: AppTheme.primaryGold),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SegmentedButton<bool>(
                  key: const Key('explorationDurationUnitSegmented'),
                  segments: [
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(loc.translate('secondsShort')),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(loc.translate('minutesShort')),
                    ),
                  ],
                  selected: {_explorationDurationInMinutes},
                  onSelectionChanged: (set) {
                    setState(() {
                      _explorationDurationInMinutes = set.first;
                    });
                  },
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              loc.translate('characterDeathThreshold'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment<bool>(
                  value: false,
                  label: Text(loc.translate('deathAtZero')),
                  icon: const Icon(Icons.heart_broken),
                ),
                ButtonSegment<bool>(
                  value: true,
                  label: Text(loc.translate('deathAtMinusTen')),
                  icon: const Icon(Icons.personal_injury),
                ),
              ],
              selected: {_allowNegativeHp},
              onSelectionChanged: (set) {
                setState(() {
                  _allowNegativeHp = set.first;
                });
              },
            ),
            const SizedBox(height: 6),
            Text(
              _allowNegativeHp
                  ? loc.translate('deathAtMinusTenHelper')
                  : loc.translate('deathAtZeroHelper'),
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[400]),
            ),
            const Divider(height: 24),
            Text(
              loc.translate('monsterOnDeath'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment<bool>(
                  value: true,
                  label: Text(loc.translate('removeFromList')),
                  icon: const Icon(Icons.delete_outline),
                ),
                ButtonSegment<bool>(
                  value: false,
                  label: Text(loc.translate('markAsDead')),
                  icon: const Icon(Icons.dangerous_outlined),
                ),
              ],
              selected: {_removeDeadMonsters},
              onSelectionChanged: (set) {
                setState(() {
                  _removeDeadMonsters = set.first;
                });
              },
            ),
            const SizedBox(height: 16),
            Text(
              loc.translate('characterOnDeath'),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment<bool>(
                  value: true,
                  label: Text(loc.translate('removeFromList')),
                  icon: const Icon(Icons.delete_outline),
                ),
                ButtonSegment<bool>(
                  value: false,
                  label: Text(loc.translate('markAsDead')),
                  icon: const Icon(Icons.dangerous_outlined),
                ),
              ],
              selected: {_removeDeadCharacters},
              onSelectionChanged: (set) {
                setState(() {
                  _removeDeadCharacters = set.first;
                });
              },
            ),
            const Divider(height: 24),
            SwitchListTile(
              title: Text(loc.translate('hideMonsterHp')),
              subtitle: Text(
                loc.translate('hideMonsterHpHelper'),
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[400]),
              ),
              value: _hideMonsterHp,
              activeThumbColor: AppTheme.primaryGold,
              contentPadding: EdgeInsets.zero,
              onChanged: (val) => setState(() => _hideMonsterHp = val),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: () {
            final rawMoraleCount = int.tryParse(_moraleDiceCountController.text.trim()) ?? 2;
            final safeMoraleCount = rawMoraleCount.clamp(1, 20);
            final rounds = int.tryParse(_roundsController.text.trim()) ?? 10;
            final rawDuration = int.tryParse(_durationController.text.trim()) ?? 1;
            final safeDuration = rawDuration > 0 ? rawDuration : 1;
            final durationSeconds = _durationInMinutes ? safeDuration * 60 : safeDuration;

            final rawExpDuration = int.tryParse(_explorationDurationController.text.trim()) ?? 10;
            final safeExpDuration = rawExpDuration > 0 ? rawExpDuration : 10;
            final expDurationSeconds = _explorationDurationInMinutes ? safeExpDuration * 60 : safeExpDuration;

            widget.onSave(
              _selectedOrder,
              _selectedDice,
              safeMoraleCount,
              _selectedMoraleDice,
              rounds > 0 ? rounds : 10,
              durationSeconds,
              expDurationSeconds,
              _hideMonsterHp,
              _allowNegativeHp,
              _removeDeadMonsters,
              _removeDeadCharacters,
              _autoRollOnAdd,
            );
            Navigator.of(context).pop();
          },
          child: Text(loc.translate('save')),
        ),
      ],
    );
  }
}