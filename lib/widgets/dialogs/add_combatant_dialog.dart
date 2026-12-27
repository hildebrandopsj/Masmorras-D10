// lib/widgets/dialogs/add_combatant_dialog.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../../models/combatant.dart';
import '../../models/faction.dart';
import '../../theme/app_theme.dart';
import '../../utils/hp_dice_parser.dart';

class AddCombatantDialog extends StatefulWidget {
  final bool allowMonsters;
  final bool autoRollOnAdd;
  final Function(Combatant combatant, bool autoRoll) onAddSingle;
  final Function({
    required String baseName,
    required int count,
    required int weaponSpeed,
    required Faction faction,
    int? hp,
    String? hpExpression,
    int? ac,
    int? morale,
  }) onAddBatch;

  const AddCombatantDialog({
    super.key,
    this.allowMonsters = true,
    this.autoRollOnAdd = false,
    required this.onAddSingle,
    required this.onAddBatch,
  });

  @override
  State<AddCombatantDialog> createState() => _AddCombatantDialogState();
}

class _AddCombatantDialogState extends State<AddCombatantDialog> {
  bool _isBatchMode = false;
  final _nameController = TextEditingController();
  final _weaponSpeedController = TextEditingController(text: '0');
  final _d10RollController = TextEditingController();
  final _hpController = TextEditingController();
  final _acController = TextEditingController();
  final _moraleController = TextEditingController();
  final _marchingOrderController = TextEditingController();
  final _notesController = TextEditingController();
  Faction _selectedFaction = Faction.pj;
  final _batchCountController = TextEditingController(text: '3');

  @override
  void dispose() {
    _nameController.dispose();
    _weaponSpeedController.dispose();
    _d10RollController.dispose();
    _hpController.dispose();
    _acController.dispose();
    _moraleController.dispose();
    _marchingOrderController.dispose();
    _notesController.dispose();
    _batchCountController.dispose();
    super.dispose();
  }

  void _submitSingle() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final faction = (!widget.allowMonsters && _selectedFaction == Faction.monstro)
        ? Faction.pj
        : _selectedFaction;

    final speed = int.tryParse(_weaponSpeedController.text) ?? 0;
    final manualRoll = int.tryParse(_d10RollController.text.trim());
    final shouldAutoRoll = widget.autoRollOnAdd && manualRoll == null;
    final d10 = shouldAutoRoll ? null : manualRoll;
    final hpInput = _hpController.text.trim();
    final hp = HpDiceParser.parseAndRoll(hpInput);
    final isDice = hpInput.toLowerCase().contains('d');
    final ac = int.tryParse(_acController.text);
    final morale = faction == Faction.monstro
        ? int.tryParse(_moraleController.text.trim())
        : null;
    final marchingOrder = faction == Faction.pj
        ? _marchingOrderController.text.trim()
        : '';

    final combatant = Combatant(
      id: '',
      name: name,
      faction: faction,
      weaponSpeed: speed,
      d10Roll: d10,
      hasRolled: !shouldAutoRoll && d10 != null,
      hpCurrent: hp,
      hpMax: hp,
      hpExpression: isDice ? hpInput : null,
      ac: ac,
      morale: morale,
      marchingOrder: marchingOrder.isNotEmpty ? marchingOrder : null,
      notes: faction == Faction.pj ? _notesController.text.trim() : '',
    );

    widget.onAddSingle(combatant, shouldAutoRoll);
    Navigator.of(context).pop();
  }

  void _submitBatch() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final count = int.tryParse(_batchCountController.text) ?? 1;
    final speed = int.tryParse(_weaponSpeedController.text) ?? 0;
    final ac = int.tryParse(_acController.text);
    final morale = _selectedFaction == Faction.monstro
        ? int.tryParse(_moraleController.text.trim())
        : null;
    final hpInput = _hpController.text.trim();

    widget.onAddBatch(
      baseName: name,
      count: count,
      weaponSpeed: speed,
      faction: _selectedFaction,
      hpExpression: hpInput.isNotEmpty ? hpInput : null,
      ac: ac,
      morale: morale,
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _isBatchMode ? loc.translate('batchMonsters') : loc.translate('newCombatant'),
            style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryGold),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.grey),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.allowMonsters) ...[
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(loc.translate('single')),
                      icon: const Icon(Icons.person),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(loc.translate('batch')),
                      icon: const Icon(Icons.groups),
                    ),
                  ],
                  selected: {_isBatchMode},
                  onSelectionChanged: (set) {
                    setState(() {
                      _isBatchMode = set.first;
                      if (_isBatchMode && _selectedFaction == Faction.pj) {
                        _selectedFaction = Faction.monstro;
                      }
                    });
                  },
                ),
                const SizedBox(height: 16),
              ],
              Text(
                loc.translate('faction'),
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[300]),
              ),
              const SizedBox(height: 6),
              Row(
                children: Faction.values
                    .where((f) => widget.allowMonsters || f != Faction.monstro)
                    .map((f) {
                  final isSelected = _selectedFaction == f;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.0),
                      child: ChoiceChip(
                        label: Text(f.shortName(context)),
                        selected: isSelected,
                        selectedColor: f.color,
                        labelStyle: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.black : Colors.white,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedFaction = f;
                            });
                          }
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: _isBatchMode ? loc.translate('baseMonsterName') : loc.translate('name'),
                  prefixIcon: const Icon(Icons.badge, color: AppTheme.primaryGold),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (_isBatchMode) ...[
                TextField(
                  controller: _batchCountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: loc.translate('quantity'),
                    prefixIcon: const Icon(Icons.format_list_numbered, color: AppTheme.primaryGold),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _weaponSpeedController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: loc.translate('action'),
                  helperText: loc.translate('weaponSpeedHelper'),
                  prefixIcon: const Icon(Icons.speed, color: AppTheme.primaryGold),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (!_isBatchMode && !widget.autoRollOnAdd) ...[
                TextField(
                  controller: _d10RollController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: loc.translate('rollResult'),
                    prefixIcon: const Icon(Icons.casino, color: AppTheme.primaryGold),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _acController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: loc.translate('ac'),
                  prefixIcon: const Icon(Icons.shield_outlined, color: Colors.blueAccent),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _hpController,
                decoration: InputDecoration(
                  labelText: loc.translate('maxHp'),
                  helperText: loc.translate('maxHpHelper'),
                  prefixIcon: const Icon(Icons.casino_outlined, color: Colors.redAccent),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_selectedFaction == Faction.monstro) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _moraleController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: loc.translate('morale'),
                    helperText: loc.translate('moraleHelper'),
                    prefixIcon: const Icon(Icons.flag, color: AppTheme.primaryGold),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
              if (!_isBatchMode && _selectedFaction == Faction.pj) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _marchingOrderController,
                  decoration: InputDecoration(
                    labelText: loc.translate('marchingOrder'),
                    helperText: loc.translate('marchingOrderHelper'),
                    prefixIcon: const Icon(Icons.directions_walk, color: AppTheme.primaryGold),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  minLines: 2,
                  decoration: InputDecoration(
                    labelText: loc.translate('notes'),
                    hintText: loc.translate('notesHint'),
                    prefixIcon: const Icon(Icons.notes, color: AppTheme.primaryGold),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _isBatchMode ? _submitBatch : _submitSingle,
          child: Text(_isBatchMode ? loc.translate('generateBatch') : loc.translate('add')),
        ),
      ],
    );
  }
}