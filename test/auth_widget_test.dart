import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/features/auth/login_screen.dart';
import 'package:patas_e_lares/features/auth/register_screen.dart';

/// Estes testes não tocam no Firebase: só exercitam a validação dos
/// formulários, que acontece antes de qualquer chamada ao backend.
Widget _wrap(Widget child) => ProviderScope(child: MaterialApp(home: child));

void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Login mostra erros de validação com os campos vazios',
      (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_wrap(const LoginScreen()));

    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();

    expect(find.text('O email é obrigatório'), findsOneWidget);
    expect(find.text('A password é obrigatória'), findsOneWidget);
  });

  testWidgets('Registo: escolher Organização muda o rótulo do nome',
      (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_wrap(const RegisterScreen()));

    expect(find.text('Nome'), findsOneWidget);

    await tester.tap(find.text('Organização'));
    await tester.pump();

    expect(find.text('Nome da organização'), findsOneWidget);
  });

  testWidgets('Registo: passwords diferentes mostram erro', (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_wrap(const RegisterScreen()));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ana Silva');
    await tester.enterText(fields.at(1), 'ana@iscte-iul.pt');
    await tester.enterText(fields.at(2), 'abcdef');
    await tester.enterText(fields.at(3), 'abcdeg');

    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pump();

    expect(find.text('As passwords não coincidem'), findsOneWidget);
  });
}
