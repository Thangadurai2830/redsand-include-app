import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/chat/data/datasources/chat_remote_data_source.dart';
import 'package:flutter_app/features/user/chat/data/repositories/chat_repository_impl.dart';

class MockChatRemoteDataSource extends Mock implements ChatRemoteDataSource {}

void main() {
  late ChatRepositoryImpl repository;
  late MockChatRemoteDataSource mockDataSource;

  setUp(() {
    mockDataSource = MockChatRemoteDataSource();
    repository = ChatRepositoryImpl(remoteDataSource: mockDataSource);
  });

  group('ChatRepositoryImpl', () {
    test('getOrCreateRoom returns roomId on success', () async {
      when(() => mockDataSource.getOrCreateRoom(any(), any()))
          .thenAnswer((_) async => 'room-1');
      final result = await repository.getOrCreateRoom('user-2', null);
      expect(result, const Right('room-1'));
    });

    test('getOrCreateRoom returns NetworkFailure on error', () async {
      when(() => mockDataSource.getOrCreateRoom(any(), any()))
          .thenThrow(const NetworkFailure());
      final result = await repository.getOrCreateRoom('user-2', null);
      expect(result.isLeft(), true);
    });
  });
}
