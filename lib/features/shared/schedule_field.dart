import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/weekly_schedule.dart';

/// Campo de formulário para o horário de atendimento: um interruptor por dia
/// da semana e, nos dias abertos, a hora de abertura e a de fecho.
class ScheduleFormField extends FormField<WeeklySchedule> {
  ScheduleFormField({
    super.key,
    required WeeklySchedule initialValue,
    required ValueChanged<WeeklySchedule> onChanged,
  }) : super(
          initialValue: initialValue,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) => (value ?? const WeeklySchedule()).validate(),
          builder: (state) => _ScheduleEditor(
            schedule: state.value ?? const WeeklySchedule(),
            errorText: state.errorText,
            onChanged: (s) {
              state.didChange(s);
              onChanged(s);
            },
          ),
        );
}

const _defaultHours = DayHours('09:00', '18:00');

class _ScheduleEditor extends StatelessWidget {
  const _ScheduleEditor({
    required this.schedule,
    required this.onChanged,
    this.errorText,
  });

  final WeeklySchedule schedule;
  final ValueChanged<WeeklySchedule> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Horário de atendimento',
                style: theme.textTheme.titleSmall,
              ),
            ),
            TextButton(
              onPressed: () => onChanged(
                const WeeklySchedule({
                  Weekday.mon: _defaultHours,
                  Weekday.tue: _defaultHours,
                  Weekday.wed: _defaultHours,
                  Weekday.thu: _defaultHours,
                  Weekday.fri: _defaultHours,
                }),
              ),
              child: const Text('Seg–Sex, 9h–18h'),
            ),
          ],
        ),
        for (final day in Weekday.values)
          _DayRow(
            day: day,
            hours: schedule.days[day],
            onChanged: (h) => onChanged(schedule.withDay(day, h)),
          ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.hours,
    required this.onChanged,
  });

  final Weekday day;
  final DayHours? hours;
  final ValueChanged<DayHours?> onChanged;

  TimeOfDay _parse(String hm) => TimeOfDay(
        hour: int.parse(hm.substring(0, 2)),
        minute: int.parse(hm.substring(3, 5)),
      );

  Future<void> _pick(BuildContext context, DayHours current, bool isOpen) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _parse(isOpen ? current.open : current.close),
    );
    if (picked == null) return;
    final text = formatHm(picked.hour, picked.minute);
    onChanged(
      isOpen ? DayHours(text, current.close) : DayHours(current.open, text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = hours;
    const compact = VisualDensity.compact;
    return Row(
      children: [
        Switch(
          value: current != null,
          onChanged: (on) => onChanged(on ? _defaultHours : null),
        ),
        SizedBox(width: 78, child: Text(day.mediumLabel)),
        if (current == null)
          Text('Fechado', style: Theme.of(context).textTheme.bodySmall)
        else ...[
          OutlinedButton(
            style: OutlinedButton.styleFrom(visualDensity: compact),
            onPressed: () => _pick(context, current, true),
            child: Text(current.open),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text('–'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(visualDensity: compact),
            onPressed: () => _pick(context, current, false),
            child: Text(current.close),
          ),
        ],
      ],
    );
  }
}
