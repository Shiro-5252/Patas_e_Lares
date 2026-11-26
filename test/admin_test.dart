import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/data/models/admin_stats.dart';
import 'package:patas_e_lares/data/models/app_user.dart';
import 'package:patas_e_lares/features/admin/user_filter.dart';

AppUser _user(
  String name, {
  String? email,
  UserRole role = UserRole.adopter,
  bool blocked = false,
}) =>
    AppUser(
      uid: name,
      role: role,
      name: name,
      email: email ?? '${name.toLowerCase()}@x.pt',
      isBlocked: blocked,
    );

void main() {
  group('AdminStats.fromCounts', () {
    test('utilizadores ativos = total menos bloqueados', () {
      final s = AdminStats.fromCounts(
        totalUsers: 10,
        blockedUsers: 3,
        newUsersLastWeek: 2,
        animals: 5,
        completedAdoptions: 1,
        pendingRequests: 4,
      );
      expect(s.activeUsers, 7);
      expect(s.blockedUsers, 3);
      expect(s.newUsersLastWeek, 2);
    });

    test('nunca devolve utilizadores ativos negativos', () {
      final s = AdminStats.fromCounts(
        totalUsers: 1,
        blockedUsers: 5,
        newUsersLastWeek: 0,
        animals: 0,
        completedAdoptions: 0,
        pendingRequests: 0,
      );
      expect(s.activeUsers, 0);
    });
  });

  group('filterUsers', () {
    final ana = _user('Ana', email: 'ana@iscte-iul.pt');
    final joao = _user('João', role: UserRole.organization);
    final rui = _user('Rui', role: UserRole.admin);
    final eva = _user('Eva', blocked: true);
    final all = [ana, joao, rui, eva];

    test('sem filtros devolve todos', () {
      expect(filterUsers(all), hasLength(4));
    });

    test('filtra por perfil', () {
      final r = filterUsers(all, role: UserRole.organization);
      expect(r.map((u) => u.name), ['João']);
    });

    test('só bloqueados', () {
      final r = filterUsers(all, onlyBlocked: true);
      expect(r.map((u) => u.name), ['Eva']);
    });

    test('pesquisa por nome sem acentos e por email', () {
      expect(filterUsers(all, query: 'joao').map((u) => u.name), ['João']);
      expect(filterUsers(all, query: 'iscte').map((u) => u.name), ['Ana']);
    });
  });
}
