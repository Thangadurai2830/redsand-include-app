import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';
import 'package:flutter_app/features/shared/role_selection/data/datasources/role_selection_local_data_source.dart';
import 'package:flutter_app/features/shared/role_selection/data/repositories/role_selection_repository_impl.dart';

class MockRoleSelectionLocalDataSource extends Mock
    implements RoleSelectionLocalDataSource {}

void main() {
  late RoleSelectionRepositoryImpl repository;
  late MockRoleSelectionLocalDataSource mockDataSource;

  setUpAll(() {
    registerFallbackValue(UserRole.user);
  });

  setUp(() {
    mockDataSource = MockRoleSelectionLocalDataSource();
    repository = RoleSelectionRepositoryImpl(dataSource: mockDataSource);
  });

  group('RoleSelectionRepositoryImpl', () {
    test('saveRole returns Right on success', () async {
      when(() => mockDataSource.saveRole(any())).thenAnswer((_) async {});
      final result = await repository.saveSelectedRole(UserRole.owner);
      expect(result, const Right(null));
    });

    test('saveRole returns Left on failure', () async {
      when(() => mockDataSource.saveRole(any()))
          .thenThrow(Exception('disk error'));
      final result = await repository.saveSelectedRole(UserRole.owner);
      expect(result.isLeft(), true);
    });
  });
}
