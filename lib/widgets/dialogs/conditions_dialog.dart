// lib/views/widgets/dialogs/conditions_dialog.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../l10n/app_localizations.dart';
import '../../../models/condition.dart';
import '../../../theme/app_theme.dart';

class ConditionsDialog extends StatefulWidget {
  final Function(Condition condition) onAddCondition;

  const ConditionsDialog({
    super.key,
    required this.onAddCondition,
  });

  @override
  State<ConditionsDialog> createState() => _ConditionsDialogState();
}

class _ConditionsDialogState extends State<ConditionsDialog> {
  final _customNameController = TextEditingController();
  final _durationController = TextEditingController(text: '3');
  DecrementType _selectedDecrementType = DecrementType.perTurn;

  @override
  void dispose() {
    _customNameController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _addCustomCondition() {
    final name = _customNameController.text.trim();
    if (name.isEmpty) return;

    final rounds = int.tryParse(_durationController.text) ?? 1;
    final condition = Condition(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      durationRounds: rounds,
      colorValue: 0xFFFF9800,
      decrementType: _selectedDecrementType,
    );

    widget.onAddCondition(condition);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(
        loc.translate('addCondition'),
        style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 350,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _customNameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: loc.translate('conditionName'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: loc.translate('durationRounds'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                loc.translate('decrementType'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(height: 6),
              SegmentedButton<DecrementType>(
                segments: [
                  ButtonSegment<DecrementType>(
                    value: DecrementType.perTurn,
                    label: Text(loc.translate('perTurn')),
                  ),
                  ButtonSegment<DecrementType>(
                    value: DecrementType.perRound,
                    label: Text(loc.translate('perRound')),
                  ),
                ],
                selected: {_selectedDecrementType},
                onSelectionChanged: (set) {
                  setState(() {
                    _selectedDecrementType = set.first;
                  });
                },
              ),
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
          onPressed: _addCustomCondition,
          child: Text(loc.translate('add')),
        ),
      ],
    );
  }
}