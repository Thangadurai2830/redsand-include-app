import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../../core/di/injection_container.dart' as di;
import '../../../../../../core/theme/app_colors.dart';
import '../../domain/entities/notification_entity.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<NotificationBloc>()
        ..add(const NotificationsLoadRequested()),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatefulWidget {
  const _NotificationsView();

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) return;
      if (_tabController.index == 1) {
        context
            .read<NotificationBloc>()
            .add(const NotificationHistoryLoadRequested());
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<NotificationBloc, NotificationState>(
      listenWhen: (prev, curr) =>
          curr.actionMessage != null &&
          prev.actionMessage != curr.actionMessage,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.actionMessage!),
            backgroundColor: AppColors.mainPurple,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.lightGrayBg,
        appBar: _buildAppBar(context),
        body: TabBarView(
          controller: _tabController,
          children: const [
            _InboxTab(),
            _HistoryTab(),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.primaryDarkText,
      elevation: 0,
      shadowColor: Colors.black12,
      surfaceTintColor: Colors.transparent,
      title: const Text(
        'Notifications',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryDarkText,
        ),
      ),
      actions: [
        BlocBuilder<NotificationBloc, NotificationState>(
          buildWhen: (p, c) => p.unreadCount != c.unreadCount,
          builder: (context, state) {
            if (state.unreadCount == 0) return const SizedBox.shrink();
            return TextButton(
              onPressed: () => context
                  .read<NotificationBloc>()
                  .add(const NotificationMarkAllReadRequested()),
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  color: AppColors.mainPurple,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          },
        ),
      ],
      bottom: TabBar(
        controller: _tabController,
        labelColor: AppColors.mainPurple,
        unselectedLabelColor: AppColors.secondaryGrayText,
        indicatorColor: AppColors.mainPurple,
        indicatorWeight: 2.5,
        labelStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        tabs: [
          BlocBuilder<NotificationBloc, NotificationState>(
            buildWhen: (p, c) => p.unreadCount != c.unreadCount,
            builder: (context, state) {
              return Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Inbox'),
                    if (state.unreadCount > 0) ...[
                      const SizedBox(width: 6),
                      _Badge(count: state.unreadCount),
                    ],
                  ],
                ),
              );
            },
          ),
          const Tab(text: 'History'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Inbox Tab
// ─────────────────────────────────────────────────────────────────────────────

class _InboxTab extends StatefulWidget {
  const _InboxTab();

  @override
  State<_InboxTab> createState() => _InboxTabState();
}

class _InboxTabState extends State<_InboxTab> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context
          .read<NotificationBloc>()
          .add(const NotificationsNextPageRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationBloc, NotificationState>(
      builder: (context, state) {
        if (state.status == NotificationStatus.loading &&
            state.notifications.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.mainPurple),
          );
        }

        if (state.status == NotificationStatus.failure &&
            state.notifications.isEmpty) {
          return _ErrorView(
            message: state.errorMessage ?? 'Failed to load notifications',
            onRetry: () => context
                .read<NotificationBloc>()
                .add(const NotificationsRefreshRequested()),
          );
        }

        if (state.notifications.isEmpty) {
          return const _EmptyView(
            icon: Icons.notifications_none_rounded,
            message: 'No notifications yet',
            subtitle: 'We\'ll notify you when something important happens.',
          );
        }

        return RefreshIndicator(
          color: AppColors.mainPurple,
          onRefresh: () async {
            context
                .read<NotificationBloc>()
                .add(const NotificationsRefreshRequested());
            await Future<void>.delayed(const Duration(milliseconds: 500));
          },
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: state.notifications.length +
                (state.status == NotificationStatus.loadingMore ? 1 : 0),
            separatorBuilder: (_, __) => const SizedBox(height: 0),
            itemBuilder: (context, index) {
              if (index == state.notifications.length) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child:
                        CircularProgressIndicator(color: AppColors.mainPurple),
                  ),
                );
              }
              final notification = state.notifications[index];
              return _NotificationTile(
                notification: notification,
                onTap: () {
                  if (!notification.isRead) {
                    context.read<NotificationBloc>().add(
                        NotificationMarkReadRequested(notification.id));
                  }
                },
                onDelete: () => context.read<NotificationBloc>().add(
                    NotificationDeleteRequested(notification.id)),
              );
            },
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// History Tab
// ─────────────────────────────────────────────────────────────────────────────

class _HistoryTab extends StatefulWidget {
  const _HistoryTab();

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context
          .read<NotificationBloc>()
          .add(const NotificationHistoryNextPageRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationBloc, NotificationState>(
      builder: (context, state) {
        if (state.status == NotificationStatus.loading &&
            state.history.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.mainPurple),
          );
        }

        if (state.history.isEmpty) {
          return const _EmptyView(
            icon: Icons.history_rounded,
            message: 'No history yet',
            subtitle: 'Read notifications will appear here for 30 days.',
          );
        }

        return ListView.separated(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: state.history.length +
              (state.status == NotificationStatus.loadingMore ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 0),
          itemBuilder: (context, index) {
            if (index == state.history.length) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child:
                      CircularProgressIndicator(color: AppColors.mainPurple),
                ),
              );
            }
            final notification = state.history[index];
            return _NotificationTile(
              notification: notification,
              onTap: () {},
              onDelete: () => context.read<NotificationBloc>().add(
                  NotificationDeleteRequested(notification.id)),
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared widgets
// ─────────────────────────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationEntity notification;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isUnread = !notification.isRead;

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        color: Colors.red.shade600,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 22),
      ),
      onDismissed: (_) => onDelete(),
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: isUnread ? AppColors.veryLightPurpleBg : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NotificationIcon(type: notification.type, isUnread: isUnread),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: AppColors.primaryDarkText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(notification.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.secondaryGrayText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: TextStyle(
                        fontSize: 13,
                        color: isUnread
                            ? AppColors.primaryDarkText
                            : AppColors.secondaryGrayText,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    _TypeChip(type: notification.type),
                  ],
                ),
              ),
              if (isUnread) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: const BoxDecoration(
                    color: AppColors.mainPurple,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static const _months = [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  String _monthAbbr(int month) => _months[month];

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${dt.day.toString().padLeft(2, '0')} ${_monthAbbr(dt.month)}';
  }
}

class _NotificationIcon extends StatelessWidget {
  final NotificationType type;
  final bool isUnread;

  const _NotificationIcon({required this.type, required this.isUnread});

  @override
  Widget build(BuildContext context) {
    final (icon, bg) = _iconAndColor(type);
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: isUnread ? bg : bg.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: Colors.white),
    );
  }

  (IconData, Color) _iconAndColor(NotificationType type) {
    switch (type) {
      case NotificationType.newInterest:
        return (Icons.handshake_rounded, const Color(0xFF6C63FF));
      case NotificationType.message:
        return (Icons.chat_bubble_rounded, const Color(0xFF4DA8FF));
      case NotificationType.siteVisit:
        return (Icons.calendar_today_rounded, const Color(0xFF37D6B5));
      case NotificationType.listingApproved:
        return (Icons.check_circle_rounded, const Color(0xFF22C55E));
      case NotificationType.listingRejected:
        return (Icons.cancel_rounded, const Color(0xFFEF4444));
      case NotificationType.counterOffer:
        return (Icons.swap_horiz_rounded, const Color(0xFFF59E0B));
      case NotificationType.otp:
        return (Icons.lock_rounded, const Color(0xFF8B7BFF));
      case NotificationType.priceDrop:
        return (Icons.trending_down_rounded, const Color(0xFFD94F6C));
      case NotificationType.ipoAlert:
        return (Icons.bar_chart_rounded, const Color(0xFFFF8C00));
      case NotificationType.newProperty:
        return (Icons.home_rounded, const Color(0xFF10B981));
      case NotificationType.unknown:
        return (Icons.notifications_rounded, const Color(0xFF9CA3AF));
    }
  }
}

