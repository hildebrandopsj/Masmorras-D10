import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masmorra_d10/l10n/app_localizations.dart';
import 'package:masmorra_d10/models/dice_type.dart';
import 'package:masmorra_d10/models/sort_order.dart';
import 'package:masmorra_d10/views/settings_dialog.dart';

void main() {
  Widget buildTestApp({
    required Widget dialog,
    String buttonText = 'Abrir Configurações',
  }) {
    return MaterialApp(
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
                builder: (_) => dialog,
              );
            },
            child: Text(buttonText),
          ),
        ),
      ),
    );
  }

  testWidgets('Deve salvar configuração de rodadas por turno, duração da rodada e turno de exploração',
      (WidgetTester tester) async {
    SortOrder? savedOrder;
    DiceType? savedDice;
    int? savedMoraleDiceCount;
    DiceType? savedMoraleDiceType;
    int? savedRounds;
    int? savedDurationSeconds;
    int? savedExplorationDurationSeconds;
    bool? savedHideMonsterHp;
    bool? savedAllowNegativeHp;
    bool? savedRemoveDeadMonsters;
    bool? savedRemoveDeadCharacters;
    bool? savedAutoRollOnAdd;

    await tester.pumpWidget(
      buildTestApp(
        dialog: SettingsDialog(
          currentSortOrder: SortOrder.ascending,
          currentDiceType: DiceType.d10,
          currentRoundsPerTurn: 10,
          currentRoundDurationSeconds: 60,
          currentExplorationTurnDurationSeconds: 600,
          hideMonsterHp: false,
          allowNegativeHp: true,
          onSave: (
            order,
            dice,
            moraleDiceCount,
            moraleDiceType,
            rounds,
            roundDurationSeconds,
            explorationTurnDurationSeconds,
            hideMonsterHp,
            allowNegativeHp,
            removeDeadMonsters,
            removeDeadCharacters,
            autoRollOnAdd,
          ) {
            savedOrder = order;
            savedDice = dice;
            savedMoraleDiceCount = moraleDiceCount;
            savedMoraleDiceType = moraleDiceType;
            savedRounds = rounds;
            savedDurationSeconds = roundDurationSeconds;
            savedExplorationDurationSeconds = explorationTurnDurationSeconds;
            savedHideMonsterHp = hideMonsterHp;
            savedAllowNegativeHp = allowNegativeHp;
            savedRemoveDeadMonsters = removeDeadMonsters;
            savedRemoveDeadCharacters = removeDeadCharacters;
            savedAutoRollOnAdd = autoRollOnAdd;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir Configurações'));
    await tester.pumpAndSettle();

    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Rodadas por Turno'), findsOneWidget);
    expect(find.text('Duração de 1 Rodada'), findsOneWidget);

    final roundsField = find.byKey(const Key('roundsPerTurnField'));
    await tester.ensureVisible(roundsField);
    await tester.enterText(roundsField, '10');
    await tester.pumpAndSettle();

    // Muda duração da rodada para 6 segundos -> 10 rodadas = 60 seg (1 min)
    final roundUnitSegmented = find.byKey(const Key('roundDurationUnitSegmented'));
    await tester.ensureVisible(roundUnitSegmented);
    await tester.tap(find.descendant(of: roundUnitSegmented, matching: find.text('Seg')));
    await tester.pumpAndSettle();

    final durationField = find.byKey(const Key('roundDurationField'));
    await tester.ensureVisible(durationField);
    await tester.enterText(durationField, '6');
    await tester.pumpAndSettle();

    expect(find.text('Duração total de 1 Turno de Combate: 1 min'), findsOneWidget);

    // Configura turno de exploração para 15 minutos (900 segundos)
    final expDurationField = find.byKey(const Key('explorationDurationField'));
    await tester.ensureVisible(expDurationField);
    await tester.enterText(expDurationField, '15');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(savedOrder, equals(SortOrder.ascending));
    expect(savedDice, equals(DiceType.d10));
    expect(savedMoraleDiceCount, equals(2));
    expect(savedMoraleDiceType, equals(DiceType.d10));
    expect(savedRounds, equals(10));
    expect(savedDurationSeconds, equals(6));
    expect(savedExplorationDurationSeconds, equals(900));
    expect(savedHideMonsterHp, isFalse);
    expect(savedAllowNegativeHp, isTrue);
    // Padrão: Marcar Morto (∞) = false para removeDead*
    expect(savedRemoveDeadMonsters, isFalse);
    expect(savedRemoveDeadCharacters, isFalse);
    expect(savedAutoRollOnAdd, isFalse);
  });

  testWidgets('Deve configurar e salvar quantidade e faces dos dados de moral',
      (WidgetTester tester) async {
    int? savedMoraleDiceCount;
    DiceType? savedMoraleDiceType;

    await tester.pumpWidget(
      buildTestApp(
        buttonText: 'Abrir',
        dialog: SettingsDialog(
          currentSortOrder: SortOrder.ascending,
          currentDiceType: DiceType.d10,
          currentMoraleDiceCount: 2,
          currentMoraleDiceType: DiceType.d10,
          currentRoundsPerTurn: 10,
          hideMonsterHp: false,
          allowNegativeHp: true,
          onSave: (
            order,
            dice,
            moraleDiceCount,
            moraleDiceType,
            rounds,
            roundDurationSeconds,
            explorationTurnDurationSeconds,
            hideHp,
            allowNegativeHp,
            removeDeadMonsters,
            removeDeadCharacters,
            autoRollOnAdd,
          ) {
            savedMoraleDiceCount = moraleDiceCount;
            savedMoraleDiceType = moraleDiceType;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    final countField = find.byKey(const Key('moraleDiceCountField'));
    await tester.ensureVisible(countField);
    await tester.enterText(countField, '3');
    await tester.pumpAndSettle();

    // Seleciona d6 na seção de Dados de Moral (último chip no diálogo)
    final d6Chip = find.widgetWithText(ChoiceChip, DiceType.d6.displayName).last;
    await tester.ensureVisible(d6Chip);
    await tester.tap(d6Chip);
    await tester.pumpAndSettle();

    expect(find.text('3${DiceType.d6.displayName}'), findsOneWidget);

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(savedMoraleDiceCount, equals(3));
    expect(savedMoraleDiceType, equals(DiceType.d6));
  });

  testWidgets('Deve alternar e salvar a opção de rolar dado automático ao adicionar', (WidgetTester tester) async {
    bool? savedAutoRollOnAdd;

    await tester.pumpWidget(
      buildTestApp(
        buttonText: 'Abrir',
        dialog: SettingsDialog(
          currentSortOrder: SortOrder.ascending,
          currentDiceType: DiceType.d10,
          currentRoundsPerTurn: 10,
          hideMonsterHp: false,
          allowNegativeHp: true,
          autoRollOnAdd: false,
          onSave: (
            order,
            dice,
            moraleDiceCount,
            moraleDiceType,
            rounds,
            roundDurationSeconds,
            explorationTurnDurationSeconds,
            hideHp,
            allowNegativeHp,
            removeDeadMonsters,
            removeDeadCharacters,
            autoRollOnAdd,
          ) {
            savedAutoRollOnAdd = autoRollOnAdd;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Rolar Dado Automático'), findsOneWidget);

    await tester.ensureVisible(find.text('Rolar Dado Automático'));
    await tester.tap(find.text('Rolar Dado Automático'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(savedAutoRollOnAdd, isTrue);
  });

  testWidgets('Deve alternar e salvar a opção de ocultar PV dos monstros', (WidgetTester tester) async {
    bool? savedHideMonsterHp;

    await tester.pumpWidget(
      buildTestApp(
        buttonText: 'Abrir',
        dialog: SettingsDialog(
          currentSortOrder: SortOrder.ascending,
          currentDiceType: DiceType.d10,
          currentRoundsPerTurn: 10,
          hideMonsterHp: false,
          allowNegativeHp: true,
          onSave: (
            order,
            dice,
            moraleDiceCount,
            moraleDiceType,
            rounds,
            roundDurationSeconds,
            explorationTurnDurationSeconds,
            hideHp,
            allowNegativeHp,
            removeDeadMonsters,
            removeDeadCharacters,
            autoRollOnAdd,
          ) {
            savedHideMonsterHp = hideHp;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Ocultar PV dos Monstros'), findsOneWidget);

    await tester.ensureVisible(find.text('Ocultar PV dos Monstros'));
    await tester.tap(find.text('Ocultar PV dos Monstros'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(savedHideMonsterHp, isTrue);
  });

  testWidgets('Deve alternar e salvar limite de morte e comportamento ao morrer', (WidgetTester tester) async {
    bool? savedAllowNegativeHp;
    bool? savedRemoveDeadMonsters;
    bool? savedRemoveDeadCharacters;

    await tester.pumpWidget(
      buildTestApp(
        buttonText: 'Abrir',
        dialog: SettingsDialog(
          currentSortOrder: SortOrder.ascending,
          currentDiceType: DiceType.d10,
          currentRoundsPerTurn: 10,
          hideMonsterHp: false,
          allowNegativeHp: true,
          removeDeadMonsters: false,
          removeDeadCharacters: false,
          onSave: (
            order,
            dice,
            moraleDiceCount,
            moraleDiceType,
            rounds,
            roundDurationSeconds,
            explorationTurnDurationSeconds,
            hideHp,
            allowNegativeHp,
            removeDeadMonsters,
            removeDeadCharacters,
            autoRollOnAdd,
          ) {
            savedAllowNegativeHp = allowNegativeHp;
            savedRemoveDeadMonsters = removeDeadMonsters;
            savedRemoveDeadCharacters = removeDeadCharacters;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('0 PV'));
    await tester.tap(find.text('0 PV'));
    await tester.pumpAndSettle();

    final removeButtons = find.text('Remover da lista');
    expect(removeButtons, findsNWidgets(2));

    await tester.ensureVisible(removeButtons.first);
    await tester.tap(removeButtons.first);
    await tester.pumpAndSettle();

    await tester.ensureVisible(removeButtons.last);
    await tester.tap(removeButtons.last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(savedAllowNegativeHp, isFalse);
    expect(savedRemoveDeadMonsters, isTrue);
    expect(savedRemoveDeadCharacters, isTrue);
  });
}