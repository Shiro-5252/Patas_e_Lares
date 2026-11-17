import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kThemeModeKey = 'theme_mode';
const kNotificationsKey = 'notifications_enabled';

/// Instância do SharedPreferences, criada no `main()` antes de arrancar a app
/// (assim o tema guardado é aplicado logo no primeiro frame, sem "piscar").
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider tem de ser sobreposto no main()',
  ),
);

/// Converte o texto guardado em preferências para o ThemeMode.
ThemeMode themeModeFromString(String? value) => switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

/// Tema da app (sistema, claro ou escuro), guardado neste dispositivo.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => themeModeFromString(
        ref.watch(sharedPreferencesProvider).getString(kThemeModeKey),
      );

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(sharedPreferencesProvider).setString(kThemeModeKey, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Preferência de receber notificações, guardada neste dispositivo.
/// Será usada quando as notificações push (FCM) estiverem ativas.
class NotificationsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).getBool(kNotificationsKey) ?? true;

  Future<void> set(bool enabled) async {
    state = enabled;
    await ref.read(sharedPreferencesProvider).setBool(kNotificationsKey, enabled);
  }
}

final notificationsEnabledProvider =
    NotifierProvider<NotificationsEnabledNotifier, bool>(
  NotificationsEnabledNotifier.new,
);
