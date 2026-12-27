// lib/models/combatant.dart
import 'faction.dart';
import 'condition.dart';

class Combatant {
  final String id;
  final String name;
  final Faction faction;
  final int weaponSpeed; // Velocidade da Arma do personagem ou monstro
  final int? d10Roll; // Dado de 10 faces rolado (1 a 10)
  final int dexterity; // Destreza para desempates
  final int? hpCurrent;
  final int? hpMax;
  final String? hpExpression; // Fórmula de dado de vida (ex: 2d8+4)
  final int? ac; // Classe de Armadura
  final int? morale; // Moral (para monstros - teste de dados <= moral)
  final String? marchingOrder; // Ordem de Marcha (para PJs)
  final String notes;
  final List<Condition> conditions;
  final bool hasRolled;

  const Combatant({
    required this.id,
    required this.name,
    required this.faction,
    this.weaponSpeed = 0,
    this.d10Roll,
    this.dexterity = 10,
    this.hpCurrent,
    this.hpMax,
    this.hpExpression,
    this.ac,
    this.morale,
    this.marchingOrder,
    this.notes = '',
    this.conditions = const [],
    this.hasRolled = false,
  });

  /// Cálculo da Iniciativa: Dado d10 + Velocidade da Arma
  int get totalInitiative => (d10Roll ?? 0) + weaponSpeed;

  /// Compara dois combatentes pela Ordem de Marcha (numérico se possível, depois alfabético).
  static int compareMarchingOrder(Combatant a, Combatant b) {
    final ma = a.marchingOrder?.trim();
    final mb = b.marchingOrder?.trim();
    final hasA = ma != null && ma.isNotEmpty;
    final hasB = mb != null && mb.isNotEmpty;
    if (!hasA && !hasB) return 0;
    if (!hasA) return 1;
    if (!hasB) return -1;

    final numA = int.tryParse(RegExp(r'^\d+').firstMatch(ma)?.group(0) ?? '');
    final numB = int.tryParse(RegExp(r'^\d+').firstMatch(mb)?.group(0) ?? '');
    if (numA != null && numB != null && numA != numB) {
      return numA.compareTo(numB);
    }
    return ma.toLowerCase().compareTo(mb.toLowerCase());
  }

  Combatant copyWith({
    String? id,
    String? name,
    Faction? faction,
    int? weaponSpeed,
    int? d10Roll,
    int? dexterity,
    int? hpCurrent,
    int? hpMax,
    String? hpExpression,
    int? ac,
    int? morale,
    bool clearMorale = false,
    String? marchingOrder,
    bool clearMarchingOrder = false,
    String? notes,
    List<Condition>? conditions,
    bool? hasRolled,
  }) {
    return Combatant(
      id: id ?? this.id,
      name: name ?? this.name,
      faction: faction ?? this.faction,
      weaponSpeed: weaponSpeed ?? this.weaponSpeed,
      d10Roll: d10Roll ?? this.d10Roll,
      dexterity: dexterity ?? this.dexterity,
      hpCurrent: hpCurrent ?? this.hpCurrent,
      hpMax: hpMax ?? this.hpMax,
      hpExpression: hpExpression ?? this.hpExpression,
      ac: ac ?? this.ac,
      morale: clearMorale ? null : (morale ?? this.morale),
      marchingOrder: clearMarchingOrder ? null : (marchingOrder ?? this.marchingOrder),
      notes: notes ?? this.notes,
      conditions: conditions ?? this.conditions,
      hasRolled: hasRolled ?? this.hasRolled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'faction': faction.name,
      'weaponSpeed': weaponSpeed,
      'd10Roll': d10Roll,
      'dexterity': dexterity,
      'hpCurrent': hpCurrent,
      'hpMax': hpMax,
      'hpExpression': hpExpression,
      'ac': ac,
      'morale': morale,
      'marchingOrder': marchingOrder,
      'notes': notes,
      'conditions': conditions.map((c) => c.toJson()).toList(),
      'hasRolled': hasRolled,
    };
  }

  factory Combatant.fromJson(Map<String, dynamic> json) {
    return Combatant(
      id: json['id'] as String,
      name: json['name'] as String,
      faction: Faction.values.firstWhere(
        (f) => f.name == json['faction'],
        orElse: () => Faction.pj,
      ),
      weaponSpeed: json['weaponSpeed'] as int? ?? 0,
      d10Roll: json['d10Roll'] as int?,
      dexterity: json['dexterity'] as int? ?? 10,
      hpCurrent: json['hpCurrent'] as int?,
      hpMax: json['hpMax'] as int?,
      hpExpression: json['hpExpression'] as String?,
      ac: json['ac'] as int?,
      morale: json['morale'] as int?,
      marchingOrder: json['marchingOrder']?.toString(),
      notes: json['notes'] as String? ?? '',
      conditions: (json['conditions'] as List<dynamic>?)
              ?.map((c) => Condition.fromJson(c as Map<String, dynamic>))
              .toList() ??
          const [],
      hasRolled: json['hasRolled'] as bool? ?? false,
    );
  }
}