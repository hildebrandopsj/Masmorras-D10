import 'package:flutter/material.dart';
// 1. O IMPORT ABAIXO É OBRIGATÓRIO PARA RECONHECER O GlobalMaterialLocalizations
import 'package:flutter_localizations/flutter_localizations.dart'; 

import 'controllers/locale_controller.dart';
import 'l10n/app_localizations.dart';
import 'theme/app_theme.dart';
import 'views/combat_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: localeController,
      builder: (context, currentLocale, child) {
        return MaterialApp( // <--- AQUI ESTÁ O MATERIALAPP
          title: 'Masmorra D10',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          locale: currentLocale,
          supportedLocales: const [
            Locale('pt', ''),
            Locale('en', ''),
          ],
          
          // ========================================================
          // AQUI FICA A LISTA QUE VOCÊ PROCURA:
          // ========================================================
          localizationsDelegates: const [
            AppLocalizations.delegate, // <-- USE ESTA LINHA (em vez de AppLocalizationsDelegate())
            GlobalMaterialLocalizations.delegate,  // <--- Linha do erro
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // ========================================================
          
          home: const CombatScreen(),
        );
      },
    );
  }
}