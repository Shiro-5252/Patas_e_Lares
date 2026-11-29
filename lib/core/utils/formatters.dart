/// Converte uma idade em meses para texto legível ("8 meses", "1 ano e 2 meses").
String formatAge(int months) {
  if (months < 1) return 'Menos de 1 mês';
  if (months < 12) return '$months ${months == 1 ? 'mês' : 'meses'}';

  final years = months ~/ 12;
  final rest = months % 12;
  final yearsText = '$years ${years == 1 ? 'ano' : 'anos'}';
  if (rest == 0) return yearsText;
  return '$yearsText e $rest ${rest == 1 ? 'mês' : 'meses'}';
}

String _two(int n) => n.toString().padLeft(2, '0');

/// "05/12/2026"
String formatDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

/// "05/12/2026 às 14:30"
String formatDateTime(DateTime d) =>
    '${formatDate(d)} às ${_two(d.hour)}:${_two(d.minute)}';

/// "09:05"
String formatHm(int hour, int minute) => '${_two(hour)}:${_two(minute)}';
