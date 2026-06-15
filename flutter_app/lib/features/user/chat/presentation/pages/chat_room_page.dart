import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../bloc/chat_bloc.dart';
import '../bloc/chat_event.dart';
import '../bloc/chat_state.dart';

class ChatRoomPage extends StatelessWidget {
  final String? roomId;
  final String? otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  final String? listingId;

  const ChatRoomPage({
    super.key,
    this.roomId,
    this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
    this.listingId,
  }) : assert(roomId != null || otherUserId != null,
            'Provide roomId or otherUserId');

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ChatBloc>(),
      child: _ChatRoomView(
        roomId: roomId,
        otherUserId: otherUserId,
        otherUserName: otherUserName,
        otherUserAvatar: otherUserAvatar,
        listingId: listingId,
      ),
    );
  }
}

class _ChatRoomView extends StatefulWidget {
  final String? roomId;
  final String? otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  final String? listingId;

  const _ChatRoomView({
    this.roomId,
    this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
    this.listingId,
  });

  @override
  State<_ChatRoomView> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<_ChatRoomView> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _typingDebounce;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _openRoom();
    _scrollController.addListener(_onScroll);
    _controller.addListener(() {
      final has = _controller.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  void _openRoom() {
    final bloc = context.read<ChatBloc>();
    if (widget.roomId != null) {
      bloc.add(ChatRoomByIdOpened(
        roomId: widget.roomId!,
        otherUserId: widget.otherUserId,
        otherUserName: widget.otherUserName,
        otherUserAvatar: widget.otherUserAvatar,
      ));
    } else {
      bloc.add(ChatRoomOpened(
        otherUserId: widget.otherUserId!,
        listingId: widget.listingId,
        otherUserName: widget.otherUserName,
        otherUserAvatar: widget.otherUserAvatar,
      ));
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels <=
        _scrollController.position.minScrollExtent + 80) {
      context.read<ChatBloc>().add(const ChatMoreMessagesRequested());
    }
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    context.read<ChatBloc>().add(ChatMessageSent(content: text));
    _scrollToBottom();
  }

  void _onTextChanged(String value) {
    _typingDebounce?.cancel();
    if (value.isNotEmpty) {
      context.read<ChatBloc>().add(const ChatTypingStarted());
      _typingDebounce = Timer(const Duration(seconds: 2), () {});
    }
  }

  void _scrollToBottom({bool animated = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      if (animated) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _typingDebounce?.cancel();
    context.read<ChatBloc>().add(const ChatRoomClosed());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF0F5),
      appBar: _AppBar(
        name: widget.otherUserName,
        avatar: widget.otherUserAvatar,
      ),
      body: BlocConsumer<ChatBloc, ChatState>(
        listenWhen: (prev, curr) =>
            curr.messages.length != prev.messages.length,
        listener: (context, state) => _scrollToBottom(animated: true),
        builder: (context, state) {
          if (state.status == ChatStatus.loading && state.messages.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.mainPurple),
            );
          }

          if (state.status == ChatStatus.error && state.messages.isEmpty) {
            return _ErrorState(
              message: state.errorMessage ?? 'Could not load chat',
              onRetry: _openRoom,
            );
          }

          return Column(
            children: [
              Expanded(
                child: _MessageList(
                  messages: state.messages,
                  isLoadingMore: state.status == ChatStatus.loading &&
                      state.messages.isNotEmpty,
                  isOtherTyping: state.isOtherTyping,
                  scrollController: _scrollController,
                ),
              ),
              if (state.errorMessage != null)
                _ErrorBanner(message: state.errorMessage!),
              _InputBar(
                controller: _controller,
                hasText: _hasText,
                isSending: state.status == ChatStatus.sending,
                isUploading: state.isUploading,
                onChanged: _onTextChanged,
                onSend: _sendMessage,
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── AppBar ────────────────────────────────────────────────────────────────────

class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  final String name;
  final String? avatar;

  const _AppBar({required this.name, this.avatar});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      shadowColor: Colors.black12,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 64,
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: AppColors.primaryDarkText, size: 20),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Row(
        children: [
          _AvatarWidget(name: name, avatar: avatar, radius: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.primaryDarkText,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                BlocBuilder<ChatBloc, ChatState>(
                  buildWhen: (p, c) => p.isOtherTyping != c.isOtherTyping,
                  builder: (context, state) {
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: state.isOtherTyping
                          ? const Text(
                              'typing…',
                              key: ValueKey('typing'),
                              style: TextStyle(
                                color: AppColors.mainPurple,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            )
                          : const Text(
                              'tap to view profile',
                              key: ValueKey('online'),
                              style: TextStyle(
                                color: AppColors.secondaryGrayText,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        BlocBuilder<ChatBloc, ChatState>(
          buildWhen: (p, c) => p.roomId != c.roomId,
          builder: (context, state) {
            if (state.roomId == null) return const SizedBox.shrink();
            return PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert,
                  color: AppColors.primaryDarkText),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (value) {
                if (value == 'block') {
                  final otherUserId =
                      context.read<ChatBloc>().state.otherUserId;
                  if (otherUserId != null) {
                    _showBlockDialog(context, otherUserId);
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'block', child: Text('Block user')),
              ],
            );
          },
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: AppColors.borderGray),
      ),
    );
  }

  void _showBlockDialog(BuildContext context, String userId) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Block user?',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text(
            'You will no longer receive messages from this user.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context
                  .read<ChatBloc>()
                  .add(ChatUserBlocked(userId: userId));
            },
            child: const Text('Block',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// ── Avatar widget ─────────────────────────────────────────────────────────────

class _AvatarWidget extends StatelessWidget {
  final String name;
  final String? avatar;
  final double radius;

  const _AvatarWidget(
      {required this.name, required this.avatar, required this.radius});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.veryLightPurpleBg,
          backgroundImage: avatar != null ? NetworkImage(avatar!) : null,
          child: avatar == null
              ? Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: AppColors.mainPurple,
                    fontWeight: FontWeight.w700,
                    fontSize: radius * 0.75,
                  ),
                )
              : null,
        ),
        Positioned(
          bottom: 1,
          right: 1,
          child: Container(
            width: radius * 0.55,
            height: radius * 0.55,
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Message list ──────────────────────────────────────────────────────────────

class _MessageList extends StatelessWidget {
  final List<ChatMessageEntity> messages;
  final bool isLoadingMore;
  final bool isOtherTyping;
  final ScrollController scrollController;

  const _MessageList({
    required this.messages,
    required this.isLoadingMore,
    required this.isOtherTyping,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final myId = context.read<ChatBloc>().currentUserId;

    // Build items list with date separators
    final items = <_ListItem>[];
    DateTime? lastDate;

    if (isLoadingMore) {
      items.add(const _LoadingMoreItem());
    }

    for (int i = 0; i < messages.length; i++) {
      final msg = messages[i];
      final msgDate = DateTime(
          msg.createdAt.year, msg.createdAt.month, msg.createdAt.day);

      if (lastDate == null || msgDate != lastDate) {
        items.add(_DateSeparatorItem(date: msg.createdAt));
        lastDate = msgDate;
      }

      final isMe = msg.senderId == myId;
      final isLast = i == messages.length - 1 ||
          messages[i + 1].senderId != msg.senderId ||
          messages[i + 1].createdAt.difference(msg.createdAt).inMinutes > 5;
      final isFirst = i == 0 ||
          messages[i - 1].senderId != msg.senderId ||
          msg.createdAt.difference(messages[i - 1].createdAt).inMinutes > 5;

      items.add(_MessageItem(
        message: msg,
        isMe: isMe,
        isFirst: isFirst,
        isLast: isLast,
      ));
    }

    if (isOtherTyping) {
      items.add(const _TypingItem());
    }

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      itemCount: items.length,
      itemBuilder: (context, index) => items[index].build(context),
    );
  }
}

abstract class _ListItem {
  const _ListItem();
  Widget build(BuildContext context);
}

class _LoadingMoreItem extends _ListItem {
  const _LoadingMoreItem();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.mainPurple,
          ),
        ),
      ),
    );
  }
}

class _DateSeparatorItem extends _ListItem {
  final DateTime date;
  const _DateSeparatorItem({required this.date});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: AppColors.borderGray)),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderGray),
            ),
            child: Text(
              _formatDate(date),
              style: const TextStyle(
                color: AppColors.secondaryGrayText,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: AppColors.borderGray)),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final msgDay = DateTime(dt.year, dt.month, dt.day);

    if (msgDay == today) return 'Today';
    if (msgDay == yesterday) return 'Yesterday';
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    if (today.difference(msgDay).inDays < 7) {
      return weekdays[dt.weekday - 1];
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

class _MessageItem extends _ListItem {
  final ChatMessageEntity message;
  final bool isMe;
  final bool isFirst;
  final bool isLast;

  const _MessageItem({
    required this.message,
    required this.isMe,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 6 : 2),
      child: _Bubble(
        message: message,
        isMe: isMe,
        isFirst: isFirst,
        isLast: isLast,
      ),
    );
  }
}

class _TypingItem extends _ListItem {
  const _TypingItem();
  @override
  Widget build(BuildContext context) => const _TypingIndicator();
}

// ── Bubble ────────────────────────────────────────────────────────────────────

class _Bubble extends StatelessWidget {
  final ChatMessageEntity message;
  final bool isMe;
  final bool isFirst;
  final bool isLast;

  const _Bubble({
    required this.message,
    required this.isMe,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(18);
    const rSmall = Radius.circular(4);

    final borderRadius = isMe
        ? BorderRadius.only(
            topLeft: r,
            topRight: isFirst ? r : rSmall,
            bottomLeft: r,
            bottomRight: isLast ? rSmall : rSmall,
          )
        : BorderRadius.only(
            topLeft: isFirst ? r : rSmall,
            topRight: r,
            bottomLeft: isLast ? rSmall : rSmall,
            bottomRight: r,
          );

    return Row(
      mainAxisAlignment:
          isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!isMe) ...[
          SizedBox(
            width: 28,
            child: isLast
                ? const CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.veryLightPurpleBg,
                    child: Text(
                      'A',
                      style: TextStyle(
                          color: AppColors.mainPurple,
                          fontSize: 11,
                          fontWeight: FontWeight.w700),
                    ),
                  )
                : const SizedBox(),
          ),
          const SizedBox(width: 6),
        ],
        Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.68,
              ),
              padding: message.type == MessageType.image
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                gradient: isMe ? AppColors.ctaGradient : null,
                color: isMe ? null : AppColors.white,
                borderRadius: borderRadius,
                boxShadow: [
                  BoxShadow(
                    color: isMe
                        ? AppColors.mainPurple.withOpacity(0.25)
                        : Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _buildContent(isMe, borderRadius),
            ),
            if (isLast) ...[
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatTime(message.createdAt),
                      style: const TextStyle(
                        color: AppColors.secondaryGrayText,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 3),
                      const Icon(Icons.done_all_rounded,
                          size: 14, color: AppColors.mainPurple),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
        if (isMe) const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildContent(bool isMe, BorderRadius borderRadius) {
    switch (message.type) {
      case MessageType.image:
        return ClipRRect(
          borderRadius: borderRadius,
          child: Image.network(
            message.mediaUrl ?? message.content,
            width: 220,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 220,
              height: 160,
              color: AppColors.borderGray,
              child: const Icon(
                Icons.broken_image_outlined,
                color: AppColors.secondaryGrayText,
                size: 40,
              ),
            ),
          ),
        );
      case MessageType.doc:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isMe
                    ? Colors.white.withOpacity(0.2)
                    : AppColors.veryLightPurpleBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.insert_drive_file_rounded,
                color: isMe ? AppColors.white : AppColors.mainPurple,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                message.content,
                style: TextStyle(
                  color: isMe ? AppColors.white : AppColors.primaryDarkText,
                  fontSize: 13.5,
                  height: 1.3,
                ),
              ),
            ),
          ],
        );
      default:
        return Text(
          message.content,
          style: TextStyle(
            color: isMe ? AppColors.white : AppColors.primaryDarkText,
            height: 1.4,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
        );
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

// ── Typing indicator ──────────────────────────────────────────────────────────

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      3,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 500),
      )..repeat(reverse: true),
    );

    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) _controllers[i].repeat(reverse: true);
      });
    }

    _animations = _controllers.map((c) {
      return Tween<double>(begin: 0, end: -6).animate(
        CurvedAnimation(parent: c, curve: Curves.easeInOut),
      );
    }).toList();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 34),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return AnimatedBuilder(
                  animation: _animations[i],
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, _animations[i].value),
                    child: Container(
                      width: 7,
                      height: 7,
                      margin: EdgeInsets.only(right: i < 2 ? 5 : 0),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryGrayText
                            .withOpacity(0.5 + (i * 0.15)),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool hasText;
  final bool isSending;
  final bool isUploading;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.hasText,
    required this.isSending,
    required this.isUploading,
    required this.onChanged,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F3F7),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: AppColors.primaryDarkText,
                    height: 1.4,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Type a message...',
                    hintStyle: TextStyle(
                      color: AppColors.secondaryGrayText,
                      fontSize: 14.5,
                    ),
                    filled: false,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _SendButton(
              hasText: hasText,
              isSending: isSending || isUploading,
              onTap: onSend,
            ),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  final bool hasText;
  final bool isSending;
  final VoidCallback onTap;

  const _SendButton({
    required this.hasText,
    required this.isSending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isSending ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: !isSending ? AppColors.ctaGradient : null,
          color: isSending ? AppColors.borderGray : null,
          shape: BoxShape.circle,
          boxShadow: !isSending
              ? [
                  BoxShadow(
                    color: AppColors.mainPurple.withOpacity(0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: isSending
            ? const Padding(
                padding: EdgeInsets.all(11),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.mainPurple,
                ),
              )
            : const Icon(
                Icons.send_rounded,
                color: AppColors.white,
                size: 20,
              ),
      ),
    );
  }
}

// ── Error banner ──────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.red.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        message,
        style: TextStyle(color: Colors.red.shade700, fontSize: 13),
        textAlign: TextAlign.center,
      ),
    );
  }
}

// ── Full-screen error state ───────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.veryLightPurpleBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.chat_bubble_outline_rounded,
                size: 40, color: AppColors.mainPurple),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.secondaryGrayText,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.mainPurple,
              foregroundColor: AppColors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              elevation: 0,
            ),
            onPressed: onRetry,
            child: const Text('Try again',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
