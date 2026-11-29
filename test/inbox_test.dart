import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/notifications/notification_route.dart';
import 'package:patas_e_lares/data/models/app_notification.dart';

AppNotification _n(String id, {DateTime? at, bool read = false}) =>
    AppNotification(id: id, title: id, body: '', createdAt: at, read: read);

void main() {
  group('AppNotification', () {
    test('fromMap lê os campos e usa valores por omissão', () {
      final n = AppNotification.fromMap('n1', {
        'title': 'Pedido aprovado',
        'body': 'O teu pedido foi aprovado.',
        'route': '/adoption/r1',
        'type': 'request',
        'read': true,
        'createdAt': Timestamp.fromDate(DateTime(2026, 11, 28, 10, 30)),
      });
      expect(n.title, 'Pedido aprovado');
      expect(n.route, '/adoption/r1');
      expect(n.read, isTrue);
      expect(n.createdAt, DateTime(2026, 11, 28, 10, 30));

      final empty = AppNotification.fromMap('n2', {});
      expect(empty.read, isFalse);
      expect(empty.route, '/home');
      expect(empty.isBroadcast, isFalse);
    });

    test('avisos do administrador são "broadcast"', () {
      expect(AppNotification.fromMap('n', {'type': 'broadcast'}).isBroadcast, isTrue);
    });
  });

  group('sortNewestFirst', () {
    test('ordena da mais recente para a mais antiga', () {
      final sorted = sortNewestFirst([
        _n('velha', at: DateTime(2026, 1, 1)),
        _n('nova', at: DateTime(2026, 11, 1)),
        _n('meio', at: DateTime(2026, 6, 1)),
      ]);
      expect(sorted.map((n) => n.id), ['nova', 'meio', 'velha']);
    });

    test('as que ainda não têm data ficam no topo', () {
      final sorted = sortNewestFirst([
        _n('antiga', at: DateTime(2020, 1, 1)),
        _n('agora'),
      ]);
      expect(sorted.first.id, 'agora');
    });
  });

  group('isTabRoute', () {
    test('reconhece os separadores da barra inferior', () {
      for (final r in ['/home', '/explore', '/adoptions', '/admin', '/animal/new', '/profile']) {
        expect(isTabRoute(r), isTrue, reason: r);
      }
    });

    test('os outros ecrãs abrem-se com push', () {
      expect(isTabRoute('/adoption/abc'), isFalse);
      expect(isTabRoute('/animal/abc'), isFalse);
      expect(isTabRoute('/notifications'), isFalse);
    });
  });
}
