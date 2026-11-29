import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/image_utils.dart';

void main() {
  group('imageExtension', () {
    test('normaliza jpeg e maiúsculas', () {
      expect(imageExtension('FOTO.JPEG'), 'jpg');
      expect(imageExtension('a.jpg'), 'jpg');
    });

    test('mantém png e webp', () {
      expect(imageExtension('a.png'), 'png');
      expect(imageExtension('a.webp'), 'webp');
    });

    test('sem extensão ou desconhecida usa jpg', () {
      expect(imageExtension('foto'), 'jpg');
      expect(imageExtension('foto.'), 'jpg');
      expect(imageExtension('foto.heic'), 'jpg');
    });
  });

  group('imageContentType', () {
    test('devolve sempre um tipo image/*', () {
      expect(imageContentType('a.png'), 'image/png');
      expect(imageContentType('a.webp'), 'image/webp');
      expect(imageContentType('a.jpg'), 'image/jpeg');
      expect(imageContentType('qualquer'), 'image/jpeg');
    });
  });

  group('remainingPhotoSlots', () {
    test('conta as vagas que restam', () {
      expect(remainingPhotoSlots(0), kMaxAnimalPhotos);
      expect(remainingPhotoSlots(3), kMaxAnimalPhotos - 3);
    });

    test('nunca é negativo', () {
      expect(remainingPhotoSlots(kMaxAnimalPhotos), 0);
      expect(remainingPhotoSlots(kMaxAnimalPhotos + 2), 0);
    });
  });
}
