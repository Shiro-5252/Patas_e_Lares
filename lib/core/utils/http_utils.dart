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
