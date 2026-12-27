import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../l10n/app_localizations.dart';
import '../../../models/encounter_preset.dart';
import '../../../theme/app_theme.dart';

class EncounterDialog extends StatefulWidget {
  final List<EncounterPreset> presets;
  final Function(EncounterPreset preset) onSelectPreset;

  const EncounterDialog({
    super.key,
    required this.presets,
    required this.onSelectPreset,
  });

  @override
  State<EncounterDialog> createState() => _EncounterDialogState();
}

class _EncounterDialogState extends State<EncounterDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose(); // Previne vazamento de memória ao fechar o diálogo
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final groupPresets = widget.presets.where((p) => p.type == PresetType.group).toList();
    final encounterPresets = widget.presets.where((p) => p.type == PresetType.encounter).toList();

    return AlertDialog(
      title: Text(
        'Presets',
        style: GoogleFonts.cinzel(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 400,
        height: 400,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              labelColor: AppTheme.primaryGold,
              unselectedLabelColor: Colors.grey,
              tabs: [
                // Removido o 'const' daqui para permitir expressões dinâmicas do loc.translate
                Tab(icon: const Icon(Icons.groups), text: loc.translate('groups')),
                Tab(icon: const Icon(Icons.shield), text: loc.translate('encounters')),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildList(groupPresets),
                  _buildList(encounterPresets),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<EncounterPreset> list) {
    if (list.isEmpty) return const Center(child: Text('Vazio'));
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (ctx, i) => ListTile(
        title: Text(list[i].name),
        onTap: () {
          widget.onSelectPreset(list[i]);
          Navigator.of(context).pop();
        },
      ),
    );
  }
}