import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/auth_providers.dart';
import '../router/app_router.dart';
import '../settings/settings_providers.dart';
import 'notification_route.dart';

/// Chave do ScaffoldMessenger da app, para mostrar avisos mesmo fora de um
/// ecrã (por exemplo, quando chega uma notificação com a app aberta).
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Regista o dispositivo no FCM e reage às notificações recebidas.
///
/// Usa o token de registo (`getToken`, `onTokenRefresh`, `deleteToken`). Estas
/// funções estão marcadas como obsoletas nas versões mais recentes do
/// firebase_messaging, que preferem o registo por Firebase Installation ID
/// (`register`/`onRegistered`). Mantêm-se porque o servidor envia para o token
/// de registo, e o `// ignore` abaixo evita o aviso do `flutter analyze`.
class PushService {
  PushService({FirebaseMessaging? messaging, FirebaseFirestore? firestore})
      : _messaging = messaging ?? FirebaseMessaging.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;
  final List<StreamSubscription<Object?>> _subs = [];
  int _generation = 0;

  /// Pede permissão, guarda o token em `users/{uid}.fcmToken` e passa a ouvir
  /// as notificações.
  Future<void> enable(
    String uid, {
    required void Function(String route) onOpen,
    required void Function(RemoteMessage message) onForeground,
  }) async {
    final generation = ++_generation;
    await _cancel();
    try {
      final settings = await _messaging.requestPermission();
      if (generation != _generation) return;
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (generation != _generation) return;
      if (token != null) await _saveToken(uid, token);

      _subs
        // ignore: deprecated_member_use
        ..add(_messaging.onTokenRefresh.listen((t) => _saveToken(uid, t)))
        ..add(FirebaseMessaging.onMessage.listen(onForeground))
        ..add(FirebaseMessaging.onMessageOpenedApp.listen((m) => _open(m, onOpen)));

      // Notificação que abriu a app quando estava fechada
      final initial = await _messaging.getInitialMessage();
      if (generation == _generation && initial != null) _open(initial, onOpen);
    } catch (_) {
      // Sem Google Play Services, sem rede, etc.: a app continua a funcionar.
    }
  }

  /// O utilizador desligou as notificações: apaga o token e deixa de ouvir.
  Future<void> disable(String uid) async {
    _generation++;
    await _cancel();
    try {
      await _db
          .collection('users')
          .doc(uid)
          .update({'fcmToken': FieldValue.delete()});
      // ignore: deprecated_member_use
      await _messaging.deleteToken();
    } catch (_) {}
  }

  void dispose() {
    _generation++;
    unawaited(_cancel());
  }

  Future<void> _cancel() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }

  Future<void> _saveToken(String uid, String token) async {
    try {
      await _db.collection('users').doc(uid).update({'fcmToken': token});
    } catch (_) {}
  }

  void _open(RemoteMessage message, void Function(String route) onOpen) {
    final route = routeFromMessageData(message.data);
    if (route != null) onOpen(route);
  }
}

final pushServiceProvider = Provider<PushService>((ref) {
  final service = PushService();
  ref.onDispose(service.dispose);
  return service;
});

/// Liga as notificações push enquanto houver sessão e o utilizador as tiver
/// ativas nas Definições. Observado pela app em `main.dart`.
final pushSetupProvider = Provider<void>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  final enabled = ref.watch(notificationsEnabledProvider);
  if (user == null) return;

  final service = ref.read(pushServiceProvider);
  if (!enabled) {
    unawaited(service.disable(user.uid));
    return;
  }

  unawaited(
    service.enable(
      user.uid,
      onOpen: (route) => openNotificationRoute(ref, route),
      // Com a app aberta, a notificação chega pela caixa de entrada (inbox_alerts.dart)
      onForeground: (_) {},
    ),
  );
});

/// Abre o ecrã de uma notificação: os separadores com `go`, o resto com `push`.
void openNotificationRoute(Ref ref, String route) {
  final router = ref.read(routerProvider);
  if (isTabRoute(route)) {
    router.go(route);
  } else {
    router.push(route);
  }
}
