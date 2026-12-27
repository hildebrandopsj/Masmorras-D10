import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_d10/l10n/app_localizations.dart';
import 'package:masmorra_d10/models/combatant.dart';
import 'package:masmorra_d10/models/faction.dart';
import 'package:masmorra_d10/widgets/dialogs/add_combatant_dialog.dart';
import 'package:masmorra_d10/widgets/dialogs/edit_combatant_dialog.dart';

void main() {
  testWidgets('AddCombatantDialog exibe campo Ordem de Marcha para PJs e salva corretamente', (WidgetTester tester) async {
    Combatant? added;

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
                  builder: (_) => AddCombatantDialog(
                    onAddSingle: (c, _) => added = c,
                    onAddBatch: ({
                      required String baseName,
                      required int count,
                      required int weaponSpeed,
                      required Faction faction,
                      int? hp,
                      String? hpExpression,
                      int? ac,
                      int? morale,
                    }) {},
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

    // Por padrão, PJ está selecionado -> campo Ordem de Marcha visível
    expect(find.text('Ordem de Marcha'), findsOneWidget);

    // Troca para Monstro -> campo Ordem de Marcha ocultado
    await tester.tap(find.text('Monstro'));
    await tester.pumpAndSettle();
    expect(find.text('Ordem de Marcha'), findsNothing);

    // Volta para PJ -> campo reaparece
    await tester.tap(find.text('PJ'));
    await tester.pumpAndSettle();
    expect(find.text('Ordem de Marcha'), findsOneWidget);

    // Preenche Nome e Ordem de Marcha
    final nameField = find.widgetWithText(TextField, 'Nome do Combatente');
    final marchingField = find.widgetWithText(TextField, 'Ordem de Marcha');
    await tester.enterText(nameField, 'Merlin');
    await tester.enterText(marchingField, '3');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    expect(added, isNotNull);
    expect(added!.name, equals('Merlin'));
    expect(added!.faction, equals(Faction.pj));
    expect(added!.marchingOrder, equals('3'));
  });

  testWidgets('EditCombatantDialog permite editar Ordem de Marcha de um PJ', (WidgetTester tester) async {
    Combatant? saved;

    const pj = Combatant(
      id: 'p1',
      name: 'Lancelot',
      faction: Faction.pj,
      marchingOrder: '1',
    );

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
                  builder: (_) => EditCombatantDialog(
                    combatant: pj,
                    onSave: (updated) => saved = updated,
                  ),
                );
              },
              child: const Text('Editar'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();

    final marchingField = find.widgetWithText(TextField, 'Ordem de Marcha');
    expect(marchingField, findsOneWidget);

    await tester.enterText(marchingField, '2');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.marchingOrder, equals('2'));
  });
}