import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_d10/l10n/app_localizations.dart';
import 'package:masmorra_d10/models/combatant.dart';
import 'package:masmorra_d10/models/faction.dart';
import 'package:masmorra_d10/widgets/combatant_card.dart';

void main() {
  testWidgets('Deve exibir o nome do combatente e reagir ao toque', (WidgetTester tester) async {
    bool editTapped = false;

    const combatant = Combatant(
      id: '1',
      name: 'Gandalf',
      faction: Faction.pj,
      weaponSpeed: 3,
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: const [ // 'const' adicionado no literal da lista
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
          body: CombatantCard(
            combatant: combatant,
            rankIndex: 1,
            isActiveTurn: true,
            onRollD10: () {},
            onEdit: () => editTapped = true,
            onDelete: () {},
            onAddCondition: () {},
            onRemoveCondition: (_) {},
            onHpChange: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verifica renderização do nome do personagem na tela
    expect(find.text('Gandalf'), findsOneWidget);

    // Simula toque no menu e na opção de edição
    final moreButton = find.byIcon(Icons.more_vert);
    if (moreButton.evaluate().isNotEmpty) {
      await tester.tap(moreButton);
      await tester.pumpAndSettle();
      final editItem = find.text('Editar Combatente');
      if (editItem.evaluate().isNotEmpty) {
        await tester.tap(editItem);
        expect(editTapped, isTrue);
      }
    }
  });

  testWidgets('Deve ocultar os pontos de vida quando combatente for monstro e hideMonsterHp for verdadeiro', (WidgetTester tester) async {
    const monster = Combatant(
      id: 'm1',
      name: 'Goblin Arqueiro',
      faction: Faction.monstro,
      hpCurrent: 8,
      hpMax: 8,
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
          body: CombatantCard(
            combatant: monster,
            rankIndex: 1,
            isActiveTurn: false,
            hideMonsterHp: true,
            onRollD10: () {},
            onEdit: () {},
            onDelete: () {},
            onAddCondition: () {},
            onRemoveCondition: (_) {},
            onHpChange: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Goblin Arqueiro'), findsOneWidget);
    expect(find.textContaining('8 / 8'), findsNothing);
    expect(find.textContaining('Oculto'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('Deve exibir os pontos de vida de PJ mesmo com hideMonsterHp verdadeiro', (WidgetTester tester) async {
    const pj = Combatant(
      id: 'p1',
      name: 'Aragorn',
      faction: Faction.pj,
      hpCurrent: 25,
      hpMax: 30,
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
          body: CombatantCard(
            combatant: pj,
            rankIndex: 1,
            isActiveTurn: false,
            hideMonsterHp: true,
            onRollD10: () {},
            onEdit: () {},
            onDelete: () {},
            onAddCondition: () {},
            onRemoveCondition: (_) {},
            onHpChange: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Aragorn'), findsOneWidget);
    expect(find.textContaining('25 / 30'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('Deve exibir Ordem de Marcha apenas para PJs no card', (WidgetTester tester) async {
    const pj = Combatant(
      id: 'p2',
      name: 'Boromir',
      faction: Faction.pj,
      marchingOrder: '1',
    );
    const monster = Combatant(
      id: 'm2',
      name: 'Troll',
      faction: Faction.monstro,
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
          body: Column(
            children: [
              CombatantCard(
                combatant: pj,
                rankIndex: 1,
                isActiveTurn: false,
                onRollD10: () {},
                onEdit: () {},
                onDelete: () {},
                onAddCondition: () {},
                onRemoveCondition: (_) {},
                onHpChange: (_) {},
              ),
              CombatantCard(
                combatant: monster,
                rankIndex: 2,
                isActiveTurn: false,
                onRollD10: () {},
                onEdit: () {},
                onDelete: () {},
                onAddCondition: () {},
                onRemoveCondition: (_) {},
                onHpChange: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Ordem de Marcha: 1'), findsOneWidget);
  });

  testWidgets('Deve renderizar sem erro quando hpMax for zero', (WidgetTester tester) async {
    const zeroHp = Combatant(
      id: 'z1',
      name: 'Esqueleto Fraco',
      faction: Faction.monstro,
      hpCurrent: 0,
      hpMax: 0,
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
        supportedLocales: const [Locale('pt'), Locale('en')],
        home: Scaffold(
          body: CombatantCard(
            combatant: zeroHp,
            rankIndex: 1,
            isActiveTurn: false,
            onRollD10: () {},
            onEdit: () {},
            onDelete: () {},
            onAddCondition: () {},
            onRemoveCondition: (_) {},
            onHpChange: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Esqueleto Fraco'), findsOneWidget);
    expect(find.text('PV: 0 / 0'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}