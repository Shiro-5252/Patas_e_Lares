import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/notifications/notification_route.dart';
import 'package:patas_e_lares/data/models/broadcast.dart';

void main() {
  group('routeFromMessageData', () {
    test('aceita caminhos internos', () {
      expect(routeFromMessageData({'route': '/adoption/abc'}), '/adoption/abc');
    });

    test('ignora quando não há rota ou não é texto', () {
      expect(routeFromMessageData({}), isNull);
      expect(routeFromMessageData({'route': 42}), isNull);
    });

    test('recusa endereços externos', () {
      expect(routeFromMessageData({'route': 'https://exemplo.pt'}), isNull);
      expect(routeFromMessageData({'route': '//exemplo.pt/x'}), isNull);
    });
  });

  group('Broadcast', () {
    test('fromMap lê o estado e as contagens', () {
      final b = Broadcast.fromMap('b1', {
        'title': 'Olá',
        'message': 'Novidades',
        'audience': 'organization',
        'status': 'sent',
        'sentCount': 12,
        'failureCount': 1,
      });
      expect(b.audience, BroadcastAudience.organization);
      expect(b.isSent, isTrue);
      expect(b.sentCount, 12);
      expect(b.failureCount, 1);
    });

    test('destinatários desconhecidos caem para todos e fica pendente', () {
      final b = Broadcast.fromMap('b1', {'audience': 'xyz'});
      expect(b.audience, BroadcastAudience.all);
      expect(b.isPending, isTrue);
    });
  });
}
