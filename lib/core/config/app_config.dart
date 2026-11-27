/// Configuração dos serviços gratuitos usados pela app.
///
/// Estes valores NÃO são segredos (aparecem em qualquer app que use estes
/// serviços). Os segredos, como a chave da service account do Firebase, ficam
/// só nas variáveis de ambiente do servidor e nunca neste repositório.
abstract class AppConfig {
  /// Cloudinary (fotografias). Painel do Cloudinary → "Cloud name".
  static const cloudinaryCloudName = 'SEU_CLOUD_NAME';

  /// Nome do "upload preset" não assinado (Settings → Upload → Upload presets).
  static const cloudinaryUploadPreset = 'SEU_UPLOAD_PRESET';

  /// Endereço do servidor de notificações publicado na Vercel (pasta `server/`).
  static const notifyBaseUrl = 'https://SEU-PROJETO.vercel.app';

  /// Um valor ainda por preencher (começa por SEU_ ou SEU-).
  static bool isPlaceholder(String value) =>
      value.contains('SEU_') || value.contains('SEU-');

  static bool get cloudinaryConfigured =>
      !isPlaceholder(cloudinaryCloudName) && !isPlaceholder(cloudinaryUploadPreset);

  static bool get notifyConfigured => !isPlaceholder(notifyBaseUrl);
}
