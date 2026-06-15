import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/bloc/socket_bloc.dart';
import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/services/contact_launcher.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../owner/domain/entities/owner_buyer_interest_entity.dart';
import '../../../shared/widgets/owner_nav_bar.dart';
import '../../domain/entities/owner_site_visit_entity.dart';
import '../bloc/seeker_interactions_bloc.dart';

class SeekerInteractionsPage extends StatelessWidget {
  const SeekerInteractionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<SeekerInteractionsBloc>()
        ..add(const SeekerInteractionsStarted()),
      child: const _SeekerInteractionsView(),
    );
  }
}

class _SeekerInteractionsView extends StatelessWidget {
  const _SeekerInteractionsView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SeekerInteractionsBloc, SeekerInteractionsState>(
      listenWhen: (prev, curr) =>
          prev.message != curr.message && curr.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message!),
            backgroundColor: AppColors.deepRoyalPurple,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
        context
            .read<SeekerInteractionsBloc>()
            .add(const SeekerInteractionsMessageCleared());
      },
      builder: (context, state) {
        final isInitialLoading =
            state.status == SeekerInteractionsStatus.loading && !state.hasData;

        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          bottomNavigationBar: const OwnerNavBar(activeTab: OwnerTab.leads),
          appBar: AppBar(
            backgroundColor: AppColors.deepRoyalPurple,
            foregroundColor: Colors.white,
            title: const Text(
              'Seeker Interactions',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: _TabBar(activeTab: state.activeTab),
            ),
          ),
          body: isInitialLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.mainPurple))
              : RefreshIndicator(
                  color: AppColors.mainPurple,
                  onRefresh: () async {
                    context
                        .read<SeekerInteractionsBloc>()
                        .add(const SeekerInteractionsRefreshed());
                    await Future<void>.delayed(
                        const Duration(milliseconds: 350));
                  },
                  child: state.activeTab == SeekerInteractionsTab.interests
                      ? _InterestsList(interests: state.interests)
                      : _SiteVisitsList(
                          siteVisits: state.siteVisits,
                          respondingIds: state.respondingVisitIds,
                        ),
                ),
        );
      },
    );
  }
}

// ─── Tab Bar ─────────────────────────────────────────────────────────────────

class _TabBar extends StatelessWidget {
  final SeekerInteractionsTab activeTab;

  const _TabBar({required this.activeTab});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.deepRoyalPurple,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          _TabChip(
            label: 'Interests',
            icon: Icons.people_outline_rounded,
            isActive: activeTab == SeekerInteractionsTab.interests,
            onTap: () => context.read<SeekerInteractionsBloc>().add(
                const SeekerInteractionsTabChanged(
                    SeekerInteractionsTab.interests)),
          ),
          const SizedBox(width: 10),
          _TabChip(
            label: 'Site Visits',
            icon: Icons.calendar_month_outlined,
            isActive: activeTab == SeekerInteractionsTab.siteVisits,
            onTap: () => context.read<SeekerInteractionsBloc>().add(
                const SeekerInteractionsTabChanged(
                    SeekerInteractionsTab.siteVisits)),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isActive ? Colors.white : Colors.white.withOpacity(0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isActive ? AppColors.deepRoyalPurple : Colors.white,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isActive ? AppColors.deepRoyalPurple : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Interests List ───────────────────────────────────────────────────────────

class _InterestsList extends StatelessWidget {
  final List<OwnerBuyerInterestEntity> interests;

  const _InterestsList({required this.interests});

  @override
  Widget build(BuildContext context) {
    if (interests.isEmpty) {
      return const _EmptyState(
        icon: Icons.inbox_outlined,
        title: 'No interests yet',
        subtitle:
            'When seekers express interest in your listings, they appear here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: interests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) =>
          _InterestCard(interest: interests[index]),
    );
  }
}

class _InterestCard extends StatelessWidget {
  final OwnerBuyerInterestEntity interest;

  const _InterestCard({required this.interest});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                _Avatar(name: interest.buyerName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        interest.buyerName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDarkText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        interest.listingTitle,
                        style: const TextStyle(
                          color: AppColors.secondaryGrayText,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (interest.requestedAt != null)
                  Text(
                    _formatDate(interest.requestedAt!),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.secondaryGrayText,
                    ),
                  ),
              ],
            ),
          ),

          // Budget + note
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                _InfoPill(
                    icon: Icons.payments_outlined, label: interest.budget),
              ],
            ),
          ),

          if (interest.note.isNotEmpty && interest.note != 'No message shared')
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.lightGrayBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  interest.note,
                  style: const TextStyle(
                    color: AppColors.primaryDarkText,
                    height: 1.45,
                    fontSize: 13,
                  ),
                ),
              ),
            ),

          // Action row
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (interest.phone.isNotEmpty) ...[
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.call_outlined,
                      label: 'Call',
                      color: AppColors.mintGreen,
                      onTap: () => ContactLauncher.launchPhone(interest.phone),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.chat_outlined,
                      label: 'WhatsApp',
                      color: const Color(0xFF25D366),
                      onTap: () => ContactLauncher.launchWhatsApp(
                        interest.phone,
                        'Hi ${interest.buyerName}, regarding your interest in ${interest.listingTitle}.',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: _ActionButton(
                    icon: Icons.forum_outlined,
                    label: 'Chat',
                    color: AppColors.mainPurple,
                    onTap: () => _openChatSheet(context, interest),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openChatSheet(BuildContext context, OwnerBuyerInterestEntity interest) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChatSheet(interest: interest),
    );
  }
}