class _TypeChip extends StatelessWidget {
  final NotificationType type;

  const _TypeChip({required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.borderGray,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        _label(type),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppColors.secondaryGrayText,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  String _label(NotificationType type) {
    switch (type) {
      case NotificationType.newInterest:
        return 'INTEREST';
      case NotificationType.message:
        return 'MESSAGE';
      case NotificationType.siteVisit:
        return 'SITE VISIT';
      case NotificationType.listingApproved:
        return 'APPROVED';
      case NotificationType.listingRejected:
        return 'REJECTED';
      case NotificationType.counterOffer:
        return 'COUNTER OFFER';
      case NotificationType.otp:
        return 'OTP';
      case NotificationType.priceDrop:
        return 'PRICE DROP';
      case NotificationType.ipoAlert:
        return 'IPO ALERT';
      case NotificationType.newProperty:
        return 'NEW PROPERTY';
      case NotificationType.unknown:
        return 'GENERAL';
    }
  }
}

class _Badge extends StatelessWidget {
  final int count;
  const _Badge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.mainPurple,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final IconData icon;
  final String message;
  final String subtitle;

  const _EmptyView({
    required this.icon,
    required this.message,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.veryLightPurpleBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 38, color: AppColors.mainPurple),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDarkText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryGrayText,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 48, color: AppColors.secondaryGrayText),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.secondaryGrayText,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              ),
              child: const Text('Retry',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}
