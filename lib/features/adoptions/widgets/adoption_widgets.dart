import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/adoption_request.dart';
import '../adoption_labels.dart';

class AdoptionStatusChip extends StatelessWidget {
  const AdoptionStatusChip(this.status, {super.key});

  final AdoptionStatus status;

  Color get _color => switch (status) {
        AdoptionStatus.pending => Colors.orange,
        AdoptionStatus.approved => Colors.green,
        AdoptionStatus.rejected => Colors.red,
        AdoptionStatus.completed => Colors.teal,
        AdoptionStatus.cancelled => Colors.grey,
      };

  IconData get _icon => switch (status) {
        AdoptionStatus.pending => Icons.hourglass_top,
        AdoptionStatus.approved => Icons.check_circle_outline,
        AdoptionStatus.rejected => Icons.cancel_outlined,
        AdoptionStatus.completed => Icons.favorite,
        AdoptionStatus.cancelled => Icons.block,
      };

  @override
  Widget build(BuildContext context) => Chip(
        avatar: Icon(_icon, size: 18, color: _color),
        label: Text(status.label),
        visualDensity: VisualDensity.compact,
      );
}

/// Cartão de um pedido nas listas.
class AdoptionCard extends StatelessWidget {
  const AdoptionCard({super.key, required this.request});

  final AdoptionRequest request;

  @override
  Widget build(BuildContext context) {
    final created = request.createdAt == null
        ? 'A enviar…'
        : 'Pedido de ${formatDate(request.createdAt!)}';
    final pickup = request.status == AdoptionStatus.approved &&
            request.pickupDate != null
        ? 'Recolha: ${formatDateTime(request.pickupDate!)}'
        : null;

    return Card(
      child: ListTile(
        onTap: () => context.push('/adoption/${request.id}'),
        leading: _Thumb(url: request.animalPhotoUrl),
        title: Text(request.animalName),
        subtitle: Text([created, ?pickup].join('\n')),
        isThreeLine: pickup != null,
        trailing: AdoptionStatusChip(request.status),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.pets)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 56,
        height: 56,
        child: url == null
            ? placeholder
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// Campo para escolher data e hora (opcionalmente limpo).
class DateTimeSelector extends StatelessWidget {
  const DateTimeSelector({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.helperText,
    this.errorText,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String? helperText;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    var initial = value ?? now.add(const Duration(days: 1));
    if (initial.isBefore(now)) initial = now;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;

    onChanged(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => _pick(context),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            helperText: helperText,
            errorText: errorText,
            border: const OutlineInputBorder(),
            suffixIcon: value == null
                ? const Icon(Icons.event)
                : IconButton(
                    tooltip: 'Limpar',
                    icon: const Icon(Icons.clear),
                    onPressed: () => onChanged(null),
                  ),
          ),
          child: Text(
            value == null ? 'Escolher data e hora' : formatDateTime(value!),
          ),
        ),
      );
}
