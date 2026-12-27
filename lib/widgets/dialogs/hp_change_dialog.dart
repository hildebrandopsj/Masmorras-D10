import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';

class HpChangeDialog extends StatefulWidget {
  final String combatantName;
  final int currentHp;
  final int maxHp;
  final bool hideHp;
  final bool allowNegativeHp;
  final Function(int amount) onApplyDamage;
  final Function(int amount) onApplyHeal;

  const HpChangeDialog({
    super.key,
    required this.combatantName,
    required this.currentHp,
    required this.maxHp,
    this.hideHp = false,
    this.allowNegativeHp = false,
    required this.onApplyDamage,
    required this.onApplyHeal,
  });

  @override
  State<HpChangeDialog> createState() => _HpChangeDialogState();
}

class _HpChangeDialogState extends State<HpChangeDialog> {
  final TextEditingController _amountController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int get _parsedAmount => int.tryParse(_amountController.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final amount = _parsedAmount;

    final minHp = widget.allowNegativeHp ? -10 : 0;
    final damageResult = max(minHp, widget.currentHp - amount);
    final healResult = min(widget.maxHp, widget.currentHp + amount);

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.health_and_safety, color: AppTheme.primaryGold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              loc.translate('damageOrHeal'),
              style: GoogleFonts.cinzel(
                color: AppTheme.primaryGold,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Identificação do combatente e vida atual
            Text(
              widget.combatantName,
              style: GoogleFonts.cinzel(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            if (widget.hideHp) ...[
              Row(
                children: [
                  const Icon(Icons.visibility_off, size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    '${loc.translate('hp')}: ${loc.translate('hidden')}',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.grey[400],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  const Icon(Icons.favorite, size: 16, color: Colors.redAccent),
                  const SizedBox(width: 6),
                  Text(
                    '${loc.translate('hp')}: ${widget.currentHp} / ${widget.maxHp}',
                    style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[300]),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (widget.currentHp / (widget.maxHp > 0 ? widget.maxHp : 1)).clamp(0.0, 1.0),
                  backgroundColor: Colors.red[900]?.withAlpha(100),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    (widget.currentHp / (widget.maxHp > 0 ? widget.maxHp : 1)) < 0.3
                        ? Colors.red
                        : (widget.currentHp / (widget.maxHp > 0 ? widget.maxHp : 1)) < 0.6
                            ? Colors.orange
                            : Colors.green,
                  ),
                  minHeight: 8,
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Campo de digitação de dano ou cura
            TextField(
              controller: _amountController,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: loc.translate('amount'),
                hintText: 'Ex: 12',
                helperText: loc.translate('damageHealHelper'),
                prefixIcon: const Icon(Icons.edit, color: AppTheme.primaryGold),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),

            // Pré-visualização dinâmica
            if (amount > 0)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[800]!),
                ),
                child: widget.hideHp
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.heart_broken, size: 16, color: Colors.redAccent),
                              const SizedBox(width: 6),
                              Text(
                                '${loc.translate('damage')}: -$amount',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                          Container(height: 24, width: 1, color: Colors.grey[700]),
                          Row(
                            children: [
                              const Icon(Icons.healing, size: 16, color: Colors.greenAccent),
                              const SizedBox(width: 6),
                              Text(
                                '${loc.translate('heal')}: +$amount',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.greenAccent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text(
                                loc.translate('afterDamage'),
                                style: GoogleFonts.inter(fontSize: 11, color: Colors.redAccent),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$damageResult / ${widget.maxHp}',
                                style: GoogleFonts.cinzel(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                          Container(height: 28, width: 1, color: Colors.grey[700]),
                          Column(
                            children: [
                              Text(
                                loc.translate('afterHeal'),
                                style: GoogleFonts.inter(fontSize: 11, color: Colors.greenAccent),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$healResult / ${widget.maxHp}',
                                style: GoogleFonts.cinzel(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.greenAccent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
        ),
        Wrap(
          spacing: 8,
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[800],
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.heart_broken, size: 18),
              label: Text(
                amount > 0 ? '${loc.translate('damage')} (-$amount)' : loc.translate('damage'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: amount > 0
                  ? () {
                      Navigator.of(context).pop();
                      widget.onApplyDamage(amount);
                    }
                  : null,
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[800],
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.healing, size: 18),
              label: Text(
                amount > 0 ? '${loc.translate('heal')} (+$amount)' : loc.translate('heal'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: amount > 0
                  ? () {
                      Navigator.of(context).pop();
                      widget.onApplyHeal(amount);
                    }
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
