import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:masmorra_d10/l10n/app_localizations.dart';
import 'package:masmorra_d10/views/combat_screen.dart';
import 'package:masmorra_d10/widgets/combatant_card.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  void setDesktopViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget buildApp() {
    return const MaterialApp(
      locale: Locale('pt'),
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: [
        Locale('pt'),
        Locale('en'),
      ],
      home: CombatScreen(),
    );
  }

  testWidgets('Guias Combate e Exploração, Ordem de Marcha, bloqueio de monstros e aviso de fim de efeito',
      (WidgetTester tester) async {
    setDesktopViewport(tester);
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Tempo Total: 0 min'), findsOneWidget);

    // Adiciona PJ Mago com Ordem de Marcha 2
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Nome do Combatente'), 'Mago');
    final orderFieldMago = find.widgetWithText(TextField, 'Ordem de Marcha');
    await tester.ensureVisible(orderFieldMago);
    await tester.enterText(orderFieldMago, '2');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Abre o diálogo de condições diretamente pelo callback do CombatantCard do Mago
    final magoCard = tester.widget<CombatantCard>(find.byType(CombatantCard).first);
    magoCard.onAddCondition();
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Nome da Condição'), 'Tocha');
    await tester.tap(find.text('Por Turno (10 Rodadas)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Duração (Rodadas / Turnos)'), '1');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Adiciona PJ Guerreiro com Ordem de Marcha 1
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Nome do Combatente'), 'Guerreiro');
    final orderFieldGuerreiro = find.widgetWithText(TextField, 'Ordem de Marcha');
    await tester.ensureVisible(orderFieldGuerreiro);
    await tester.enterText(orderFieldGuerreiro, '1');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Adiciona um Monstro (Goblin) na guia Combate
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Monstro'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nome do Combatente'), 'Goblin');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Muda para a guia Exploração
    await tester.tap(find.text('Exploração'));
    await tester.pumpAndSettle();

    expect(find.text('Turno de Exploração: 1'), findsOneWidget);
    expect(find.text('Guerreiro'), findsOneWidget);
    expect(find.text('Mago'), findsOneWidget);
    expect(find.text('Goblin'), findsNothing);

    // Ao clicar em + na guia Exploração, a opção 'Monstro' não está disponível
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('Monstro'), findsNothing);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    // Avança 1º PJ (Guerreiro -> Mago): turno continua 1 e tempo total continua 0 min
    await tester.tap(find.text('Próximo'));
    await tester.pumpAndSettle();
    expect(find.text('Turno de Exploração: 1'), findsOneWidget);
    expect(find.text('Tempo Total: 0 min'), findsOneWidget);

    // Avança 2º PJ (Mago -> fecha lista): Turno de Exploração sobe para 2, Tempo Total = 10 min e exibe aviso de fim da Tocha!
    await tester.tap(find.text('Próximo'));
    await tester.pumpAndSettle();
    expect(find.text('Efeito Encerrado'), findsOneWidget);
    expect(find.text('Tocha (Mago) acabou!'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Turno de Exploração: 2'), findsOneWidget);
    expect(find.text('Tempo Total: 10 min'), findsOneWidget);
  });

  testWidgets('Regra de morte padrão: monstro e personagem permanecem na lista marcados como Morto (∞)',
      (WidgetTester tester) async {
    setDesktopViewport(tester);
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Cria um monstro Kobold com 4 PV
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monstro'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nome do Combatente'), 'Kobold');
    final koboldHpField = find.widgetWithText(TextField, 'PV Máximo');
    await tester.ensureVisible(koboldHpField);
    await tester.enterText(koboldHpField, '4');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Abre o diálogo de dano do Kobold pelo callback do card e aplica 4 de dano
    final koboldCard = tester.widget<CombatantCard>(find.byType(CombatantCard).first);
    koboldCard.onOpenHpDialog!();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '4');
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(ElevatedButton)).first);
    await tester.pumpAndSettle();

    expect(find.text('Monstro Morreu'), findsOneWidget);
    expect(find.text('Kobold morreu e foi marcado como Morto.'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Kobold'), findsOneWidget);
    expect(find.textContaining('Morto'), findsWidgets);

    // Cria um personagem Bárbaro com 6 PV
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nome do Combatente'), 'Bárbaro');
    final barbaroHpField = find.widgetWithText(TextField, 'PV Máximo');
    await tester.ensureVisible(barbaroHpField);
    await tester.enterText(barbaroHpField, '6');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Abre o diálogo de dano do Bárbaro pelo callback do card e aplica 8 de dano -> -2 PV e Inconsciente
    final barbaroCard = tester.widget<CombatantCard>(
      find.ancestor(of: find.text('Bárbaro'), matching: find.byType(CombatantCard)),
    );
    barbaroCard.onOpenHpDialog!();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '8');
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(ElevatedButton)).first);
    await tester.pumpAndSettle();

    final updatedBarbaro = tester.widget<CombatantCard>(
      find.ancestor(of: find.text('Bárbaro'), matching: find.byType(CombatantCard)),
    );
    expect(updatedBarbaro.combatant.hpCurrent, equals(-2));
    expect(find.textContaining('Inconsciente'), findsWidgets);
  });

  testWidgets('Adiciona monstro com Moral e executa rolagem pelo botão Rolar Moral (2d10)',
      (WidgetTester tester) async {
    setDesktopViewport(tester);
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Adiciona um monstro Orc com Moral 10
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monstro'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nome do Combatente'), 'Orc');
    final moraleField = find.widgetWithText(TextField, 'Moral');
    await tester.ensureVisible(moraleField);
    await tester.enterText(moraleField, '10');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Botão Rolar Moral está habilitado ao lado de Rolar Iniciativa
    final rollMoraleBtn = find.textContaining('Rolar Moral');
    expect(rollMoraleBtn, findsOneWidget);
    await tester.tap(rollMoraleBtn);
    await tester.pumpAndSettle();

    // Exibe diálogo com resultado da moral para o Orc
    expect(find.text('Resultado da Moral'), findsOneWidget);
    expect(find.textContaining('Orc:'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  });
}