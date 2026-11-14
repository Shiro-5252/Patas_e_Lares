import 'package:cloud_firestore/cloud_firestore.dart';

/// Converte uma String guardada no Firestore para o enum correspondente.
T enumFromName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

DateTime? dateFromTimestamp(Object? value) =>
    value is Timestamp ? value.toDate() : null;

Timestamp? timestampFromDate(DateTime? date) =>
    date == null ? null : Timestamp.fromDate(date);
