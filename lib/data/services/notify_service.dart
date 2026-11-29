import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/utils/http_utils.dart';
import '../models/broadcast.dart';

class NotifyException implements Exception {
  const NotifyException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BroadcastResult {
  const BroadcastResult({required this.sent, required this.failed});

  final int sent;
  final int failed;
}

/// Fala com o servidor de notificações (pasta `server/`, publicado na Vercel).
/// Cada pedido leva o token de sessão do Firebase, que o servidor valida.
class NotifyService {
  NotifyService({http.Client? client, FirebaseAuth? auth})
      : _client = client ?? http.Client(),
        _auth = auth ?? FirebaseAuth.instance;

  final http.Client _client;
  final FirebaseAuth _auth;

  /// Pede ao servidor que avise sobre o estado atual de um pedido de adoção
  /// (novo, aprovado, rejeitado, concluído ou cancelado). Se o servidor estiver
  /// em baixo a ação do utilizador não falha: só se perde a notificação.
  Future<void> requestChanged(String requestId) async {
    try {
      await _post('/api/notify', {'requestId': requestId});
    } catch (_) {}
  }

  /// Notificação do administrador a todos ou a um perfil.
  Future<BroadcastResult> broadcast({
    required String title,
    required String message,
    required BroadcastAudience audience,
  }) async {
    final response = await _post('/api/broadcast', {
      'title': title,
      'message': message,
      'audience': audience.name,
    });
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return BroadcastResult(
      sent: (data['sent'] as num?)?.toInt() ?? 0,
      failed: (data['failed'] as num?)?.toInt() ?? 0,
    );
  }

  /// Testa a ligação ao servidor e diz o que falta configurar.
  Future<String> checkConnection() async {
    if (!AppConfig.notifyConfigured) {
      return 'Ainda não preencheste o endereço do servidor em '
          'lib/core/config/app_config.dart (notifyBaseUrl).';
    }
    try {
      final response = await _client
          .get(Uri.parse('${AppConfig.notifyBaseUrl}/api/health'))
          .timeout(const Duration(seconds: 25));
      return describeServerCheck(response.statusCode, response.body);
    } on TimeoutException {
      return 'O servidor demorou demasiado a responder. Pode estar a arrancar: '
          'tenta outra vez dentro de instantes.';
    } catch (_) {
      return 'Sem ligação ao servidor. Verifica a internet e o endereço em '
          'app_config.dart (tem de começar por https:// e não ter barra no fim).';
    }
  }

  Future<http.Response> _post(String path, Map<String, dynamic> body) async {
    if (!AppConfig.notifyConfigured) {
      throw const NotifyException(
        'O servidor de notificações não está configurado (ver lib/core/config/app_config.dart).',
      );
    }
    final token = await _auth.currentUser?.getIdToken();
    if (token == null) throw const NotifyException('Sem sessão iniciada.');

    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('${AppConfig.notifyBaseUrl}$path'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const NotifyException(
        'O servidor demorou demasiado a responder. Tenta outra vez.',
      );
    } catch (_) {
      throw const NotifyException(
        'Sem ligação ao servidor de notificações. Usa "Testar ligação ao servidor" para ver o que falta.',
      );
    }

    if (response.statusCode != 200) {
      throw NotifyException(httpErrorMessage(response.statusCode, response.body));
    }
    return response;
  }
}
