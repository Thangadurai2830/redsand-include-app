import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/chat_repository.dart';

class GetOrCreateRoomParams extends Equatable {
  final String otherUserId;
  final String? listingId;

  const GetOrCreateRoomParams({required this.otherUserId, this.listingId});

  @override
  List<Object?> get props => [otherUserId, listingId];
}

class GetOrCreateRoom extends UseCase<String, GetOrCreateRoomParams> {
  final ChatRepository repository;

  GetOrCreateRoom(this.repository);

  @override
  Future<Either<Failure, String>> call(GetOrCreateRoomParams params) =>
      repository.getOrCreateRoom(params.otherUserId, params.listingId);
}
