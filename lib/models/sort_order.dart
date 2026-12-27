// lib/models/sort_order.dart
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

enum SortOrder {
  ascending,  // Menor valor joga primeiro
  descending, // Maior valor joga primeiro
}

extension SortOrderExtension on SortOrder {
  String displayName(BuildContext context) {
    final loc = AppLocalizations.of(context);
    switch (this) {
      case SortOrder.ascending:
        return loc.translate('ascending');
      case SortOrder.descending:
        return loc.translate('descending');
    }
  }

  String shortName(BuildContext context) {
    final loc = AppLocalizations.of(context);
    switch (this) {
      case SortOrder.ascending:
        return loc.translate('ascendingShort');
      case SortOrder.descending:
        return loc.translate('descendingShort');
    }
  }
}