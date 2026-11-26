import 'dart:math' as math;

/// Indicadores do painel de administração.
class AdminStats {
  const AdminStats({
    required this.activeUsers,
    required this.newUsersLastWeek,
    required this.animals,
    required this.completedAdoptions,
    required this.pendingRequests,
    required this.blockedUsers,
  });

  /// Utilizadores ativos = total de contas menos as bloqueadas.
  factory AdminStats.fromCounts({
    required int totalUsers,
    required int blockedUsers,
    required int newUsersLastWeek,
    required int animals,
    required int completedAdoptions,
    required int pendingRequests,
  }) =>
      AdminStats(
        activeUsers: math.max(0, totalUsers - blockedUsers),
        newUsersLastWeek: newUsersLastWeek,
        animals: animals,
        completedAdoptions: completedAdoptions,
        pendingRequests: pendingRequests,
        blockedUsers: blockedUsers,
      );

  final int activeUsers;
  final int newUsersLastWeek;
  final int animals;
  final int completedAdoptions;
  final int pendingRequests;
  final int blockedUsers;
}
