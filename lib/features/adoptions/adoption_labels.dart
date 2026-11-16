import '../../data/models/adoption_request.dart';

extension AdoptionStatusLabel on AdoptionStatus {
  String get label => switch (this) {
        AdoptionStatus.pending => 'Pendente',
        AdoptionStatus.approved => 'Aprovado',
        AdoptionStatus.rejected => 'Rejeitado',
        AdoptionStatus.completed => 'Concluído',
        AdoptionStatus.cancelled => 'Cancelado',
      };
}
