import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  const Failure([List properties = const []]);
}

/// Local storage read/write error.
class CacheFailure extends Failure {
  const CacheFailure();

  @override
  List<Object?> get props => [];
}

/// Token expired and could not be refreshed.
class TokenExpiredFailure extends Failure {
  const TokenExpiredFailure();

  @override
  List<Object?> get props => [];
}

/// No auth token found locally.
class NoTokenFailure extends Failure {
  const NoTokenFailure();

  @override
  List<Object?> get props => [];
}

/// HTTP / connectivity error. [message] comes from the server error field when
/// available, otherwise a generic description.
class NetworkFailure extends Failure {
  final String message;

  const NetworkFailure({this.message = 'Network error'});

  @override
  List<Object?> get props => [message];
}

/// Server returned a non-2xx status that carries an application-level error.
class ServerFailure extends Failure {
  final String message;
  final int? statusCode;

  const ServerFailure({this.message = 'Server error', this.statusCode});

  @override
  List<Object?> get props => [message, statusCode];
}

/// Successful HTTP response but JSON parsing / mapping failed.
class ParseFailure extends Failure {
  final String message;

  const ParseFailure({this.message = 'Failed to parse response'});

  @override
  List<Object?> get props => [message];
}
