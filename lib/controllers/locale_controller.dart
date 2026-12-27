import 'package:flutter/material.dart';

class LocaleController extends ValueNotifier<Locale> {
  // Inicializa com o idioma padrão (Português)
  LocaleController() : super(const Locale('pt', ''));

  /// Define um novo idioma/locale diretamente
  void setLocale(Locale locale) {
    value = locale;
  }

  /// Alterna dinamicamente entre Português e Inglês
  void toggleLocale() {
    if (value.languageCode == 'pt') {
      value = const Locale('en', '');
    } else {
      value = const Locale('pt', '');
    }
  }
}

// Instância global utilizada pelo aplicativo
final localeController = LocaleController();