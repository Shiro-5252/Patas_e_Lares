import '../../data/models/app_user.dart';
import '../animals/animal_filter.dart' show normalizeText;

/// Pesquisa por nome ou email (sem distinguir acentos nem maiúsculas), com
/// filtro opcional por perfil e por contas bloqueadas.
List<AppUser> filterUsers(
  List<AppUser> users, {
  String query = '',
  UserRole? role,
  bool onlyBlocked = false,
}) {
  final q = normalizeText(query.trim());
  return users.where((u) {
    if (role != null && u.role != role) return false;
    if (onlyBlocked && !u.isBlocked) return false;
    if (q.isNotEmpty && !normalizeText('${u.name} ${u.email}').contains(q)) {
      return false;
    }
    return true;
  }).toList();
}
