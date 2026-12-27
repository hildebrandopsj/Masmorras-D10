// lib/widgets/combatant_card.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/app_localizations.dart';
import '../models/combatant.dart';
import '../models/condition.dart';
import '../models/faction.dart';
import '../theme/app_theme.dart';

class CombatantCard extends StatelessWidget {
  final Combatant combatant;
  final int rankIndex;
  final bool isActiveTurn;
  final VoidCallback onRollD10;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddCondition;
  final Function(Condition) onRemoveCondition;
  final Function(int) onHpChange;
  final VoidCallback? onSetInitiative;
  final VoidCallback? onOpenHpDialog;
  final bool hideMonsterHp;
  final bool allowNegativeHp;
  final bool isExplorationMode;

  const CombatantCard({
    super.key,
    required this.combatant,
    required this.rankIndex,
    required this.isActiveTurn,
    required this.onRollD10,
    required this.onEdit,
    required this.onDelete,
    required this.onAddCondition,
    required this.onRemoveCondition,
    required this.onHpChange,
    this.onSetInitiative,
    this.onOpenHpDialog,
    this.hideMonsterHp = false,
    this.allowNegativeHp = true,
    this.isExplorationMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final factionColor = combatant.faction.color;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isActiveTurn ? const Color(0xFF263238) : AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActiveTurn ? AppTheme.primaryGold : factionColor.withAlpha(120),
          width: isActiveTurn ? 2.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          if (isActiveTurn)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: const BoxDecoration(
                color: AppTheme.primaryGold,
                borderRadius: BorderRadius.vertical(top: Radius.circular(9)),
              ),
              child: Text(
                isExplorationMode
                    ? loc.translate('activeExploration')
                    : loc.translate('activeTurn'),
                textAlign: TextAlign.center,
                style: GoogleFonts.cinzel(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.black,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cabeçalho: Posição, Nome, Badge e Menu
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isActiveTurn ? AppTheme.primaryGold : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$rankIndexº',
                        style: GoogleFonts.cinzel(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isActiveTurn ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  combatant.name,
                                  style: GoogleFonts.cinzel(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isActiveTurn ? AppTheme.primaryGold : Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: combatant.faction.badgeBackgroundColor,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  combatant.faction.shortName(context),
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (combatant.ac != null ||
                              (combatant.faction == Faction.pj &&
                                  combatant.marchingOrder != null &&
                                  combatant.marchingOrder!.isNotEmpty))
                            Wrap(
                              spacing: 10,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (combatant.ac != null)
                                  Text(
                                    '${loc.translate('ac')}: ${combatant.ac}',
                                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[400]),
                                  ),
                                if (combatant.faction == Faction.pj &&
                                    combatant.marchingOrder != null &&
                                    combatant.marchingOrder!.isNotEmpty)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.directions_walk, size: 13, color: AppTheme.primaryGold),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${loc.translate('marchingOrder')}: ${combatant.marchingOrder}',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.primaryGold,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    if (!isExplorationMode && onSetInitiative != null)
                      IconButton(
                        icon: const Icon(Icons.edit_note, color: AppTheme.primaryGold),
                        tooltip: loc.translate('enterInitiative'),
                        onPressed: onSetInitiative,
                      ),
                    if (!isExplorationMode)
                      IconButton(
                        icon: Icon(
                          combatant.hasRolled ? Icons.casino_outlined : Icons.casino,
                          color: combatant.hasRolled ? AppTheme.primaryGold : Colors.grey[400],
                        ),
                        tooltip: loc.translate('rollResult'),
                        onPressed: onRollD10,
                      ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.grey),
                      onSelected: (value) {
                        if (value == 'edit') onEdit();
                        if (value == 'set_initiative' && onSetInitiative != null) onSetInitiative!();
                        if (value == 'hp_dialog' && onOpenHpDialog != null) onOpenHpDialog!();
                        if (value == 'condition') onAddCondition();
                        if (value == 'delete') onDelete();
                      },
                      itemBuilder: (context) => [
                        if (!isExplorationMode && onSetInitiative != null)
                          PopupMenuItem(
                            value: 'set_initiative',
                            child: Row(
                              children: [
                                const Icon(Icons.edit_note, size: 18, color: Colors.amber),
                                const SizedBox(width: 8),
                                Expanded(child: Text(loc.translate('enterInitiative'))),
                              ],
                            ),
                          ),
                        if (combatant.hpMax != null && onOpenHpDialog != null)
                          PopupMenuItem(
                            value: 'hp_dialog',
                            child: Row(
                              children: [
                                const Icon(Icons.health_and_safety, size: 18, color: Colors.greenAccent),
                                const SizedBox(width: 8),
                                Expanded(child: Text(loc.translate('damageOrHeal'))),
                              ],
                            ),
                          ),
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              const Icon(Icons.edit, size: 18, color: Colors.blue),
                              const SizedBox(width: 8),
                              Expanded(child: Text(loc.translate('editCombatant'))),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'condition',
                          child: Row(
                            children: [
                              const Icon(Icons.add_reaction, size: 18, color: Colors.amber),
                              const SizedBox(width: 8),
                              Expanded(child: Text(loc.translate('addCondition'))),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(Icons.delete, size: 18, color: Colors.red),
                              const SizedBox(width: 8),
                              Expanded(child: Text(loc.translate('delete'), style: const TextStyle(color: Colors.red))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (!isExplorationMode) ...[
                  const SizedBox(height: 10),

                  // Exibição do Cálculo da Iniciativa (Clicável para digitar iniciativa manual)
                  InkWell(
                    onTap: onSetInitiative,
                    borderRadius: BorderRadius.circular(8),
                    child: Tooltip(
                      message: loc.translate('enterInitiative'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: factionColor.withAlpha(60)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      loc.translate('dieD10'),
                                      style: GoogleFonts.inter(fontSize: 10, color: Colors.grey[400]),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.touch_app, size: 10, color: Colors.grey),
                                  ],
                                ),
                                Text(
                                  combatant.hasRolled ? '${combatant.d10Roll}' : '---',
                                  style: GoogleFonts.cinzel(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: combatant.hasRolled ? AppTheme.primaryGold : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            Text('+', style: GoogleFonts.cinzel(fontSize: 16, color: Colors.grey)),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  loc.translate('action'),
                                  style: GoogleFonts.inter(fontSize: 10, color: Colors.grey[400]),
                                ),
                                Text(
                                  '${combatant.weaponSpeed}',
                                  style: GoogleFonts.cinzel(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            Text('=', style: GoogleFonts.cinzel(fontSize: 16, color: Colors.grey)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: combatant.hasRolled ? factionColor.withAlpha(200) : Colors.grey[800],
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    loc.translate('total'),
                                    style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                  Text(
                                    combatant.hasRolled ? '${combatant.totalInitiative}' : '?',
                                    style: GoogleFonts.cinzel(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],

                // Seção de HP (Pontos de Vida)
                if (combatant.hpMax != null) ...[
                  const SizedBox(height: 10),
                  if (hideMonsterHp && combatant.faction == Faction.monstro) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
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
                        if (onOpenHpDialog != null)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.surfaceLight,
                              foregroundColor: AppTheme.primaryGold,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              side: const BorderSide(color: AppTheme.primaryGold, width: 0.8),
                            ),
                            icon: const Icon(Icons.health_and_safety, size: 16, color: AppTheme.primaryGold),
                            label: Text(
                              loc.translate('damageOrHeal'),
                              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            onPressed: onOpenHpDialog,
                          ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      children: [
                        InkWell(
                          onTap: onOpenHpDialog,
                          borderRadius: BorderRadius.circular(4),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.favorite, size: 16, color: Colors.redAccent),
                                const SizedBox(width: 4),
                                Text(
                                  '${loc.translate('hp')}: ${combatant.hpCurrent ?? 0} / ${combatant.hpMax}',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: (combatant.hpCurrent ?? 0) <= 0 ? Colors.redAccent : null,
                                  ),
                                ),
                                if (onOpenHpDialog != null) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.edit, size: 12, color: Colors.grey),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (onOpenHpDialog != null) ...[
                          IconButton(
                            icon: const Icon(Icons.health_and_safety, size: 20, color: AppTheme.primaryGold),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: loc.translate('damageOrHeal'),
                            onPressed: onOpenHpDialog,
                          ),
                          const SizedBox(width: 8),
                        ],
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, size: 20, color: Colors.redAccent),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: '-1',
                          onPressed: () {
                            final current = combatant.hpCurrent ?? 0;
                            final minHp = (combatant.faction == Faction.monstro || !allowNegativeHp) ? 0 : -10;
                            if (current > minHp) {
                              onHpChange(-1);
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, size: 20, color: Colors.greenAccent),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: '+1',
                          onPressed: () {
                            final current = combatant.hpCurrent ?? 0;
                            final max = combatant.hpMax ?? current;
                            if (current < max) {
                              onHpChange(1);
                            }
                          },
                        ),
                      ],
                    ),
                    Builder(
                      builder: (context) {
                        final safeMaxHp = (combatant.hpMax ?? 0) > 0 ? combatant.hpMax! : 1;
                        final hpRatio = ((combatant.hpCurrent ?? 0) / safeMaxHp).clamp(0.0, 1.0);
                        final barColor = hpRatio < 0.3
                            ? Colors.red
                            : hpRatio < 0.6
                                ? Colors.orange
                                : Colors.green;
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: hpRatio,
                            backgroundColor: Colors.red[900]?.withAlpha(100),
                            valueColor: AlwaysStoppedAnimation<Color>(barColor),
                            minHeight: 6,
                          ),
                        );
                      },
                    ),
                  ],
                ],

                // Chips de Condições / Status Ativos
                if (combatant.conditions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: combatant.conditions.map((cond) {
                      final unitSuffix = cond.decrementType == DecrementType.perTurn ? 't' : 'r';
                      return Chip(
                        backgroundColor: cond.color.withAlpha(160),
                        side: BorderSide(color: cond.color),
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '${cond.name} (${cond.durationRounds >= 99 ? "∞" : "${cond.durationRounds}$unitSuffix"})',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        onDeleted: () => onRemoveCondition(cond),
                        deleteIcon: const Icon(Icons.close, size: 14, color: Colors.white70),
                      );
                    }).toList(),
                  ),
                ],

                // Notas individuais do PJ (visíveis na aba de Exploração)
                if (isExplorationMode &&
                    combatant.faction == Faction.pj &&
                    combatant.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.primaryGold.withAlpha(70)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.notes, size: 14, color: AppTheme.primaryGold),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            combatant.notes,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.grey[300],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}