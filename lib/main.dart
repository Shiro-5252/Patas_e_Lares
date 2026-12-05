import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/notifications/push_service.dart';
import 'core/router/app_router.dart';
import 'core/settings/settings_providers.dart';
import 'features/notifications/inbox_alerts.dart';
import 'firebase_options.dart'; // gerado por `flutterfire configure`

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const PatasELaresApp(),
    ),
  );
}

ThemeData _theme(Brightness brightness) => ThemeData(
      colorSchemeSeed: Colors.teal,
      brightness: brightness,
      useMaterial3: true,
    );

class PatasELaresApp extends ConsumerWidget {
  const PatasELaresApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Notificações push: ligam quando há sessão e a preferência está ativa.
    ref.watch(pushSetupProvider);
    // Notificação do sistema quando chega algo novo com a app aberta.
    ref.watch(inboxAlertsProvider);

    return MaterialApp.router(
      title: 'Patas & Lares',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootMessengerKey,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
