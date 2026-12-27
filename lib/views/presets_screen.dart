import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../controllers/encounter_manager.dart';
import '../l10n/app_localizations.dart';
import '../models/combatant.dart';
import '../models/encounter_preset.dart';
import '../models/faction.dart';
import '../theme/app_theme.dart';

class PresetsScreen extends StatefulWidget {
  final EncounterManager encounterManager;
  final List<Combatant> currentCombatants; // Lista dos combatentes ativos na mesa
  final bool allowEncounters;

  const PresetsScreen({
    super.key,
    required this.encounterManager,
    this.currentCombatants = const [],
    this.allowEncounters = true,
  });

  @override
  State<PresetsScreen> createState() => _PresetsScreenState();
}

class _PresetsScreenState extends State<PresetsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.allowEncounters ? 2 : 1, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Salva rapidamente combatentes filtrados da mesa atual (PJs ou Monstros/PdMs)
  void _saveFromCurrentTable(PresetType type) {
    final loc = AppLocalizations.of(context);
    final isGroup = type == PresetType.group;

    // Filtra os combatentes de acordo com o tipo do preset
    final filteredCombatants = widget.currentCombatants.where((c) {
      return isGroup ? c.faction == Faction.pj : c.faction != Faction.pj;
    }).toList();

    if (filteredCombatants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isGroup
                ? loc.translate('noPjsToSave')
                : loc.translate('noMonstersToSave'),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isGroup ? loc.translate('savePjsAsGroup') : loc.translate('saveMonstersAsEncounter'),
          style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${filteredCombatants.length} ${loc.translate('combatants')}: ${filteredCombatants.map((c) => c.name).join(', ')}',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[400]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: loc.translate('name'),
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
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;

              await widget.encounterManager.saveEncounter(
                '',
                name,
                '',
                filteredCombatants,
                type: type,
              );

              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();

              if (!mounted) return;
              setState(() {});

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(loc.translate('presetSavedSuccess')),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: Text(loc.translate('save')),
          ),
        ],
      ),
    );
  }

  void _openCreatePresetDialog(PresetType defaultType) {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    PresetType selectedType = defaultType;

    showDialog(
      context: context,
      builder: (ctx) {
        final loc = AppLocalizations.of(ctx);
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                loc.translate('newPreset'),
                style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.allowEncounters) ...[
                      SegmentedButton<PresetType>(
                        segments: [
                          ButtonSegment(
                            value: PresetType.group,
                            label: Text(loc.translate('groups')),
                            icon: const Icon(Icons.groups),
                          ),
                          ButtonSegment(
                            value: PresetType.encounter,
                            label: Text(loc.translate('encounters')),
                            icon: const Icon(Icons.shield),
                          ),
                        ],
                        selected: {selectedType},
                        onSelectionChanged: (set) {
                          setDialogState(() {
                            selectedType = set.first;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: loc.translate('name'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descController,
                      decoration: InputDecoration(
                        labelText: loc.translate('description'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;

                    await widget.encounterManager.saveEncounter(
                      '',
                      name,
                      descController.text.trim(),
                      [],
                      type: selectedType,
                    );

                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                    if (!mounted) return;
                    setState(() {});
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

  void _confirmUpdatePreset(EncounterPreset preset) {
    final loc = AppLocalizations.of(context);
    final isGroup = preset.type == PresetType.group;

    final candidates = widget.currentCombatants.where((c) {
      return isGroup ? c.faction == Faction.pj : c.faction != Faction.pj;
    }).toList();

    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isGroup
                ? loc.translate('noPjsToUpdate')
                : loc.translate('noMonstersToUpdate'),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          loc.translate('updatePresetTitle'),
          style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              preset.name,
              style: GoogleFonts.cinzel(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              loc.translate('confirmUpdatePresetMessage'),
              style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[300]),
            ),
            const SizedBox(height: 12),
            Text(
              '${candidates.length} ${loc.translate('combatants')}: ${candidates.map((c) => '${c.name} (${c.hpCurrent ?? 0}/${c.hpMax ?? 0} PV)').join(', ')}',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[400]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGold,
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              final updatedCombatants = candidates.map((c) {
                if (c.hpExpression == null || c.hpExpression!.isEmpty) {
                  final existingMatch = preset.combatants.where(
                    (p) => p.name.toLowerCase() == c.name.toLowerCase() ||
                           c.name.toLowerCase().startsWith(p.name.toLowerCase()),
                  ).firstOrNull;
                  if (existingMatch?.hpExpression != null) {
                    return c.copyWith(hpExpression: existingMatch!.hpExpression);
                  }
                }
                return c;
              }).toList();

              final updated = EncounterPreset(
                id: preset.id,
                name: preset.name,
                description: preset.description,
                type: preset.type,
                combatants: updatedCombatants,
              );

              await widget.encounterManager.savePreset(updated);

              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();

              if (!mounted) return;
              setState(() {});

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(loc.translate('presetUpdatedSuccess')),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: Text(loc.translate('update')),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(String id) {
    final loc = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(loc.translate('delete')),
        content: Text(loc.translate('confirmDeletePreset')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(loc.translate('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await widget.encounterManager.deletePreset(id);
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              setState(() {});
            },
            child: Text(loc.translate('delete')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final groupPresets = widget.encounterManager.presets.where((p) => p.type == PresetType.group).toList();
    final encounterPresets = widget.encounterManager.presets.where((p) => p.type == PresetType.encounter).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          loc.translate('managePresets'),
          style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add, color: Colors.blueAccent),
            tooltip: loc.translate('savePjsAsGroup'),
            onPressed: () => _saveFromCurrentTable(PresetType.group),
          ),
          if (widget.allowEncounters)
            IconButton(
              icon: const Icon(Icons.shield_outlined, color: Colors.redAccent),
              tooltip: loc.translate('saveMonstersAsEncounter'),
              onPressed: () => _saveFromCurrentTable(PresetType.encounter),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryGold,
          unselectedLabelColor: Colors.grey,
          tabs: [
            Tab(icon: const Icon(Icons.groups), text: loc.translate('groups')),
            if (widget.allowEncounters)
              Tab(icon: const Icon(Icons.shield), text: loc.translate('encounters')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPresetList(groupPresets, PresetType.group),
          if (widget.allowEncounters)
            _buildPresetList(encounterPresets, PresetType.encounter),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final currentType = _tabController.index == 0 ? PresetType.group : PresetType.encounter;
          _openCreatePresetDialog(currentType);
        },
        backgroundColor: AppTheme.primaryGold,
        foregroundColor: Colors.black,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildPresetList(List<EncounterPreset> presets, PresetType type) {
    final loc = AppLocalizations.of(context);

    if (presets.isEmpty) {
      return Center(
        child: Text(
          loc.translate('emptyPresets'),
          style: GoogleFonts.inter(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      itemCount: presets.length,
      padding: const EdgeInsets.all(12),
      itemBuilder: (ctx, i) {
        final preset = presets[i];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: type == PresetType.group ? Colors.blue[900] : Colors.red[900],
              child: Icon(
                type == PresetType.group ? Icons.groups : Icons.shield,
                color: Colors.white,
              ),
            ),
            title: Text(
              preset.name,
              style: GoogleFonts.cinzel(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Text(
              '${preset.combatants.length} ${loc.translate('combatants')}'
              '${preset.description.isNotEmpty ? " • ${preset.description}" : ""}',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[400]),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.sync, color: AppTheme.primaryGold),
                  tooltip: loc.translate('updatePresetFromTable'),
                  onPressed: () => _confirmUpdatePreset(preset),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  tooltip: loc.translate('delete'),
                  onPressed: () => _confirmDelete(preset.id),
                ),
              ],
            ),
            onTap: () {
              Navigator.of(context).pop(preset);
            },
          ),
        );
      },
    );
  }
}
