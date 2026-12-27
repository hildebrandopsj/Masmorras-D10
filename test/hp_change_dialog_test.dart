import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_d10/l10n/app_localizations.dart';
import 'package:masmorra_d10/widgets/dialogs/hp_change_dialog.dart';

void main() {
  testWidgets('Deve aplicar dano digitado corretamente', (WidgetTester tester) async {
    int? appliedDamage;
    int? appliedHeal;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('pt'),
          Locale('en'),
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => HpChangeDialog(
                    combatantName: 'Guerreiro',
                    currentHp: 20,
                    maxHp: 25,
                    onApplyDamage: (amount) => appliedDamage = amount,
                    onApplyHeal: (amount) => appliedHeal = amount,
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Guerreiro'), findsOneWidget);
    expect(find.text('PV: 20 / 25'), findsOneWidget);
    expect(find.text('Valor'), findsOneWidget);

    // Digita 8 de dano
    await tester.enterText(find.byType(TextField), '8');
    await tester.pumpAndSettle();

    // Pré-visualizações
    expect(find.text('12 / 25'), findsOneWidget); // Após Dano: 20 - 8 = 12
    expect(find.text('25 / 25'), findsOneWidget); // Após Cura: min(25, 20 + 8) = 25

    // Clica no botão de Dano
    await tester.tap(find.text('Dano (-8)'));
    await tester.pumpAndSettle();

    expect(appliedDamage, equals(8));
    expect(appliedHeal, isNull);
  });

  testWidgets('Deve aplicar cura digitada corretamente', (WidgetTester tester) async {
    int? appliedDamage;
    int? appliedHeal;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('pt'),
          Locale('en'),
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => HpChangeDialog(
                    combatantName: 'Clérigo',
                    currentHp: 10,
                    maxHp: 25,
                    onApplyDamage: (amount) => appliedDamage = amount,
                    onApplyHeal: (amount) => appliedHeal = amount,
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    // Digita 6 de cura
    await tester.enterText(find.byType(TextField), '6');
    await tester.pumpAndSettle();

    // Clica no botão de Cura
    await tester.tap(find.text('Cura (+6)'));
    await tester.pumpAndSettle();

    expect(appliedHeal, equals(6));
    expect(appliedDamage, isNull);
  });

  testWidgets('Deve permitir inserir dano sem exibir os pontos de vida quando hideHp for verdadeiro', (WidgetTester tester) async {
    int? appliedDamage;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('pt'),
          Locale('en'),
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => HpChangeDialog(
                    combatantName: 'Dragão Vermelho',
                    currentHp: 120,
                    maxHp: 150,
                    hideHp: true,
                    onApplyDamage: (amount) => appliedDamage = amount,
                    onApplyHeal: (_) {},
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    // Nome deve aparecer, mas o valor real de PV NÃO deve aparecer
    expect(find.text('Dragão Vermelho'), findsOneWidget);
    expect(find.textContaining('120 / 150'), findsNothing);
    expect(find.textContaining('Oculto'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    // Digita 25 de dano
    await tester.enterText(find.byType(TextField), '25');
    await tester.pumpAndSettle();

    // Pré-visualização sem vazar os pontos de vida
    expect(find.textContaining('95 / 150'), findsNothing);
    expect(find.text('Dano: -25'), findsOneWidget);
    expect(find.text('Cura: +25'), findsOneWidget);

    // Clica no botão de Dano
    await tester.tap(find.text('Dano (-25)'));
    await tester.pumpAndSettle();

    expect(appliedDamage, equals(25));
  });
}
