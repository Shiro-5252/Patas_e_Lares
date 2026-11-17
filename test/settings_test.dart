import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/settings/settings_providers.dart';
import 'package:patas_e_lares/data/models/app_user.dart';
import 'package:patas_e_lares/features/auth/auth_providers.dart';
import 'package:patas_e_lares/features/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _prefs([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return SharedPreferences.getInstance();
}

void main() {
  group('themeModeFromString', () {
    test('converte os valores guardados', () {
      expect(themeModeFromString('light'), ThemeMode.light);
      expect(themeModeFromString('dark'), ThemeMode.dark);
    });

    test('valor desconhecido ou em falta segue o sistema', () {
      expect(themeModeFromString(null), ThemeMode.system);
      expect(themeModeFromString('xyz'), ThemeMode.system);
    });
  });

  group('themeModeProvider', () {
    test('lê o tema guardado ao arrancar', () async {
      final prefs = await _prefs({kThemeModeKey: 'light'});
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.light);
    });

    test('guardar o tema persiste a escolha', () async {
      final prefs = await _prefs();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await container.read(themeModeProvider.notifier).set(ThemeMode.dark);

      expect(container.read(themeModeProvider), ThemeMode.dark);
      expect(prefs.getString(kThemeModeKey), 'dark');
    });
  });

  testWidgets('Definições: escolher “Escuro” altera e guarda o tema',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await _prefs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appUserProvider.overrideWith(
            (ref) => Stream.value(
              const AppUser(
                uid: 'u1',
                role: UserRole.adopter,
                name: 'Ana',
                email: 'ana@iscte-iul.pt',
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Escuro'));
    await tester.pump();

    final container =
        ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(prefs.getString(kThemeModeKey), 'dark');
  });
}
