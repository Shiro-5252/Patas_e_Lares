/// Validadores de formulários (devolvem null se o valor for válido).
/// Estão separados da UI para poderem ser testados com testes unitários.
abstract class Validators {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'O nome é obrigatório';
    if (v.length < 2) return 'O nome deve ter pelo menos 2 caracteres';
    if (v.length > 80) return 'O nome deve ter no máximo 80 caracteres';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'O email é obrigatório';
    if (!_emailRegex.hasMatch(v)) return 'Email inválido';
    return null;
  }

  /// O Firebase Authentication exige no mínimo 6 caracteres.
  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'A password é obrigatória';
    if (value.length < 6) return 'A password deve ter pelo menos 6 caracteres';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Confirma a password';
    if (value != original) return 'As passwords não coincidem';
    return null;
  }

  /// Texto obrigatório, com tamanho mínimo opcional.
  static String? requiredText(
      String? value,
      String emptyMessage, {
        int minLength = 1,
      }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return emptyMessage;
    if (v.length < minLength) return 'Escreve pelo menos $minLength caracteres';
    return null;
  }

  /// Telefone opcional: vazio é válido; caso contrário 9 a 15 dígitos
  /// (aceita espaços, parênteses, hífenes e um + inicial).
  static String? phoneOptional(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final digits = v.replaceAll(RegExp(r'[\s().-]'), '');
    if (!RegExp(r'^\+?\d{9,15}$').hasMatch(digits)) {
      return 'Telefone inválido (9 a 15 dígitos)';
    }
    return null;
  }

  /// Idade em meses: inteiro entre 0 e 360.
  static String? ageMonths(String? value) {
    final n = int.tryParse(value?.trim() ?? '');
    if (n == null) return 'Indica a idade em meses (número inteiro)';
    if (n < 0 || n > 360) return 'A idade deve estar entre 0 e 360 meses';
    return null;
  }
}
