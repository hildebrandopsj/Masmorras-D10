// lib/models/faction.dart
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

enum Faction { pj, pdm, monstro }

extension FactionExtension on Faction {
  String displayName(BuildContext context) {
    // Removido o '!' após of(context)
    final loc = AppLocalizations.of(context); 
    switch (this) {
      case Faction.pj:
        return 'Personagem Jogador (${loc.translate('pj')})';
      case Faction.pdm:
        return 'Personagem do Mestre (${loc.translate('pdm')})';
      case Faction.monstro:
        return loc.translate('monster');
    }
  }

  String shortName(BuildContext context) {
    // Removido o '!' após of(context)
    final loc = AppLocalizations.of(context); 
    switch (this) {
      case Faction.pj:
        return loc.translate('pj');
      case Faction.pdm:
        return loc.translate('pdm');
      case Faction.monstro:
        return loc.translate('monster');
    }
  }

  Color get color {
    switch (this) {
      case Faction.pj:
        return const Color(0xFF2979FF);
      case Faction.pdm:
        return const Color(0xFFFF9100);
      case Faction.monstro:
        return const Color(0xFFFF3D00);
    }
  }

  Color get badgeBackgroundColor {
    switch (this) {
      case Faction.pj:
        return const Color(0xFF0D47A1);
      case Faction.pdm:
        return const Color(0xFFE65100);
      case Faction.monstro:
        return const Color(0xFFB71C1C);
    }
  }

  IconData get icon {
    switch (this) {
      case Faction.pj:
        return Icons.shield;
      case Faction.pdm:
        return Icons.auto_awesome;
      case Faction.monstro:
        return Icons.pest_control;
    }
  }
}