import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/contact/data/datasources/contact_remote_data_source.dart';
import 'package:flutter_app/features/user/contact/data/repositories/contact_repository_impl.dart';
import 'package:flutter_app/features/user/contact/domain/entities/revealed_contact_entity.dart';

class MockContactRemoteDataSource extends Mock implements ContactRemoteDataSource {}

void main() {
  late ContactRepositoryImpl repository;
  late MockContactRemoteDataSource mockDataSource;

  setUp(() {
    mockDataSource = MockContactRemoteDataSource();
    repository = ContactRepositoryImpl(remoteDataSource: mockDataSource);
  });

  group('ContactRepositoryImpl', () {
    const tContact = RevealedContactEntity(
      ownerId: 'owner-1', ownerName: 'Test Owner',
      email: 'owner@test.com', phone: '+91-9876543210',
    );

    test('revealContact returns contact on success', () async {
      when(() => mockDataSource.revealContact(any()))
          .thenAnswer((_) async => tContact);
      final result = await repository.revealContact('listing-1');
      expect(result, const Right(tContact));
    });

    test('revealContact returns NetworkFailure on error', () async {
      when(() => mockDataSource.revealContact(any()))
          .thenThrow(const NetworkFailure());
      final result = await repository.revealContact('listing-1');
      expect(result.isLeft(), true);
    });
  });
}
