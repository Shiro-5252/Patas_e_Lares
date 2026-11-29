import 'dart:math' as math;

/// Número máximo de fotografias por animal.
const kMaxAnimalPhotos = 5;

/// Extensão normalizada de um ficheiro de imagem (jpg, png ou webp).
String imageExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot < 0 || dot == fileName.length - 1) return 'jpg';
  final ext = fileName.substring(dot + 1).toLowerCase();
  if (ext == 'jpeg' || ext == 'jpg') return 'jpg';
  if (ext == 'png' || ext == 'webp') return ext;
  return 'jpg';
}

/// Tipo MIME a enviar para o Storage (as regras só aceitam `image/*`).
String imageContentType(String fileName) => switch (imageExtension(fileName)) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

/// Quantas fotografias ainda se podem acrescentar.
int remainingPhotoSlots(int current, {int max = kMaxAnimalPhotos}) =>
    math.max(0, max - current);
