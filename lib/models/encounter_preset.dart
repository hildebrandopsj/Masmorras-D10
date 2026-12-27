import 'combatant.dart';

enum PresetType {
  group,    // Grupo / Party de PJs ou Aliados
  encounter // Encontro de Combate / Monstros
}

class EncounterPreset {
  final String id;
  final String name;
  final String description;
  final PresetType type;
  final List<Combatant> combatants;

  const EncounterPreset({
    required this.id,
    required this.name,
    this.description = '',
    this.type = PresetType.encounter,
    required this.combatants,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type.name,
      'combatants': combatants.map((c) => c.toJson()).toList(),
    };
  }

  factory EncounterPreset.fromJson(Map<String, dynamic> json) {
    return EncounterPreset(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      type: PresetType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => PresetType.encounter,
      ),
      combatants: (json['combatants'] as List<dynamic>)
          .map((c) => Combatant.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }
}