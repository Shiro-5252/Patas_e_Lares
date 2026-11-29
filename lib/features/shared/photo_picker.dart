import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Fotografia escolhida pelo utilizador, já em memória e comprimida.
class PickedPhoto {
  const PickedPhoto(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

/// Pergunta se a fotografia vem da câmara ou da galeria (recurso nativo, RC10).
Future<ImageSource?> showImageSourceSheet(BuildContext context) =>
    showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tirar fotografia'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

/// Mostra a escolha câmara/galeria e devolve as fotografias escolhidas
/// (redimensionadas a 1600 px e com qualidade 80, para poupar dados).
Future<List<PickedPhoto>> pickPhotos(
  BuildContext context, {
  int maxCount = 1,
}) async {
  final source = await showImageSourceSheet(context);
  if (source == null) return const [];

  final picker = ImagePicker();
  final List<XFile> files;
  if (source == ImageSource.camera || maxCount == 1) {
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    files = file == null ? const [] : [file];
  } else {
    files = await picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
  }

  final result = <PickedPhoto>[];
  for (final file in files.take(maxCount)) {
    result.add(PickedPhoto(file.name, await file.readAsBytes()));
  }
  return result;
}
