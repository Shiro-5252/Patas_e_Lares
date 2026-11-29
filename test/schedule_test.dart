import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/formatters.dart';
import 'package:patas_e_lares/data/models/app_user.dart';
import 'package:patas_e_lares/data/models/weekly_schedule.dart';

void main() {
  group('DayHours', () {
    test('lê horas válidas', () {
      final h = DayHours.tryParse('09:00-18:30');
      expect(h, const DayHours('09:00', '18:30'));
      expect(h!.encode(), '09:00-18:30');
    });

    test('recusa textos inválidos', () {
      expect(DayHours.tryParse('9:00-18:00'), isNull);
      expect(DayHours.tryParse('25:00-26:00'), isNull);
      expect(DayHours.tryParse('09:00'), isNull);
      expect(DayHours.tryParse(42), isNull);
    });

    test('o fecho tem de ser depois da abertura', () {
      expect(const DayHours('09:00', '18:00').isValid, isTrue);
      expect(const DayHours('18:00', '09:00').isValid, isFalse);
      expect(const DayHours('09:00', '09:00').isValid, isFalse);
    });
  });

  group('WeeklySchedule', () {
    test('toMap e fromMap são inversas e ignoram dias fechados', () {
      const schedule = WeeklySchedule({
        Weekday.mon: DayHours('09:00', '18:00'),
        Weekday.sat: DayHours('10:00', '13:00'),
      });
      final map = schedule.toMap();
      expect(map, {'mon': '09:00-18:00', 'sat': '10:00-13:00'});
      expect(WeeklySchedule.fromMap(map).days, schedule.days);
    });

    test('o resumo junta dias seguidos com o mesmo horário', () {
      const hours = DayHours('09:00', '18:00');
      const schedule = WeeklySchedule({
        Weekday.mon: hours,
        Weekday.tue: hours,
        Weekday.wed: hours,
        Weekday.thu: hours,
        Weekday.fri: hours,
        Weekday.sat: DayHours('10:00', '13:00'),
      });
      expect(schedule.summaryLines(), ['Seg–Sex 09:00–18:00', 'Sáb 10:00–13:00']);
    });

    test('dias separados ou com horas diferentes ficam em linhas diferentes', () {
      const schedule = WeeklySchedule({
        Weekday.mon: DayHours('09:00', '12:00'),
        Weekday.wed: DayHours('09:00', '12:00'),
        Weekday.thu: DayHours('14:00', '18:00'),
      });
      expect(schedule.summaryLines(), [
        'Seg 09:00–12:00',
        'Qua 09:00–12:00',
        'Qui 14:00–18:00',
      ]);
    });

    test('validate exige pelo menos um dia e horas coerentes', () {
      expect(const WeeklySchedule().validate(), isNotNull);
      expect(
        const WeeklySchedule({Weekday.tue: DayHours('18:00', '09:00')}).validate(),
        contains('Terça-feira'),
      );
      expect(
        const WeeklySchedule({Weekday.tue: DayHours('09:00', '18:00')}).validate(),
        isNull,
      );
    });

    test('withDay acrescenta e remove dias', () {
      var s = const WeeklySchedule();
      s = s.withDay(Weekday.fri, const DayHours('09:00', '17:00'));
      expect(s.days.keys, [Weekday.fri]);
      s = s.withDay(Weekday.fri, null);
      expect(s.isEmpty, isTrue);
    });
  });

  group('AppUser e o horário', () {
    test('lê o horário em formato de mapa', () {
      final user = AppUser.fromMap('u1', {
        'openingHours': {'mon': '09:00-18:00', 'tue': '09:00-18:00'},
      });
      expect(user.schedule.days.length, 2);
      expect(user.openingHoursDisplay, 'Seg–Ter 09:00–18:00');
    });

    test('mantém compatibilidade com o texto antigo', () {
      final user = AppUser.fromMap('u1', {'openingHours': 'Seg–Sex, 9h–18h'});
      expect(user.schedule.isEmpty, isTrue);
      expect(user.openingHoursDisplay, 'Seg–Sex, 9h–18h');
    });

    test('toMap guarda o mapa quando há horário por dia', () {
      const user = AppUser(
        uid: 'u1',
        role: UserRole.organization,
        name: 'Associação X',
        email: 'x@x.pt',
        schedule: WeeklySchedule({Weekday.sat: DayHours('10:00', '13:00')}),
      );
      expect(user.toMap()['openingHours'], {'sat': '10:00-13:00'});
    });
  });

  test('formatHm acrescenta zeros à esquerda', () {
    expect(formatHm(9, 5), '09:05');
    expect(formatHm(18, 30), '18:30');
  });
}
