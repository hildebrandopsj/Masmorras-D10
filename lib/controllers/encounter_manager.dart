import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/combatant.dart';
import '../models/encounter_preset.dart';
import '../models/faction.dart';
import '../utils/hp_dice_parser.dart';

class EncounterManager {
  static const String _storageKey = 'saved_encounter_presets';

  final List<EncounterPreset> _savedPresets = [];

  // Getter 'presets' para alinhar com a combat_screen.dart e presets_screen.dart
  List<EncounterPreset> get presets => List.unmodifiable(_savedPresets);

  // Mantido para compatibilidade se usado em outro local
  List<EncounterPreset> get savedPresets => presets;

  /// Carrega os presets persistidos ou insere o preset padrão caso não haja nenhum salvo
  Future<void> loadPresets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_storageKey);

      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
        _savedPresets.clear();
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            _savedPresets.add(EncounterPreset.fromJson(item));
          }
        }
      }
    } catch (e) {
      debugPrint('Erro ao carregar presets do SharedPreferences: $e');
    }

    if (_savedPresets.isEmpty) {
      _savedPresets.addAll([
        const EncounterPreset(
          id: 'group_default',
          name: 'Grupo de Jogadores',
          type: PresetType.group,
          combatants: [],
        ),
      ]);
    }
  }

  /// Persiste a lista atual de presets no armazenamento local
  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(_savedPresets.map((p) => p.toJson()).toList());
      await prefs.setString(_storageKey, jsonString);
    } catch (e) {
      debugPrint('Erro ao salvar presets no SharedPreferences: $e');
    }
  }

  /// Salva ou atualiza um objeto EncounterPreset diretamente
  Future<void> savePreset(EncounterPreset preset) async {
    _savedPresets.removeWhere((p) => p.id == preset.id);
    _savedPresets.add(preset);
    await _persist();
  }

  /// Alias para savePreset para garantir compatibilidade
  Future<void> addPreset(EncounterPreset preset) async => savePreset(preset);

  /// Salva um preset recebendo os parâmetros individuais
  Future<void> saveEncounter(
    String id,
    String name,
    String description,
    List<Combatant> combatants, {
    PresetType type = PresetType.encounter,
  }) async {
    final preset = EncounterPreset(
      id: id.isEmpty ? DateTime.now().millisecondsSinceEpoch.toString() : id,
      name: name,
      description: description,
      type: type,
      combatants: combatants,
    );
    await savePreset(preset);
  }

  /// Prepara os combatentes de um preset para entrar na mesa,
  /// gerando novos IDs únicos e rolando novamente a vida das criaturas
  List<Combatant> preparePresetCombatants(
    EncounterPreset preset, {
    bool reRollHpForMonsters = true,
  }) {
    final List<Combatant> result = [];
    final isEncounter = preset.type == PresetType.encounter;

    for (int i = 0; i < preset.combatants.length; i++) {
      final template = preset.combatants[i];
      final newId = '${template.id}_${DateTime.now().microsecondsSinceEpoch}_$i';

      int? hp = template.hpMax;
      int? currentHp = isEncounter ? (template.hpMax ?? template.hpCurrent) : (template.hpCurrent ?? template.hpMax);

      // Se for encontro ou criatura monstro, rola novamente os dados de vida
      if (reRollHpForMonsters && (isEncounter || template.faction == Faction.monstro)) {
        String? diceFormula = template.hpExpression;
        if (diceFormula == null || diceFormula.isEmpty) {
          final match = RegExp(r'(\d+d\d+([\+\-]\d+)?)', caseSensitive: false).firstMatch(template.notes);
          if (match != null) {
            diceFormula = match.group(1);
          }
        }

        if (diceFormula != null && diceFormula.isNotEmpty) {
          final rolled = HpDiceParser.parseAndRoll(diceFormula);
          if (rolled != null) {
            hp = rolled;
            currentHp = rolled;
          }
        }
      }

      result.add(
        Combatant(
          id: newId,
          name: template.name,
          faction: template.faction,
          weaponSpeed: template.weaponSpeed,
          dexterity: template.dexterity,
          hpCurrent: currentHp,
          hpMax: hp,
          hpExpression: template.hpExpression,
          ac: template.ac,
          morale: template.morale,
          marchingOrder: template.marchingOrder,
          notes: template.notes,
          conditions: const [],
          hasRolled: false,
          d10Roll: null,
        ),
      );
    }

    return result;
  }

  List<Combatant> appendEncounterToCurrentList({
    required List<Combatant> currentList,
    required EncounterPreset presetToAppend,
    bool reRollHpForMonsters = true,
  }) {
    final List<Combatant> updatedList = List.from(currentList);
    updatedList.addAll(
      preparePresetCombatants(
        presetToAppend,
        reRollHpForMonsters: reRollHpForMonsters,
      ),
    );
    return updatedList;
  }

  Future<void> deletePreset(String presetId) async {
    _savedPresets.removeWhere((p) => p.id == presetId);
    await _persist();
  }
}
