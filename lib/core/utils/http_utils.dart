import 'dart:convert';

/// Extrai uma mensagem de erro legível de uma resposta HTTP de erro.
///
/// Aceita `{"error": "texto"}` (o nosso servidor) e
/// `{"error": {"message": "texto"}}` (Cloudinary).
String httpErrorMessage(
  int statusCode,
  String body, {
  String fallback = 'Erro do servidor',
}) {
  try {
    final data = jsonDecode(body);
    if (data is Map) {
      final error = data['error'];
      if (error is String && error.isNotEmpty) return error;
      if (error is Map && error['message'] is String) {
        return error['message'] as String;
      }
    }
  } catch (_) {
    // Corpo que não é JSON
  }
  return '$fallback ($statusCode)';
}

/// Explica em português o resultado do teste ao servidor de notificações
/// (`GET /api/health`), para ajudar a perceber o que falta configurar.
String describeServerCheck(int statusCode, String body) {
  if (statusCode == 200) {
    try {
      final data = jsonDecode(body);
      if (data is Map && data['firebaseConfigured'] == true) {
        return 'Ligado ao servidor de notificações.';
      }
      if (data is Map && data['ok'] == true) {
        return 'O servidor responde, mas falta a variável FIREBASE_SERVICE_ACCOUNT '
            'na Vercel (ou está incompleta).';
      }
    } catch (_) {
      // Resposta que não é JSON
    }
    return 'O endereço responde, mas não parece ser o servidor de notificações. '
        'Confirma que o Root Directory do projeto na Vercel é "server".';
  }
  if (statusCode == 401 || statusCode == 403) {
    return 'O servidor recusou o acesso ($statusCode). Na Vercel, desativa a '
        'Deployment Protection ou usa o endereço de produção.';
  }
  if (statusCode == 404) {
    return 'Endereço não encontrado (404). Confirma o endereço em app_config.dart '
        'e se o Root Directory do projeto na Vercel é "server".';
  }
  return 'O servidor respondeu com o código $statusCode.';
}
