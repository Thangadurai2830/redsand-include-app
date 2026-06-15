import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/admin_moderation_entity.dart';
import '../bloc/admin_bloc.dart';

class AdminModerationPage extends StatefulWidget {
  const AdminModerationPage({super.key});

  @override
  State<AdminModerationPage> createState() => _AdminModerationPageState();
}

class _AdminModerationPageState extends State<AdminModerationPage> {
  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(const LoadModerationQueue());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        title: const Text('Moderation Queue'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primaryDarkText,
        elevation: 0,
      ),
      body: BlocConsumer<AdminBloc, AdminState>(
        listenWhen: (p, c) => p.moderationActionStatus != c.moderationActionStatus,
        listener: (context, state) {
          if (state.moderationActionStatus == AdminStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Moderation action applied')),
            );
          } else if (state.moderationActionStatus == AdminStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage ?? 'Action failed'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.moderationStatus == AdminStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.moderationStatus == AdminStatus.failure) {
            return Center(child: Text(state.errorMessage ?? 'Error', style: const TextStyle(color: Colors.red)));
          }
          if (state.moderationQueue.isEmpty) {
            return const Center(child: Text('No items in moderation queue'));
          }
          return RefreshIndicator(
            onRefresh: () async => context.read<AdminBloc>().add(const LoadModerationQueue()),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.moderationQueue.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _ModerationCard(
                item: state.moderationQueue[i],
                onAction: (action, reason) => context.read<AdminBloc>().add(
                      RunModerationAction(
                        type: state.moderationQueue[i].entityType.toLowerCase(),
                        entityId: state.moderationQueue[i].entityId,
                        action: action,
                        reason: reason,
                      ),
                    ),
              ),
            ),
          );
        },
      ),
    );
  }
}

String _fmtDate(DateTime dt) {
  final d = dt.toLocal();
  return '${d.day.toString().padLeft(2, '0')} ${_month(d.month)} ${d.year}, '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

String _month(int m) => const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m - 1];

class _ModerationCard extends StatelessWidget {
  final AdminModerationEntity item;
  final void Function(String action, String? reason) onAction;
  const _ModerationCard({required this.item, required this.onAction});

  Color _statusColor(String s) => switch (s) {
        'APPROVED' => Colors.green,
        'REJECTED' => Colors.red,
        _ => Colors.orange,
      };

  @override
  Widget build(BuildContext ctx) {
    final color = _statusColor(item.status);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('${item.entityType} · ${item.entityId.substring(0, item.entityId.length.clamp(0, 8))}…',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkText)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(item.status, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
            ),
          ]),
          if (item.reason != null) ...[
            const SizedBox(height: 6),
            Text('Reason: ${item.reason}', style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
          ],
          if (item.reviewer != null) ...[
            const SizedBox(height: 4),
            Text('Reviewed by: ${item.reviewer!.name}', style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
          ],
          if (item.createdAt != null) ...[
            const SizedBox(height: 4),
            Text(_fmtDate(item.createdAt!), style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
          ],
          if (item.status == 'PENDING') ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => _showActionDialog(ctx, 'REJECT'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text('Reject'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => onAction('APPROVE', null),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  child: const Text('Approve'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showActionDialog(BuildContext context, String action) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('${action == 'REJECT' ? 'Reject' : 'Approve'} Item'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Reason (optional)',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              onAction(action, reasonCtrl.text.trim().isEmpty ? null : reasonCtrl.text.trim());
              Navigator.pop(dialogCtx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: action == 'REJECT' ? Colors.red : Colors.green,
              foregroundColor: Colors.white,
            ),
            child: Text(action == 'REJECT' ? 'Reject' : 'Approve'),
          ),
        ],
      ),
    );
  }
}
