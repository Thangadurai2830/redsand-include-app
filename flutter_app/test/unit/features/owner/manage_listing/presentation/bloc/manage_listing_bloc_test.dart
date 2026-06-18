import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_listing_entity.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_listing_status.dart';
import 'package:flutter_app/features/owner/domain/repositories/owner_dashboard_repository.dart';
import 'package:flutter_app/features/owner/domain/usecases/delete_owner_listing.dart';
import 'package:flutter_app/features/owner/domain/usecases/delete_owner_listing_media.dart';
import 'package:flutter_app/features/owner/domain/usecases/update_owner_listing.dart';
import 'package:flutter_app/features/owner/domain/usecases/update_owner_listing_status.dart';
import 'package:flutter_app/features/owner/domain/usecases/upload_owner_listing_media.dart';
import 'package:flutter_app/features/owner/presentation/bloc/manage_listing_bloc.dart';

class _FakeUpdate implements UpdateOwnerListing {
  Either<Failure, OwnerListingEntity>? result;
  _FakeUpdate([this.result]);

  @override
  Future<Either<Failure, OwnerListingEntity>> call(
          UpdateOwnerListingParams params) async =>
      result ?? Right(_listing());

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeUpdateStatus implements UpdateOwnerListingStatus {
  Either<Failure, OwnerListingEntity>? result;
  _FakeUpdateStatus([this.result]);

  @override
  Future<Either<Failure, OwnerListingEntity>> call(
          UpdateOwnerListingStatusParams params) async =>
      result ?? Right(_listing(status: params.status));

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeDelete implements DeleteOwnerListing {
  Either<Failure, void>? result;
  _FakeDelete([this.result]);

  @override
  Future<Either<Failure, void>> call(String listingId) async =>
      result ?? const Right(null);

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeUploadMedia implements UploadOwnerListingMedia {
  @override
  Future<Either<Failure, OwnerListingEntity>> call(
          UploadOwnerListingMediaParams params) async =>
      Right(_listing());

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeDeleteMedia implements DeleteOwnerListingMedia {
  @override
  Future<Either<Failure, void>> call(
          DeleteOwnerListingMediaParams params) async =>
      const Right(null);

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

OwnerListingEntity _listing(
        {OwnerListingStatus status = OwnerListingStatus.approved}) =>
    OwnerListingEntity(
      id: 'l1',
      title: 'Test Listing',
      locality: 'Banjara Hills',
      city: 'Hyderabad',
      price: 20000,
      imageUrl: '',
      bedrooms: 2,
      areaSqft: 1000,
      interestedBuyersCount: 0,
      status: status,
    );

ManageListingBloc _buildBloc({
  Either<Failure, OwnerListingEntity>? update,
  Either<Failure, OwnerListingEntity>? updateStatus,
  Either<Failure, void>? delete,
}) {
  return ManageListingBloc(
    listing: _listing(),
    updateOwnerListing: _FakeUpdate(update),
    updateOwnerListingStatus: _FakeUpdateStatus(updateStatus),
    deleteOwnerListing: _FakeDelete(delete),
    uploadOwnerListingMedia: _FakeUploadMedia(),
    deleteOwnerListingMedia: _FakeDeleteMedia(),
  );
}

void main() {
  group('ManageListingBloc', () {
    test('initial state populated from listing', () {
      final bloc = _buildBloc();
      expect(bloc.state.listingId, 'l1');
      expect(bloc.state.title, 'Test Listing');
      expect(bloc.state.isDirty, isFalse);
      expect(bloc.state.status, ManageListingStatus.idle);
      bloc.close();
    });

    group('ManageListingFieldChanged', () {
      blocTest<ManageListingBloc, ManageListingState>(
        'updates title and marks isDirty',
        build: _buildBloc,
        act: (b) => b.add(const ManageListingFieldChanged(title: 'New Title')),
        expect: () => [
          predicate<ManageListingState>(
              (s) => s.title == 'New Title' && s.isDirty == true),
        ],
      );

      blocTest<ManageListingBloc, ManageListingState>(
        'updates price',
        build: _buildBloc,
        act: (b) => b.add(const ManageListingFieldChanged(price: 30000)),
        expect: () => [
          predicate<ManageListingState>((s) => s.price == 30000 && s.isDirty),
        ],
      );
    });

    group('ManageListingSaved', () {
      blocTest<ManageListingBloc, ManageListingState>(
        'does nothing if not dirty',
        build: _buildBloc,
        act: (b) => b.add(const ManageListingSaved()),
        expect: () => [],
      );

      blocTest<ManageListingBloc, ManageListingState>(
        'emits [saving, saved] on success when dirty',
        build: _buildBloc,
        act: (b) {
          b.add(const ManageListingFieldChanged(title: 'Updated'));
          b.add(const ManageListingSaved());
        },
        expect: () => [
          predicate<ManageListingState>((s) => s.isDirty),
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.saving),
          predicate<ManageListingState>((s) =>
              s.status == ManageListingStatus.saved &&
              !s.isDirty &&
              s.message != null),
        ],
      );

      blocTest<ManageListingBloc, ManageListingState>(
        'emits failure when save fails',
        build: () => _buildBloc(update: const Left(NetworkFailure())),
        act: (b) {
          b.add(const ManageListingFieldChanged(title: 'x'));
          b.add(const ManageListingSaved());
        },
        expect: () => [
          predicate<ManageListingState>((s) => s.isDirty),
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.saving),
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.failure),
        ],
      );
    });

    group('ManageListingStatusChanged', () {
      blocTest<ManageListingBloc, ManageListingState>(
        'emits [saving, saved] on success',
        build: _buildBloc,
        act: (b) =>
            b.add(const ManageListingStatusChanged(OwnerListingStatus.rented)),
        expect: () => [
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.saving),
          predicate<ManageListingState>((s) =>
              s.status == ManageListingStatus.saved &&
              s.message != null &&
              s.message!.contains('Rented')),
        ],
      );

      blocTest<ManageListingBloc, ManageListingState>(
        'emits failure on error',
        build: () => _buildBloc(updateStatus: const Left(NetworkFailure())),
        act: (b) =>
            b.add(const ManageListingStatusChanged(OwnerListingStatus.rented)),
        expect: () => [
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.saving),
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.failure),
        ],
      );
    });

    group('ManageListingDeleteRequested', () {
      blocTest<ManageListingBloc, ManageListingState>(
        'emits [deleting, deleted] on success',
        build: _buildBloc,
        act: (b) => b.add(const ManageListingDeleteRequested()),
        expect: () => [
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.deleting),
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.deleted),
        ],
      );

      blocTest<ManageListingBloc, ManageListingState>(
        'emits failure on delete error',
        build: () => _buildBloc(delete: const Left(NetworkFailure())),
        act: (b) => b.add(const ManageListingDeleteRequested()),
        expect: () => [
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.deleting),
          predicate<ManageListingState>(
              (s) => s.status == ManageListingStatus.failure),
        ],
      );
    });

    group('ManageListingMessageCleared', () {
      blocTest<ManageListingBloc, ManageListingState>(
        'clears message',
        build: _buildBloc,
        seed: () => ManageListingState.fromListing(_listing()).copyWith(
          message: 'some msg',
        ),
        act: (b) => b.add(const ManageListingMessageCleared()),
        expect: () => [
          predicate<ManageListingState>((s) => s.message == null),
        ],
      );
    });
  });
}
