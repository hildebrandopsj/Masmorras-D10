import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:masmorra_d10/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('MyApp carrega tela inicial de combate', (WidgetTester tester) async {
    // Chama a classe MyApp() corretamente configurada no main.dart
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Verifica a presença do título da aplicação
    expect(find.text('Masmorra D10'), findsWidgets);
  });
}