// ─── Site Visits List ─────────────────────────────────────────────────────────

class _SiteVisitsList extends StatelessWidget {
  final List<OwnerSiteVisitEntity> siteVisits;
  final Set<String> respondingIds;

  const _SiteVisitsList({
    required this.siteVisits,
    required this.respondingIds,
  });

  @override
  Widget build(BuildContext context) {
    if (siteVisits.isEmpty) {
      return const _EmptyState(
        icon: Icons.event_available_outlined,
        title: 'No site visits yet',
        subtitle:
            'Site visit requests from seekers will appear here for you to accept or decline.',
      );
    }

    // Pending first, then rest sorted by requestedAt desc
    final pending =
        siteVisits.where((v) => v.status == SiteVisitStatus.pending).toList();
    final others =
        siteVisits.where((v) => v.status != SiteVisitStatus.pending).toList()
          ..sort((a, b) {
            final aDate = a.requestedAt ?? DateTime(0);
            final bDate = b.requestedAt ?? DateTime(0);
            return bDate.compareTo(aDate);
          });

    final sorted = [...pending, ...others];

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _SiteVisitCard(
        visit: sorted[index],
        isResponding: respondingIds.contains(sorted[index].id),
      ),
    );
  }
}

class _SiteVisitCard extends StatelessWidget {
  final OwnerSiteVisitEntity visit;
  final bool isResponding;

  const _SiteVisitCard({required this.visit, required this.isResponding});

  @override
  Widget build(BuildContext context) {
    final canRespond = visit.status.canRespond;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: canRespond
              ? AppColors.mainPurple.withOpacity(0.35)
              : AppColors.borderGray,
          width: canRespond ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Avatar(name: visit.seekerName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.seekerName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDarkText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        visit.listingTitle,
                        style: const TextStyle(
                          color: AppColors.secondaryGrayText,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                _VisitStatusBadge(status: visit.status),
              ],
            ),
          ),

          // Visit date + time
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (visit.visitDate != null)
                  _InfoPill(
                    icon: Icons.calendar_today_outlined,
                    label: _formatDate(visit.visitDate!),
                  ),
                _InfoPill(
                  icon: Icons.access_time_outlined,
                  label: visit.visitTime,
                ),
                if (visit.seekerPhone.isNotEmpty)
                  _InfoPill(
                    icon: Icons.phone_outlined,
                    label: visit.seekerPhone,
                  ),
              ],
            ),
          ),

          // Message
          if (visit.message.isNotEmpty && visit.message != 'No message')
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.lightGrayBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  visit.message,
                  style: const TextStyle(
                    color: AppColors.primaryDarkText,
                    height: 1.45,
                    fontSize: 13,
                  ),
                ),
              ),
            ),

          // Action buttons — only shown for pending
          if (canRespond)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isResponding
                          ? null
                          : () => _respond(context, SiteVisitStatus.declined),
                      icon: isResponding
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.secondaryGrayText),
                            )
                          : const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Decline'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade600,
                        side: BorderSide(color: Colors.red.shade200),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isResponding
                          ? null
                          : () => _respond(context, SiteVisitStatus.accepted),
                      icon: isResponding
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Accept'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.mintGreen,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _respond(BuildContext context, SiteVisitStatus response) {
    context.read<SeekerInteractionsBloc>().add(
          SeekerInteractionsVisitResponded(
            visitId: visit.id,
            response: response,
          ),
        );
  }
}

// ─── Chat Sheet ───────────────────────────────────────────────────────────────

class _ChatSheet extends StatefulWidget {
  final OwnerBuyerInterestEntity interest;

  const _ChatSheet({required this.interest});

  @override
  State<_ChatSheet> createState() => _ChatSheetState();
}

class _ChatSheetState extends State<_ChatSheet> {
  final _messageCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_ChatMessage> _messages = [];

