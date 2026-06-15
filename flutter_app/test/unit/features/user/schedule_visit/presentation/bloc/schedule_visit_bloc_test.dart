import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/home/domain/entities/listing_entity.dart';
import 'package:flutter_app/features/user/schedule_visit/domain/entities/site_visit_request.dart';
import 'package:flutter_app/features/user/schedule_visit/domain/repositories/schedule_visit_repository.dart';
import 'package:flutter_app/features/user/schedule_visit/domain/usecases/schedule_visit.dart';
import 'package:flutter_app/features/user/schedule_visit/presentation/bloc/schedule_visit_bloc.dart';
import 'package:flutter_app/features/user/schedule_visit/presentation/bloc/schedule_visit_event.dart';
import 'package:flutter_app/features/user/schedule_visit/presentation/bloc/schedule_visit_state.dart';

class _FakeScheduleVisit implements ScheduleVisit {
  final Either<Failure, String> result;
  SiteVisitRequest? lastRequest;

  _FakeScheduleVisit(this.result);

  @override
  Future<Either<Failure, String>> call(SiteVisitRequest params) async {
    lastRequest = params;
    return result;
  }

  @override
  ScheduleVisitRepository get repository => throw UnimplementedError();
}

// ignore: unused_element
ListingEntity _listing() => const ListingEntity(
      id: 'lst-1',
      title: 'Nice Flat',
      locality: 'Kondapur',
      city: 'Hyderabad',
      price: 20000,
      type: 'apartment',
      listingFor: 'rent',
      imageUrl: '',
      isPremium: false,
      isBoosted: false,
      bedrooms: 2,
      areaSqft: 900,
    );

ScheduleVisitBloc _buildBloc({Either<Failure, String>? result}) {
  return ScheduleVisitBloc(
    scheduleVisit:
        _FakeScheduleVisit(result ?? const Right('Visit scheduled!')),
  );
}

void main() {
  group('ScheduleVisitBloc', () {
    test('initial state is ScheduleVisitInitial', () {
      final bloc = _buildBloc();
      expect(bloc.state, isA<ScheduleVisitInitial>());
      bloc.close();
    });

    group('ScheduleVisitSubmitted', () {
      blocTest<ScheduleVisitBloc, ScheduleVisitState>(
        'emits [loading, success] on successful schedule',
        build: _buildBloc,
        act: (b) => b.add(ScheduleVisitSubmitted(
          listing: _listing(),
          visitDate: DateTime(2025, 6, 15),
          visitTime: '10:00 AM',
          message: 'Please confirm',
        )),
        expect: () => [
          isA<ScheduleVisitLoading>(),
          isA<ScheduleVisitSuccess>(),
        ],
      );

      blocTest<ScheduleVisitBloc, ScheduleVisitState>(
        'success state contains message',
        build: _buildBloc,
        act: (b) => b.add(ScheduleVisitSubmitted(
          listing: _listing(),
          visitDate: DateTime(2025, 6, 15),
          visitTime: '10:00 AM',
          message: '',
        )),
        expect: () => [
          isA<ScheduleVisitLoading>(),
          predicate<ScheduleVisitState>((s) =>
              s is ScheduleVisitSuccess && s.message == 'Visit scheduled!'),
        ],
      );

      blocTest<ScheduleVisitBloc, ScheduleVisitState>(
        'emits [loading, failure] on network error',
        build: () => _buildBloc(result: const Left(NetworkFailure())),
        act: (b) => b.add(ScheduleVisitSubmitted(
          listing: _listing(),
          visitDate: DateTime(2025, 6, 15),
          visitTime: '11:00 AM',
          message: '',
        )),
        expect: () => [
          isA<ScheduleVisitLoading>(),
          isA<ScheduleVisitFailure>(),
        ],
      );

      blocTest<ScheduleVisitBloc, ScheduleVisitState>(
        'failure state contains meaningful error message',
        build: () => _buildBloc(result: const Left(NetworkFailure())),
        act: (b) => b.add(ScheduleVisitSubmitted(
          listing: _listing(),
          visitDate: DateTime(2025),
          visitTime: '9:00 AM',
          message: '',
        )),
        expect: () => [
          isA<ScheduleVisitLoading>(),
          predicate<ScheduleVisitState>(
              (s) => s is ScheduleVisitFailure && s.message.isNotEmpty),
        ],
      );
    });
  });
}
