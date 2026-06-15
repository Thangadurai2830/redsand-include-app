import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/profile_update_request.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/site_visit_record.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/user_profile.dart';
import 'package:flutter_app/features/shared/profile/presentation/bloc/profile_bloc.dart';
import 'package:flutter_app/features/shared/profile/presentation/bloc/profile_event.dart';
import 'package:flutter_app/features/shared/profile/presentation/bloc/profile_state.dart';

import '../../../../../helpers/test_fakes.dart';

// ignore_for_file: prefer_const_constructors

// ── Fixtures ──────────────────────────────────────────────────────────────────

const _profile = UserProfile(
  fullName: 'Test User',
  email: 'test@example.com',
  phone: '9999999999',
  address: '123 Main St',
  avatarUrl: 'https://example.com/avatar.png',
);

SiteVisitRecord _visit(String id, {String status = 'confirmed'}) =>
    SiteVisitRecord(
      id: id,
      propertyName: 'Green Villa $id',
      propertyAddress: '456 Park Ave',
      visitDate: '2024-01-01',
      visitTime: '10:00',
      status: status,
      receiptUrl: null,
      notes: '',
    );

// ── BLoC factory ──────────────────────────────────────────────────────────────

ProfileBloc _makeBloc({
  Either<Failure, UserProfile>? profileResult,
  Either<Failure, List<SiteVisitRecord>>? visitsResult,
  Either<Failure, UserProfile>? updateResult,
  Either<Failure, void>? cancelResult,
  Either<Failure, SiteVisitRecord>? updateVisitResult,
  Either<Failure, void>? deleteAccountResult,
  List<SiteVisitRecord>? visits,
}) {
  final visit = _visit('v1');
  return ProfileBloc(
    getProfile: FakeGetProfile(profileResult ?? Right(_profile)),
    updateProfile: FakeUpdateProfile(updateResult ?? Right(_profile)),
    getSiteVisits: FakeGetSiteVisits(visitsResult ?? Right(visits ?? [visit])),
    cancelSiteVisit: FakeCancelSiteVisit(cancelResult ?? const Right(null)),
    updateSiteVisitStatus: FakeUpdateSiteVisitStatus(
      updateVisitResult ?? Right(_visit('v1', status: 'cancelled')),
    ),
    deleteAccount: FakeDeleteAccount(deleteAccountResult ?? const Right(null)),
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  // ── ProfileLoadRequested ───────────────────────────────────────────────────

  group('ProfileLoadRequested', () {
    test('emits loading then loaded on success', () async {
      final bloc = _makeBloc();

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.status == ProfileStatus.loading),
          predicate<ProfileState>(
            (s) =>
                s.status == ProfileStatus.loaded &&
                s.profile == _profile &&
                s.visits.length == 1,
          ),
        ]),
      );

      bloc.add(const ProfileLoadRequested());
      await expectation;
      await bloc.close();
    });

    test('emits failure when getProfile fails', () async {
      final bloc = _makeBloc(profileResult: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.status == ProfileStatus.loading),
          predicate<ProfileState>(
              (s) => s.status == ProfileStatus.failure && s.message != null),
        ]),
      );

      bloc.add(const ProfileLoadRequested());
      await expectation;
      await bloc.close();
    });

    test('loads profile with empty visits when getSiteVisits fails', () async {
      final bloc = _makeBloc(visitsResult: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.status == ProfileStatus.loading),
          predicate<ProfileState>(
            (s) =>
                s.status == ProfileStatus.loaded &&
                s.profile == _profile &&
                s.visits.isEmpty,
          ),
        ]),
      );

      bloc.add(const ProfileLoadRequested());
      await expectation;
      await bloc.close();
    });

    test('clears previous message on load', () async {
      final bloc = _makeBloc();
      bloc.emit(ProfileState.initial().copyWith(message: 'old message'));

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.message, isNull);
      await bloc.close();
    });
  });

  // ── ProfileRefreshRequested ────────────────────────────────────────────────

  group('ProfileRefreshRequested', () {
    test('emits loaded with success message', () async {
      final bloc = _makeBloc();

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.isLoadingVisits),
          predicate<ProfileState>(
            (s) =>
                s.status == ProfileStatus.loaded &&
                s.message == 'Profile refreshed',
          ),
        ]),
      );

      bloc.add(const ProfileRefreshRequested());
      await expectation;
      await bloc.close();
    });
  });

  // ── ProfileUpdateRequested ─────────────────────────────────────────────────

  group('ProfileUpdateRequested', () {
    const request = ProfileUpdateRequest(
      fullName: 'New Name',
      phone: '8888888888',
      address: '789 Oak Rd',
    );

    test('sets isSavingProfile true while saving', () async {
      final bloc = _makeBloc();
      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(ProfileUpdateRequested(request));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.first.isSavingProfile, isTrue);
      expect(states.last.isSavingProfile, isFalse);
      await bloc.close();
    });

    test('emits loaded with success message on success', () async {
      const updated = UserProfile(
        fullName: 'New Name',
        email: 'test@example.com',
        phone: '8888888888',
        address: '789 Oak Rd',
        avatarUrl: 'https://example.com/avatar.png',
      );
      final bloc = _makeBloc(updateResult: const Right(updated));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.isSavingProfile),
          predicate<ProfileState>(
            (s) =>
                s.status == ProfileStatus.loaded &&
                s.profile?.fullName == 'New Name' &&
                s.message == 'Profile updated successfully',
          ),
        ]),
      );

      bloc.add(ProfileUpdateRequested(request));
      await expectation;
      await bloc.close();
    });

    test('emits failure on update error', () async {
      final bloc = _makeBloc(updateResult: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.isSavingProfile),
          predicate<ProfileState>((s) => s.status == ProfileStatus.failure),
        ]),
      );

      bloc.add(ProfileUpdateRequested(request));
      await expectation;
      await bloc.close();
    });
  });

  // ── VisitHistoryRefreshRequested ───────────────────────────────────────────

  group('VisitHistoryRefreshRequested', () {
    test('emits loaded with refreshed visits', () async {
      final bloc = _makeBloc(visits: [_visit('v1'), _visit('v2')]);

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.isLoadingVisits),
          predicate<ProfileState>(
            (s) =>
                s.status == ProfileStatus.loaded &&
                s.visits.length == 2 &&
                s.message == 'Visit history refreshed',
          ),
        ]),
      );

      bloc.add(const VisitHistoryRefreshRequested());
      await expectation;
      await bloc.close();
    });

    test('emits failure when getSiteVisits fails', () async {
      final bloc = _makeBloc(visitsResult: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.isLoadingVisits),
          predicate<ProfileState>((s) => s.status == ProfileStatus.failure),
        ]),
      );

      bloc.add(const VisitHistoryRefreshRequested());
      await expectation;
      await bloc.close();
    });
  });

  // ── CancelSiteVisitRequested ───────────────────────────────────────────────

  group('CancelSiteVisitRequested', () {
    test('removes the visit from state on success', () async {
      final bloc = _makeBloc(visits: [_visit('v1'), _visit('v2')]);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const CancelSiteVisitRequested('v1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.visits.any((v) => v.id == 'v1'), isFalse);
      expect(states.last.visits.any((v) => v.id == 'v2'), isTrue);
      await bloc.close();
    });

    test('emits success message on cancel', () async {
      final bloc = _makeBloc(visits: [_visit('v1')]);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const CancelSiteVisitRequested('v1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.message, 'Visit cancelled successfully');
      await bloc.close();
    });

    test('emits failure when cancel fails', () async {
      final bloc = _makeBloc(
        visits: [_visit('v1')],
        cancelResult: const Left(NetworkFailure()),
      );
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const CancelSiteVisitRequested('v1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.failure);
      await bloc.close();
    });

    test('visit list is unchanged on cancel failure', () async {
      final bloc = _makeBloc(
        visits: [_visit('v1'), _visit('v2')],
        cancelResult: const Left(NetworkFailure()),
      );
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final visitsBefore = bloc.state.visits.length;

      bloc.add(const CancelSiteVisitRequested('v1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.visits.length, visitsBefore);
      await bloc.close();
    });
  });

  // ── UpdateSiteVisitStatusRequested ─────────────────────────────────────────

  group('UpdateSiteVisitStatusRequested', () {
    test('patches the visit status in state on success', () async {
      final updated = _visit('v1', status: 'completed');
      final bloc = _makeBloc(
        visits: [_visit('v1', status: 'confirmed')],
        updateVisitResult: Right(updated),
      );
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const UpdateSiteVisitStatusRequested(
          visitId: 'v1', status: 'completed'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final visit = states.last.visits.firstWhere((v) => v.id == 'v1');
      expect(visit.status, 'completed');
      await bloc.close();
    });

    test('emits success message on status update', () async {
      final updated = _visit('v1', status: 'completed');
      final bloc = _makeBloc(
        visits: [_visit('v1')],
        updateVisitResult: Right(updated),
      );
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const UpdateSiteVisitStatusRequested(
          visitId: 'v1', status: 'completed'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.message, 'Visit updated successfully');
      await bloc.close();
    });

    test('emits failure when update fails', () async {
      final bloc = _makeBloc(
        visits: [_visit('v1')],
        updateVisitResult: const Left(NetworkFailure()),
      );
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const UpdateSiteVisitStatusRequested(
          visitId: 'v1', status: 'completed'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.failure);
      await bloc.close();
    });

    test('only the updated visit changes, others are untouched', () async {
      final updated = _visit('v1', status: 'completed');
      final bloc = _makeBloc(
        visits: [_visit('v1'), _visit('v2')],
        updateVisitResult: Right(updated),
      );
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      bloc.add(const UpdateSiteVisitStatusRequested(
          visitId: 'v1', status: 'completed'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final v2 = bloc.state.visits.firstWhere((v) => v.id == 'v2');
      expect(v2.status, 'confirmed');
      await bloc.close();
    });
  });

  // ── DeleteAccountRequested ─────────────────────────────────────────────────

  group('DeleteAccountRequested', () {
    test('sets isDeletingAccount true while in progress', () async {
      final bloc = _makeBloc();
      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const DeleteAccountRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.first.isDeletingAccount, isTrue);
      expect(states.last.isDeletingAccount, isFalse);
      await bloc.close();
    });

    test('emits message "Account deleted" on success', () async {
      final bloc = _makeBloc();
      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const DeleteAccountRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.message, 'Account deleted');
      await bloc.close();
    });

    test('emits failure message and clears isDeletingAccount on error',
        () async {
      final bloc = _makeBloc(deleteAccountResult: const Left(NetworkFailure()));
      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      bloc.add(const DeleteAccountRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.isDeletingAccount, isFalse);
      expect(states.last.message, isNotNull);
      await bloc.close();
    });
  });

  // ── ProfileMessageCleared ──────────────────────────────────────────────────

  group('ProfileMessageCleared', () {
    test('clears message from state', () async {
      final bloc = _makeBloc();
      bloc.emit(ProfileState.initial().copyWith(message: 'some message'));

      final expectation = expectLater(
        bloc.stream,
        emits(predicate<ProfileState>((s) => s.message == null)),
      );

      bloc.add(const ProfileMessageCleared());
      await expectation;
      await bloc.close();
    });
  });

  // ── WebSocket events ───────────────────────────────────────────────────────

  group('ProfileUpdatedSocket', () {
    test('updates profile fields from socket payload', () async {
      final bloc = _makeBloc();
      bloc.emit(ProfileState.initial()
          .copyWith(status: ProfileStatus.loaded, profile: _profile));

      bloc.add(ProfileUpdatedSocket(const {
        'fullName': 'Socket Name',
        'email': 'socket@example.com',
        'phone': '1234567890',
        'address': 'Socket Street',
        'avatarUrl': '',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.profile?.fullName, 'Socket Name');
      await bloc.close();
    });

    test('falls back to existing values for missing socket fields', () async {
      final bloc = _makeBloc();
      bloc.emit(ProfileState.initial()
          .copyWith(status: ProfileStatus.loaded, profile: _profile));

      bloc.add(ProfileUpdatedSocket(const {'fullName': 'Partial Update'}));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.profile?.email, _profile.email);
      await bloc.close();
    });
  });

  group('ProfileSiteVisitUpdatedSocket', () {
    test('patches an existing visit in the list', () async {
      final bloc = _makeBloc(visits: [_visit('v1')]);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      bloc.add(ProfileSiteVisitUpdatedSocket(const {
        'id': 'v1',
        'propertyName': 'Updated Villa',
        'propertyAddress': '789 New St',
        'visitDate': '2025-01-01',
        'visitTime': '14:00',
        'status': 'completed',
        'notes': 'All good',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final v = bloc.state.visits.firstWhere((v) => v.id == 'v1');
      expect(v.status, 'completed');
      expect(v.propertyName, 'Updated Villa');
      await bloc.close();
    });

    test('prepends a new visit when id is not in existing list', () async {
      final bloc = _makeBloc(visits: [_visit('v1')]);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final countBefore = bloc.state.visits.length;

      bloc.add(ProfileSiteVisitUpdatedSocket(const {
        'id': 'v-new',
        'propertyName': 'Brand New',
        'propertyAddress': '1 New Place',
        'visitDate': '2025-06-01',
        'visitTime': '09:00',
        'status': 'confirmed',
        'notes': '',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.visits.length, countBefore + 1);
      expect(bloc.state.visits.first.id, 'v-new');
      await bloc.close();
    });

    test('ignores socket event when id field is absent', () async {
      final bloc = _makeBloc(visits: [_visit('v1')]);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final countBefore = bloc.state.visits.length;

      bloc.add(ProfileSiteVisitUpdatedSocket(const {'status': 'completed'}));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.visits.length, countBefore);
      await bloc.close();
    });
  });

  // ── ProfileState.copyWith ──────────────────────────────────────────────────

  group('ProfileState.copyWith', () {
    test('preserves unchanged fields', () {
      final state = ProfileState(
        status: ProfileStatus.loaded,
        profile: _profile,
        visits: const [],
        isSavingProfile: false,
        isLoadingVisits: false,
        isDeletingAccount: false,
        message: null,
      );
      final updated = state.copyWith(isSavingProfile: true);
      expect(updated.profile, same(_profile));
      expect(updated.isSavingProfile, isTrue);
      expect(updated.status, ProfileStatus.loaded);
    });

    test('clearMessage sets message to null', () {
      final state = ProfileState.initial().copyWith(message: 'hello');
      expect(state.copyWith(clearMessage: true).message, isNull);
    });

    test('isDeletingAccount can be toggled independently', () {
      final state = ProfileState.initial();
      final toggled = state.copyWith(isDeletingAccount: true);
      expect(toggled.isDeletingAccount, isTrue);
      expect(toggled.status, ProfileStatus.initial);
    });
  });
}
