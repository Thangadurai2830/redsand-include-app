import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/admin_dispute_entity.dart';
import '../bloc/admin_bloc.dart';

class AdminDisputesPage extends StatefulWidget {
  const AdminDisputesPage({super.key});

  @override
  State<AdminDisputesPage> createState() => _AdminDisputesPageState();
}

class _AdminDisputesPageState extends State<AdminDisputesPage> {
  String? _statusFilter;
  final _statuses = ['OPEN', 'UNDER_REVIEW', 'RESOLVED', 'CLOSED'];

  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(LoadDisputes(status: _statusFilter));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        title: const Text('Disputes'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primaryDarkText,
        elevation: 0,
        actions: [
          PopupMenuButton<String?>(
            icon: const Icon(Icons.filter_list),
            onSelected: (v) {
              setState(() => _statusFilter = v);
              context.read<AdminBloc>().add(LoadDisputes(status: v));
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All')),
              ..._statuses.map((s) => PopupMenuItem(value: s, child: Text(s))),
            ],
          ),
        ],
      ),
      body: BlocConsumer<AdminBloc, AdminState>(
        listenWhen: (p, c) =>
            p.disputeActionStatus != c.disputeActionStatus ||
            p.disputesStatus != c.disputesStatus,
        listener: (context, state) {
          if (state.disputeActionStatus == AdminStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Dispute updated')),
            );
          } else if (state.disputesStatus == AdminStatus.failure ||
              state.disputeActionStatus == AdminStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage ?? 'Error'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.disputesStatus == AdminStatus.loading && state.disputes.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.disputes.isEmpty) {
            return const Center(child: Text('No disputes found'));
          }
          return RefreshIndicator(
            onRefresh: () async =>
                context.read<AdminBloc>().add(LoadDisputes(status: _statusFilter)),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.disputes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _DisputeCard(
                dispute: state.disputes[i],
                onResolve: (status, resolution) => context.read<AdminBloc>().add(
                      ResolveDispute(
                        id: state.disputes[i].id,
                        status: status,
                        resolution: resolution,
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
  return '${d.day.toString().padLeft(2, '0')} ${_month(d.month)} ${d.year}';
}

String _month(int m) =>
    const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1];

class _DisputeCard extends StatelessWidget {
  final AdminDisputeEntity dispute;
  final void Function(String status, String? resolution) onResolve;

  const _DisputeCard({required this.dispute, required this.onResolve});

  Color _statusColor(String s) => switch (s) {
        'RESOLVED' => Colors.green,
        'CLOSED' => Colors.grey,
        'UNDER_REVIEW' => Colors.blue,
        _ => Colors.orange,
      };

  void _showResolveDialog(BuildContext context) {
    final resolutionCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Resolve Dispute'),
        content: TextField(
          controller: resolutionCtrl,
          decoration: const InputDecoration(
            labelText: 'Resolution note (optional)',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              onResolve('CLOSED', resolutionCtrl.text.trim().isEmpty ? null : resolutionCtrl.text.trim());
              Navigator.pop(dialogCtx);
            },
            child: const Text('Close', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              onResolve('RESOLVED', resolutionCtrl.text.trim().isEmpty ? null : resolutionCtrl.text.trim());
              Navigator.pop(dialogCtx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Resolve', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(dispute.status);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(
                dispute.type.isEmpty ? 'Dispute' : dispute.type,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: AppColors.primaryDarkText),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                dispute.status,
                style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          if (dispute.targetType != null)
            Text(
              'Target: ${dispute.targetType}${dispute.targetId != null ? ' · ${dispute.targetId!.substring(0, dispute.targetId!.length.clamp(0, 8))}…' : ''}',
              style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText),
            ),
          if (dispute.description != null) ...[
            const SizedBox(height: 4),
            Text(
              dispute.description!,
              style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (dispute.resolution != null) ...[
            const SizedBox(height: 4),
            Text(
              'Resolution: ${dispute.resolution}',
              style: const TextStyle(fontSize: 12, color: Colors.green),
            ),
          ],
          const SizedBox(height: 8),
          Row(children: [
            if (dispute.createdAt != null)
              Text(
                _fmtDate(dispute.createdAt!),
                style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText),
              ),
            const Spacer(),
            if (dispute.status == 'OPEN' || dispute.status == 'UNDER_REVIEW')
              TextButton(
                onPressed: () => _showResolveDialog(context),
                child: const Text('Resolve'),
              ),
          ]),
        ],
      ),
    );
  }
}
