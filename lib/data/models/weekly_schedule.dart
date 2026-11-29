enum Weekday {
  mon,
  tue,
  wed,
  thu,
  fri,
  sat,
  sun;

  /// "Seg", "Ter"… (usado no resumo do horário)
  String get shortLabel => switch (this) {
        Weekday.mon => 'Seg',
        Weekday.tue => 'Ter',
        Weekday.wed => 'Qua',
        Weekday.thu => 'Qui',
        Weekday.fri => 'Sex',
        Weekday.sat => 'Sáb',
        Weekday.sun => 'Dom',
      };

  /// "Segunda", "Terça"… (usado no editor)
  String get mediumLabel => switch (this) {
        Weekday.mon => 'Segunda',
        Weekday.tue => 'Terça',
        Weekday.wed => 'Quarta',
        Weekday.thu => 'Quinta',
        Weekday.fri => 'Sexta',
        Weekday.sat => 'Sábado',
        Weekday.sun => 'Domingo',
      };

  /// "Segunda-feira"… (usado nas mensagens de erro)
  String get label => switch (this) {
        Weekday.mon => 'Segunda-feira',
        Weekday.tue => 'Terça-feira',
        Weekday.wed => 'Quarta-feira',
        Weekday.thu => 'Quinta-feira',
        Weekday.fri => 'Sexta-feira',
        Weekday.sat => 'Sábado',
        Weekday.sun => 'Domingo',
      };
}

final _hmPattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

/// Horário de um dia: abre e fecha, em "HH:mm".
class DayHours {
  const DayHours(this.open, this.close);

  final String open;
  final String close;

  /// "09:00-18:00" -> DayHours, ou null se o texto não for válido.
  static DayHours? tryParse(Object? value) {
    if (value is! String) return null;
    final parts = value.split('-');
    if (parts.length != 2) return null;
    if (!_hmPattern.hasMatch(parts[0]) || !_hmPattern.hasMatch(parts[1])) {
      return null;
    }
    return DayHours(parts[0], parts[1]);
  }

  String encode() => '$open-$close';

  /// A hora de fecho tem de ser depois da de abertura ("HH:mm" compara-se como texto).
  bool get isValid => open.compareTo(close) < 0;

  String get label => '$open–$close';

  @override
  bool operator ==(Object other) =>
      other is DayHours && other.open == open && other.close == close;

  @override
  int get hashCode => Object.hash(open, close);
}

/// Horário de atendimento por dia da semana. Os dias sem entrada estão fechados.
///
/// No Firestore guarda-se em `users.openingHours` como um mapa:
/// `{ "mon": "09:00-18:00", "sat": "10:00-13:00" }`.
class WeeklySchedule {
  const WeeklySchedule([this.days = const {}]);

  final Map<Weekday, DayHours> days;

  bool get isEmpty => days.isEmpty;

  factory WeeklySchedule.fromMap(Map<dynamic, dynamic> map) {
    final days = <Weekday, DayHours>{};
    for (final day in Weekday.values) {
      final hours = DayHours.tryParse(map[day.name]);
      if (hours != null) days[day] = hours;
    }
    return WeeklySchedule(days);
  }

  Map<String, String> toMap() => {
        for (final day in Weekday.values)
          if (days[day] != null) day.name: days[day]!.encode(),
      };

  /// Cópia com o horário de um dia alterado (null = fechado).
  WeeklySchedule withDay(Weekday day, DayHours? hours) {
    final next = {...days};
    if (hours == null) {
      next.remove(day);
    } else {
      next[day] = hours;
    }
    return WeeklySchedule(next);
  }

  /// Uma linha por conjunto de dias seguidos com o mesmo horário,
  /// por exemplo ["Seg–Sex 09:00–18:00", "Sáb 10:00–13:00"].
  List<String> summaryLines() {
    final all = Weekday.values;
    final lines = <String>[];
    var i = 0;
    while (i < all.length) {
      final hours = days[all[i]];
      if (hours == null) {
        i++;
        continue;
      }
      var j = i;
      while (j + 1 < all.length && days[all[j + 1]] == hours) {
        j++;
      }
      final range = i == j
          ? all[i].shortLabel
          : '${all[i].shortLabel}–${all[j].shortLabel}';
      lines.add('$range ${hours.label}');
      i = j + 1;
    }
    return lines;
  }

  /// Mensagem de erro, ou null se o horário for válido.
  String? validate() {
    if (days.isEmpty) return 'Escolhe pelo menos um dia de atendimento';
    for (final entry in days.entries) {
      if (!entry.value.isValid) {
        return '${entry.key.label}: a hora de fecho tem de ser depois da de abertura';
      }
    }
    return null;
  }
}
