import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/leads/data/datasources/leads_remote_data_source.dart';
import 'package:flutter_app/features/shared/leads/data/repositories/leads_repository_impl.dart';
import 'package:flutter_app/features/shared/leads/domain/entities/lead_entity.dart';

class MockLeadsRemoteDataSource extends Mock implements LeadsRemoteDataSource {}

void main() {
  late LeadsRepositoryImpl repository;
  late MockLeadsRemoteDataSource mockDataSource;

  setUp(() {
    mockDataSource = MockLeadsRemoteDataSource();
    repository = LeadsRepositoryImpl(remoteDataSource: mockDataSource);
  });

  group('LeadsRepositoryImpl', () {
    const listingId = 'listing-1';
    const tLead = LeadEntity(
      id: 'lead-1', listingId: listingId, status: 'new',
      buyerId: 'buyer-1', score: '', createdAt: '2024-01-01', updatedAt: '2024-01-01',
    );

    test('createLead returns lead on success', () async {
      when(() => mockDataSource.createLead(listingId, message: any(named: 'message')))
          .thenAnswer((_) async => tLead);
      final result = await repository.createLead(listingId);
      expect(result, const Right(tLead));
    });

    test('createLead returns NetworkFailure on error', () async {
      when(() => mockDataSource.createLead(listingId, message: any(named: 'message')))
          .thenThrow(const NetworkFailure());
      final result = await repository.createLead(listingId);
      expect(result.isLeft(), true);
    });
  });
}