  late final String _roomId;
  StreamSubscription<Map<String, dynamic>>? _msgSub;
  StreamSubscription<Map<String, dynamic>>? _readSub;
  bool _isOtherTyping = false;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _roomId = '${widget.interest.listingId}_${widget.interest.id}';
    final socketService = di.sl<SocketBloc>().service;
    if (socketService != null) {
      socketService.joinChatRoom(_roomId);

      _msgSub = socketService.onChatMessageNew.listen((data) {
        final roomId = data['roomId'] as String?;
        if (roomId != _roomId) return;
        final text = data['text'] as String? ?? '';
        final senderId = data['senderId'] as String?;
        final isOwner =
            senderId == null; // server doesn't echo our own messages
        if (!mounted) return;
        setState(() {
          _isOtherTyping = false;
          _messages.add(_ChatMessage(
              text: text, isOwner: isOwner, sentAt: DateTime.now()));
        });
        _scrollToBottom();
      });

      _readSub = socketService.onChatTyping.listen((data) {
        if (data['roomId'] != _roomId) return;
        if (!mounted) return;
        setState(() => _isOtherTyping = true);
        _typingTimer?.cancel();
        _typingTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => _isOtherTyping = false);
        });
      });
    }
  }

  @override
  void dispose() {
    di.sl<SocketBloc>().service?.leaveChatRoom(_roomId);
    _msgSub?.cancel();
    _readSub?.cancel();
    _typingTimer?.cancel();
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _onTextChanged(String _) {
    di.sl<SocketBloc>().service?.sendTyping(_roomId);
  }

  void _send() {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty) return;
    final socketService = di.sl<SocketBloc>().service;
    if (socketService != null) {
      socketService
          .emit('chat:message:send', {'roomId': _roomId, 'text': text});
    }
    setState(() {
      _messages
          .add(_ChatMessage(text: text, isOwner: true, sentAt: DateTime.now()));
    });
    _messageCtrl.clear();
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderGray,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _Avatar(name: widget.interest.buyerName, radius: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.interest.buyerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.primaryDarkText,
                        ),
                      ),
                      Text(
                        widget.interest.listingTitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryGrayText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    if (widget.interest.phone.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.call_outlined,
                            color: AppColors.mintGreen),
                        onPressed: () =>
                            ContactLauncher.launchPhone(widget.interest.phone),
                        tooltip: 'Call',
                      ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: AppColors.secondaryGrayText),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Close',
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 20),

          // Messages
          SizedBox(
            height: 280,
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.forum_outlined,
                            size: 36, color: AppColors.mainPurple),
                        const SizedBox(height: 8),
                        Text(
                          'Start the conversation with ${widget.interest.buyerName}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: AppColors.secondaryGrayText, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) => _ChatBubble(msg: _messages[i]),
                  ),
          ),

          if (_isOtherTyping)
            Padding(
              padding: const EdgeInsets.only(left: 20, bottom: 4),
              child: Text(
                '${widget.interest.buyerName} is typing…',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.secondaryGrayText),
              ),
            ),

          const Divider(height: 1),

          // Input
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageCtrl,
                    textInputAction: TextInputAction.send,
                    onChanged: _onTextChanged,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: 'Type a message…',
                      hintStyle: const TextStyle(
                          color: AppColors.secondaryGrayText, fontSize: 14),
                      filled: true,
                      fillColor: AppColors.lightGrayBg,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.mainPurple,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isOwner;
  final DateTime sentAt;

  const _ChatMessage({
    required this.text,
    required this.isOwner,
    required this.sentAt,
  });
}

class _ChatBubble extends StatelessWidget {
  final _ChatMessage msg;

  const _ChatBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: msg.isOwner ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: msg.isOwner ? AppColors.mainPurple : AppColors.lightGrayBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isOwner ? 16 : 4),
            bottomRight: Radius.circular(msg.isOwner ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              msg.isOwner ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              msg.text,
              style: TextStyle(
                color: msg.isOwner ? Colors.white : AppColors.primaryDarkText,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(msg.sentAt),
              style: TextStyle(
                fontSize: 10,
                color: msg.isOwner
                    ? Colors.white.withOpacity(0.65)
                    : AppColors.secondaryGrayText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared small widgets ────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final String name;
  final double radius;

  const _Avatar({required this.name, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isEmpty
        ? '?'
        : name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.veryLightPurpleBg,
      child: Text(
        initials,
        style: const TextStyle(
          color: AppColors.mainPurple,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.lightGrayBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.secondaryGrayText),
          const SizedBox(width: 5),
          Text(
            label,
            style:
                const TextStyle(fontSize: 12, color: AppColors.primaryDarkText),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withOpacity(0.4)),
        minimumSize: const Size.fromHeight(42),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _VisitStatusBadge extends StatelessWidget {
  final SiteVisitStatus status;

  const _VisitStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _visitStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 40),
        Icon(icon, size: 56, color: AppColors.mainPurple.withOpacity(0.4)),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDarkText,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.secondaryGrayText,
            height: 1.5,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

Color _visitStatusColor(SiteVisitStatus status) {
  switch (status) {
    case SiteVisitStatus.pending:
      return AppColors.cyanBlue;
    case SiteVisitStatus.accepted:
      return AppColors.mintGreen;
    case SiteVisitStatus.declined:
      return Colors.red.shade500;
    case SiteVisitStatus.completed:
      return AppColors.mainPurple;
    case SiteVisitStatus.cancelled:
      return AppColors.secondaryGrayText;
  }
}

String _formatDate(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

String _formatTime(DateTime dt) {
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final m = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour < 12 ? 'AM' : 'PM';
  return '$h:$m $period';
}
