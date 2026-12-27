// lib/models/condition.dart
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

enum DecrementType {
  perRound, // Decrementa no início da rodada do combatente (Ação individual)
  perTurn,  // Decrementa quando o turno global reseta (Ciclo completo)
}

class Condition {
  final String id;
  final String name;
  final int durationRounds;
  final int colorValue;
  final DecrementType decrementType;

  const Condition({
    required this.id,
    required this.name,
    required this.durationRounds,
    required this.colorValue,
    this.decrementType = DecrementType.perTurn,
  });

  Color get color => Color(colorValue);

  String displayName(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final translated = loc.translate(name);
    return translated.isNotEmpty ? translated : name;
  }

  Condition copyWith({
    String? id,
    String? name,
    int? durationRounds,
    int? colorValue,
    DecrementType? decrementType,
  }) {
    return Condition(
      id: id ?? this.id,
      name: name ?? this.name,
      durationRounds: durationRounds ?? this.durationRounds,
      colorValue: colorValue ?? this.colorValue,
      decrementType: decrementType ?? this.decrementType,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'durationRounds': durationRounds,
      'colorValue': colorValue,
      'decrementType': decrementType.name,
    };
  }

  factory Condition.fromJson(Map<String, dynamic> json) {
    return Condition(
      id: json['id'] as String,
      name: json['name'] as String,
      durationRounds: json['durationRounds'] as int,
      colorValue: json['colorValue'] as int,
      decrementType: DecrementType.values.firstWhere(
        (e) => e.name == json['decrementType'],
        orElse: () => DecrementType.perTurn,
      ),
    );
  }

  // Lista zerada / sem efeitos pré-cadastrados
  static const List<Condition> defaultPresets = [];

  static const String unconsciousId = 'unconscious';
  static const String deadId = 'dead';
  static const String fleeingId = 'fleeing';

  static const Condition unconsciousCondition = Condition(
    id: unconsciousId,
    name: 'Inconsciente',
    durationRounds: 99,
    colorValue: 0xFFB71C1C,
    decrementType: DecrementType.perRound,
  );

  static const Condition deadCondition = Condition(
    id: deadId,
    name: 'Morto',
    durationRounds: 99,
    colorValue: 0xFF424242,
    decrementType: DecrementType.perRound,
  );

  static const Condition fleeingCondition = Condition(
    id: fleeingId,
    name: 'Fugindo',
    durationRounds: 99,
    colorValue: 0xFFFF9800,
    decrementType: DecrementType.perRound,
  );

  static bool isUnconsciousCondition(Condition condition) {
    final normalized = condition.name.trim().toLowerCase();
    return condition.id == unconsciousId ||
        normalized == 'inconsciente' ||
        normalized == 'incosciente' ||
        normalized == 'unconscious';
  }

  static bool isDeadCondition(Condition condition) {
    final normalized = condition.name.trim().toLowerCase();
    return condition.id == deadId ||
        normalized == 'morto' ||
        normalized == 'dead';
  }

  static bool isFleeingCondition(Condition condition) {
    final normalized = condition.name.trim().toLowerCase();
    return condition.id == fleeingId ||
        condition.id == 'sys_fleeing' ||
        normalized == 'fugindo' ||
        normalized == 'fleeing';
  }
}

/// Representa uma condição/efeito que acabou de expirar para notificação ao usuário.
class ExpiredCondition {
  final String combatantName;
  final Condition condition;

  const ExpiredCondition({
    required this.combatantName,
    required this.condition,
  });
}