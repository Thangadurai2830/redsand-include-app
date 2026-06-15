import 'package:equatable/equatable.dart';

abstract class NotificationEvent extends Equatable {
  const NotificationEvent();
  @override
  List<Object?> get props => [];
}

class NotificationsLoadRequested extends NotificationEvent {
  const NotificationsLoadRequested();
}

class NotificationsRefreshRequested extends NotificationEvent {
  const NotificationsRefreshRequested();
}

class NotificationsNextPageRequested extends NotificationEvent {
  const NotificationsNextPageRequested();
}

class NotificationHistoryLoadRequested extends NotificationEvent {
  const NotificationHistoryLoadRequested();
}

class NotificationHistoryNextPageRequested extends NotificationEvent {
  const NotificationHistoryNextPageRequested();
}

class NotificationMarkReadRequested extends NotificationEvent {
  final String id;
  const NotificationMarkReadRequested(this.id);
  @override
  List<Object?> get props => [id];
}

class NotificationMarkAllReadRequested extends NotificationEvent {
  const NotificationMarkAllReadRequested();
}

class NotificationDeleteRequested extends NotificationEvent {
  final String id;
  const NotificationDeleteRequested(this.id);
  @override
  List<Object?> get props => [id];
}

class NotificationReceivedFromSocket extends NotificationEvent {
  final Map<String, dynamic> data;
  const NotificationReceivedFromSocket(this.data);
  @override
  List<Object?> get props => [data];
}
