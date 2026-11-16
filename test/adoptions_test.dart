import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/formatters.dart';
import 'package:patas_e_lares/data/adoption_logic.dart';
import 'package:patas_e_lares/data/models/adoption_request.dart';
import 'package:patas_e_lares/data/models/animal.dart';

AdoptionRequest _request(
  String id, {
  String animalId = 'a1',
  AdoptionStatus status = AdoptionStatus.pending,
}) =>
    AdoptionRequest(
      id: id,
      animalId: animalId,
      animalName: 'Bolinha',
      adopterId: 'u1',
      organizationId: 'org1',
      motivationMessage: 'Quero muito adotar',
      status: status,
    );

void main() {
  group('animalStatusAfterDecision', () {
    test('aprovar reserva o animal', () {
      expect(
        animalStatusAfterDecision(
          from: AdoptionStatus.pending,
          to: AdoptionStatus.approved,
        ),
        AnimalStatus.reserved,
      );
    });

    test('concluir marca o animal como adotado', () {
      expect(
        animalStatusAfterDecision(
          from: AdoptionStatus.approved,
          to: AdoptionStatus.completed,
        ),
        AnimalStatus.adopted,
      );
    });

    test('anular uma aprovação liberta o animal', () {
      expect(
        animalStatusAfterDecision(
          from: AdoptionStatus.approved,
          to: AdoptionStatus.rejected,
        ),
        AnimalStatus.available,
      );
    });

    test('rejeitar um pedido pendente não mexe no animal', () {
      expect(
        animalStatusAfterDecision(
          from: AdoptionStatus.pending,
          to: AdoptionStatus.rejected,
        ),
        isNull,
      );
    });
  });

  group('activeRequestForAnimal', () {
    test('encontra o pedido pendente ou aprovado do animal', () {
      final list = [
        _request('r1', status: AdoptionStatus.cancelled),
        _request('r2', status: AdoptionStatus.approved),
        _request('r3', animalId: 'a2'),
      ];
      expect(activeRequestForAnimal(list, 'a1')?.id, 'r2');
    });

    test('ignora pedidos cancelados, rejeitados e concluídos', () {
      final list = [
        _request('r1', status: AdoptionStatus.cancelled),
        _request('r2', status: AdoptionStatus.rejected),
        _request('r3', status: AdoptionStatus.completed),
      ];
      expect(activeRequestForAnimal(list, 'a1'), isNull);
    });
  });

  group('AdoptionRequest', () {
    test('fromMap lê o estado e a data de recolha', () {
      final r = AdoptionRequest.fromMap('r1', {
        'animalName': 'Mia',
        'status': 'approved',
        'pickupDate': Timestamp.fromDate(DateTime(2026, 12, 5, 14, 30)),
      });
      expect(r.status, AdoptionStatus.approved);
      expect(r.pickupDate, DateTime(2026, 12, 5, 14, 30));
    });

    test('estado desconhecido cai para pendente', () {
      final r = AdoptionRequest.fromMap('r1', {'status': 'xyz'});
      expect(r.status, AdoptionStatus.pending);
    });

    test('toMap cria o pedido como pendente', () {
      expect(_request('r1').toMap()['status'], 'pending');
    });
  });

  group('formatDate / formatDateTime', () {
    test('formata datas com zeros à esquerda', () {
      final d = DateTime(2026, 12, 5, 9, 7);
      expect(formatDate(d), '05/12/2026');
      expect(formatDateTime(d), '05/12/2026 às 09:07');
    });
  });
}
