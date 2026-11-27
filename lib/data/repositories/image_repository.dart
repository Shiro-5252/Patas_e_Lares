import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/utils/http_utils.dart';

/// Falha ao enviar uma imagem (mensagem já pronta para mostrar ao utilizador).
class ImageUploadException implements Exception {
  const ImageUploadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Upload de imagens para o Cloudinary (plano gratuito, sem cartão).
///
/// A app envia o ficheiro diretamente para o Cloudinary com um "upload preset"
/// não assinado e guarda o URL devolvido no Firestore. Pastas:
///   patas_e_lares/animals/{animalId}   fotografias dos animais
///   patas_e_lares/users/{uid}          fotografia de perfil
class ImageRepository {
  ImageRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String> uploadAnimalPhoto(
    String animalId,
    Uint8List bytes,
    String fileName,
  ) =>
      _upload(bytes, fileName, folder: 'patas_e_lares/animals/$animalId');

  Future<String> uploadProfilePhoto(
    String uid,
    Uint8List bytes,
    String fileName,
  ) =>
      _upload(bytes, fileName, folder: 'patas_e_lares/users/$uid');

  Future<String> _upload(
    Uint8List bytes,
    String fileName, {
    required String folder,
  }) async {
    if (!AppConfig.cloudinaryConfigured) {
      throw const ImageUploadException(
        'O serviço de imagens não está configurado (ver lib/core/config/app_config.dart).',
      );
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConfig.cloudinaryUploadPreset
      ..fields['folder'] = folder
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));

    try {
      final streamed = await _client.send(request).timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode != 200) {
        throw ImageUploadException(
          httpErrorMessage(
            response.statusCode,
            response.body,
            fallback: 'Erro ao enviar a imagem',
          ),
        );
      }

      final data = jsonDecode(response.body);
      final url = data is Map ? data['secure_url'] : null;
      if (url is! String) {
        throw const ImageUploadException('Resposta inválida do serviço de imagens.');
      }
      return url;
    } on ImageUploadException {
      rethrow;
    } catch (_) {
      throw const ImageUploadException(
        'Não foi possível enviar a imagem. Verifica a ligação e tenta novamente.',
      );
    }
  }

  /// O Cloudinary só deixa apagar imagens com a chave secreta da conta, que
  /// não pode estar na app. As imagens antigas ficam na conta (o plano gratuito
  /// chega para este projeto). Mantido para a app não ter de mudar.
  Future<void> deleteByUrl(String url) async {}

  Future<void> deleteAnimalPhotos(String animalId) async {}
}
