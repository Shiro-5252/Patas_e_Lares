import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/notifications/notification_route.dart';
import 'package:patas_e_lares/data/models/app_notification.dart';
import 'package:patas_e_lares/features/notifications/inbox_alerts.dart';

final _now = DateTime(2026, 12, 3, 12, 0, 0);

AppNotification _n(String id, {int secondsAgo = 10, bool read = false}) =>
    AppNotification(
      id: id,
      title: id,
      body: '',
      read: read,
      createdAt: _now.subtract(Duration(seconds: secondsAgo)),
    );

void main() {
  group('notificationsToAlert', () {
    test('anuncia as notificações novas por ler', () {
      final r = notificationsToAlert([_n('a')], <String>{}, _now);
      expect(r.map((n) => n.id), ['a']);
    });

    test('ignora as lidas, as antigas e as já anunciadas', () {
      final r = notificationsToAlert(
        [
          _n('lida', read: true),
          _n('antiga', secondsAgo: 3600),
          _n('repetida'),
          _n('nova'),
        ],
        {'repetida'},
        _now,
      );
      expect(r.map((n) => n.id), ['nova']);
    });

    test('ignora as que ainda não têm data', () {
      const semData = AppNotification(id: 'x', title: 'x', body: '');
      expect(notificationsToAlert([semData], <String>{}, _now), isEmpty);
    });

    test('devolve as mais antigas primeiro e no máximo 3 (as mais recentes)', () {
      final all = [
        _n('d', secondsAgo: 5),
        _n('a', secondsAgo: 50),
        _n('c', secondsAgo: 20),
        _n('b', secondsAgo: 30),
      ];
      final r = notificationsToAlert(all, <String>{}, _now);
      expect(r.map((n) => n.id), ['b', 'c', 'd']);
    });
  });

  group('routeFromPayload', () {
    test('aceita caminhos internos', () {
      expect(routeFromPayload('/adoption/abc'), '/adoption/abc');
    });

    test('recusa vazio e endereços externos', () {
      expect(routeFromPayload(null), isNull);
      expect(routeFromPayload('https://exemplo.pt'), isNull);
      expect(routeFromPayload('//exemplo.pt'), isNull);
    });
  });
}
