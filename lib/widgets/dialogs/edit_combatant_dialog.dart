// lib/widgets/dialogs/edit_combatant_dialog.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../../models/combatant.dart';
import '../../models/faction.dart';
import '../../theme/app_theme.dart';
import '../../utils/hp_dice_parser.dart';

class EditCombatantDialog extends StatefulWidget {
  final Combatant combatant;
  final Function(Combatant updated) onSave;

  const EditCombatantDialog({
    super.key,
    required this.combatant,
    required this.onSave,
  });

  @override
  State<EditCombatantDialog> createState() => _EditCombatantDialogState();
}

class _EditCombatantDialogState extends State<EditCombatantDialog> {
  late TextEditingController _nameController;
  late TextEditingController _speedController;
  late TextEditingController _d10RollController;
  late TextEditingController _hpCurrentController;
  late TextEditingController _hpMaxController;
  late TextEditingController _acController;
  late TextEditingController _moraleController;
  late TextEditingController _marchingOrderController;
  late TextEditingController _notesController;
  late Faction _selectedFaction;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.combatant.name);
    _speedController = TextEditingController(text: widget.combatant.weaponSpeed.toString());
    _d10RollController = TextEditingController(text: widget.combatant.d10Roll?.toString() ?? '');
    _hpCurrentController = TextEditingController(text: widget.combatant.hpCurrent?.toString() ?? '');
    _hpMaxController = TextEditingController(text: widget.combatant.hpMax?.toString() ?? '');
    _acController = TextEditingController(text: widget.combatant.ac?.toString() ?? '');
    _moraleController = TextEditingController(text: widget.combatant.morale?.toString() ?? '');
    _marchingOrderController = TextEditingController(text: widget.combatant.marchingOrder ?? '');
    _notesController = TextEditingController(text: widget.combatant.notes);
    _selectedFaction = widget.combatant.faction;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _speedController.dispose();
    _d10RollController.dispose();
    _hpCurrentController.dispose();
    _hpMaxController.dispose();
    _acController.dispose();
    _moraleController.dispose();
    _marchingOrderController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final d10Input = int.tryParse(_d10RollController.text.trim());
    final hpMaxRaw = _hpMaxController.text.trim();
    int? parsedHpMax = int.tryParse(hpMaxRaw);
    String? hpExpr = widget.combatant.hpExpression;

    if (hpMaxRaw.toLowerCase().contains('d')) {
      final rolled = HpDiceParser.parseAndRoll(hpMaxRaw);
      if (rolled != null) {
        parsedHpMax = rolled;
        hpExpr = hpMaxRaw;
      }
    }

    final hpCurrentRaw = _hpCurrentController.text.trim();
    final parsedHpCurrent = int.tryParse(hpCurrentRaw) ?? (hpCurrentRaw.isEmpty ? parsedHpMax : null);

    final moraleVal = _selectedFaction == Faction.monstro
        ? int.tryParse(_moraleController.text.trim())
        : null;

    final marchingOrderInput = _selectedFaction == Faction.pj
        ? _marchingOrderController.text.trim()
        : '';

    final updated = widget.combatant.copyWith(
      name: name,
      weaponSpeed: int.tryParse(_speedController.text) ?? widget.combatant.weaponSpeed,
      d10Roll: d10Input,
      hasRolled: d10Input != null,
      faction: _selectedFaction,
      hpCurrent: parsedHpCurrent,
      hpMax: parsedHpMax,
      hpExpression: hpExpr,
      ac: int.tryParse(_acController.text),
      morale: moraleVal,
      clearMorale: _selectedFaction != Faction.monstro || moraleVal == null,
      marchingOrder: marchingOrderInput.isNotEmpty ? marchingOrderInput : null,
      clearMarchingOrder: _selectedFaction != Faction.pj || marchingOrderInput.isEmpty,
      notes: _selectedFaction == Faction.pj ? _notesController.text.trim() : widget.combatant.notes,
    );

    widget.onSave(updated);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(
        loc.translate('editCombatant'),
        style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: loc.translate('name'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _speedController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: loc.translate('action'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _d10RollController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: loc.translate('diceValue'),
                      hintText: 'ex: 7',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _hpCurrentController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: loc.translate('hpCurrent'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _hpMaxController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: loc.translate('maxHp'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _acController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: loc.translate('ac'),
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
            if (_selectedFaction == Faction.pj) ...[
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(loc.translate('save')),
        ),
      ],
    );
  }
}