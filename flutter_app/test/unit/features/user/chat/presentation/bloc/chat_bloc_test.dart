import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_app/features/user/chat/domain/usecases/get_or_create_room.dart';
import 'package:flutter_app/features/user/chat/domain/usecases/get_messages.dart';
import 'package:flutter_app/features/user/chat/domain/usecases/send_message.dart';
import 'package:flutter_app/features/user/chat/domain/usecases/mark_read.dart';
import 'package:flutter_app/features/user/chat/domain/usecases/block_user.dart';
import 'package:flutter_app/features/user/chat/domain/usecases/unblock_user.dart';
import 'package:flutter_app/features/user/chat/domain/usecases/upload_chat_media.dart';
import 'package:flutter_app/features/user/chat/presentation/bloc/chat_bloc.dart';
import 'package:flutter_app/features/user/chat/presentation/bloc/chat_state.dart';
import 'package:flutter_app/core/services/user_socket_service.dart';

class MockGetOrCreateRoom extends Mock implements GetOrCreateRoom {}
class MockGetMessages extends Mock implements GetMessages {}
class MockSendMessage extends Mock implements SendMessage {}
class MockMarkRead extends Mock implements MarkRead {}
class MockBlockUser extends Mock implements BlockUser {}
class MockUnblockUser extends Mock implements UnblockUser {}
class MockUploadChatMedia extends Mock implements UploadChatMedia {}
class MockUserSocketService extends Mock implements UserSocketService {}

void main() {
  late ChatBloc bloc;

  setUp(() {
    final socketService = MockUserSocketService();
    when(() => socketService.onChatMessageNew).thenAnswer((_) => const Stream.empty());
    when(() => socketService.onChatTyping).thenAnswer((_) => const Stream.empty());
    when(() => socketService.onChatMessageRead).thenAnswer((_) => const Stream.empty());

    bloc = ChatBloc(
      getOrCreateRoom: MockGetOrCreateRoom(),
      getMessages: MockGetMessages(),
      sendMessage: MockSendMessage(),
      markRead: MockMarkRead(),
      blockUser: MockBlockUser(),
      unblockUser: MockUnblockUser(),
      uploadChatMedia: MockUploadChatMedia(),
      socketService: socketService,
      currentUserId: 'user-1',
    );
  });

  tearDown(() => bloc.close());

  test('initial state is ChatState with initial status', () {
    expect(bloc.state, isA<ChatState>());
    expect(bloc.state.status, ChatStatus.initial);
  });
}
