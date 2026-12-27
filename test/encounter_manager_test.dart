import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:masmorra_d10/controllers/encounter_manager.dart';
import 'package:masmorra_d10/models/combatant.dart';
import 'package:masmorra_d10/models/encounter_preset.dart';
import 'package:masmorra_d10/models/faction.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Deve salvar e carregar presets corretamente', () async {
    final manager = EncounterManager();
    await manager.loadPresets(); // Carrega o preset padrão (1 item)

    const preset = EncounterPreset(
      id: 'preset_1',
      name: 'Bando de Goblins',
      combatants: [
        Combatant(
          id: '1',
          name: 'Goblin 1',
          faction: Faction.monstro,
          weaponSpeed: 2,
        ),
      ],
    );

    await manager.savePreset(preset);

    // Espera 2 presets (1 padrão do app + 1 novo salvo no teste)
    expect(manager.presets.length, equals(2));
    expect(manager.presets.any((p) => p.name == 'Bando de Goblins'), isTrue);
  });

  test('Deve persistir presets no SharedPreferences entre diferentes instâncias', () async {
    final manager1 = EncounterManager();
    await manager1.loadPresets();

    const preset = EncounterPreset(
      id: 'preset_persistent',
      name: 'Grupo dos Guardiões',
      type: PresetType.group,
      combatants: [
        Combatant(
          id: 'g1',
          name: 'Aragorn',
          faction: Faction.pj,
          weaponSpeed: 4,
          hpCurrent: 30,
          hpMax: 30,
        ),
      ],
    );

    await manager1.savePreset(preset);

    // Cria nova instância simulando reabertura do aplicativo
    final manager2 = EncounterManager();
    await manager2.loadPresets();

    expect(manager2.presets.any((p) => p.id == 'preset_persistent'), isTrue);
    final loaded = manager2.presets.firstWhere((p) => p.id == 'preset_persistent');
    expect(loaded.name, equals('Grupo dos Guardiões'));
    expect(loaded.combatants.length, equals(1));
    expect(loaded.combatants.first.name, equals('Aragorn'));
  });

  test('Deve persistir remoção de preset', () async {
    final manager = EncounterManager();
    await manager.loadPresets();

    const preset = EncounterPreset(
      id: 'to_delete',
      name: 'Para Deletar',
      combatants: [],
    );

    await manager.savePreset(preset);
    expect(manager.presets.any((p) => p.id == 'to_delete'), isTrue);

    await manager.deletePreset('to_delete');
    expect(manager.presets.any((p) => p.id == 'to_delete'), isFalse);

    // Nova instância para checar persistência da remoção
    final managerReloaded = EncounterManager();
    await managerReloaded.loadPresets();
    expect(managerReloaded.presets.any((p) => p.id == 'to_delete'), isFalse);
  });

  test('Deve atualizar um preset existente mantendo novos pontos de vida da mesa', () async {
    final manager = EncounterManager();
    await manager.loadPresets();

    const originalPreset = EncounterPreset(
      id: 'party_1',
      name: 'Grupo Aventureiros',
      type: PresetType.group,
      combatants: [
        Combatant(
          id: 'pj_1',
          name: 'Guerreiro',
          faction: Faction.pj,
          hpCurrent: 30,
          hpMax: 30,
        ),
      ],
    );
    await manager.savePreset(originalPreset);

    // Simula atualização a partir da mesa onde o guerreiro tomou 12 de dano (18/30 PV)
    final updatedCombatants = [
      const Combatant(
        id: 'pj_1_table',
        name: 'Guerreiro',
        faction: Faction.pj,
        hpCurrent: 18,
        hpMax: 30,
      ),
    ];

    final updatedPreset = EncounterPreset(
      id: originalPreset.id,
      name: originalPreset.name,
      description: originalPreset.description,
      type: originalPreset.type,
      combatants: updatedCombatants,
    );
    await manager.savePreset(updatedPreset);

    final loaded = manager.presets.firstWhere((p) => p.id == 'party_1');
    expect(loaded.combatants.first.hpCurrent, equals(18));
    expect(loaded.combatants.first.hpMax, equals(30));
  });

  test('Deve rolar novamente os dados de vida dos monstros ao preparar encontro', () {
    final manager = EncounterManager();

    const encounterPreset = EncounterPreset(
      id: 'encounter_orc',
      name: 'Emboscada Orc',
      type: PresetType.encounter,
      combatants: [
        Combatant(
          id: 'orc_1',
          name: 'Orc Guerreiro',
          faction: Faction.monstro,
          hpExpression: '2d8+4', // Mínimo 6, máximo 20
          hpCurrent: 15,
          hpMax: 15,
          morale: 11,
        ),
        Combatant(
          id: 'orc_notes',
          name: 'Orc Xamã',
          faction: Faction.monstro,
          notes: 'Vida: 3d6+2', // Mínimo 5, máximo 20
          hpCurrent: 12,
          hpMax: 12,
        ),
      ],
    );

    final combatants = manager.preparePresetCombatants(encounterPreset, reRollHpForMonsters: true);

    expect(combatants.length, equals(2));
    // Verifica se os IDs foram renovados
    expect(combatants[0].id, isNot(equals('orc_1')));
    // Verifica se a vida rolada está dentro dos limites da fórmula de dados e se a Moral foi preservada
    expect(combatants[0].hpMax, greaterThanOrEqualTo(6));
    expect(combatants[0].hpMax, lessThanOrEqualTo(20));
    expect(combatants[0].hpCurrent, equals(combatants[0].hpMax));
    expect(combatants[0].morale, equals(11));

    // Verifica criatura com dado no notes
    expect(combatants[1].hpMax, greaterThanOrEqualTo(5));
    expect(combatants[1].hpMax, lessThanOrEqualTo(20));
    expect(combatants[1].hpCurrent, equals(combatants[1].hpMax));
  });

  test('Grupo de PJs deve preservar a vida atual salva ao preparar combate', () {
    final manager = EncounterManager();

    const groupPreset = EncounterPreset(
      id: 'party_injured',
      name: 'Grupo Ferido',
      type: PresetType.group,
      combatants: [
        Combatant(
          id: 'cleric_1',
          name: 'Clériga',
          faction: Faction.pj,
          hpCurrent: 14,
          hpMax: 24,
          marchingOrder: '2',
        ),
      ],
    );

    final combatants = manager.preparePresetCombatants(groupPreset, reRollHpForMonsters: true);

    expect(combatants.length, equals(1));
    expect(combatants[0].hpCurrent, equals(14));
    expect(combatants[0].hpMax, equals(24));
    expect(combatants[0].marchingOrder, equals('2'));
  });
}
