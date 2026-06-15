import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/features/shared/leads/domain/entities/lead_entity.dart';
import 'package:flutter_app/features/shared/leads/domain/repositories/leads_repository.dart';
import 'package:flutter_app/features/shared/leads/domain/usecases/create_lead.dart';
import 'package:flutter_app/features/shared/leads/domain/usecases/assign_lead.dart';
import 'package:flutter_app/features/shared/leads/domain/usecases/update_lead_status.dart';

class MockLeadsRepository extends Mock implements LeadsRepository {}

void main() {
  late MockLeadsRepository mockRepo;
  late CreateLead createLead;
  late AssignLead assignLead;
  late UpdateLeadStatus updateLeadStatus;

  setUp(() {
    mockRepo = MockLeadsRepository();
    createLead = CreateLead(mockRepo);
    assignLead = AssignLead(mockRepo);
    updateLeadStatus = UpdateLeadStatus(mockRepo);
  });

  const tLead = LeadEntity(
    id: 'lead-1', listingId: 'listing-1', status: 'new',
    buyerId: 'buyer-1', score: '', createdAt: '2024-01-01', updatedAt: '2024-01-01',
  );

  group('CreateLead', () {
    test('delegates to repository', () async {
      when(() => mockRepo.createLead(any(), message: any(named: 'message')))
          .thenAnswer((_) async => const Right(tLead));
      final result = await createLead('listing-1');
      expect(result, const Right(tLead));
    });
  });

  group('AssignLead', () {
    test('delegates to repository', () async {
      when(() => mockRepo.assignLead(any(), any()))
          .thenAnswer((_) async => const Right(tLead));
      final result = await assignLead('lead-1', 'agent-1');
      expect(result, const Right(tLead));
    });
  });

  group('UpdateLeadStatus', () {
    test('delegates to repository', () async {
      when(() => mockRepo.updateLeadStatus(any(), any(), score: any(named: 'score')))
          .thenAnswer((_) async => const Right(tLead));
      final result = await updateLeadStatus('lead-1', 'contacted');
      expect(result, const Right(tLead));
    });
  });
}
