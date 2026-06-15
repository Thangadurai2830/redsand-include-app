import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/admin_audit_log_entity.dart';
import '../bloc/admin_bloc.dart';

class AdminAuditLogsPage extends StatefulWidget {
  const AdminAuditLogsPage({super.key});

  @override
  State<AdminAuditLogsPage> createState() => _AdminAuditLogsPageState();
}

class _AdminAuditLogsPageState extends State<AdminAuditLogsPage> {
  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(const LoadAuditLogs());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        title: const Text('Audit Logs'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primaryDarkText,
        elevation: 0,
      ),
      body: BlocBuilder<AdminBloc, AdminState>(
        builder: (context, state) {
          if (state.auditLogsStatus == AdminStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.auditLogsStatus == AdminStatus.failure) {
            return Center(child: Text(state.errorMessage ?? 'Error', style: const TextStyle(color: Colors.red)));
          }
          if (state.auditLogs.isEmpty) {
            return const Center(child: Text('No audit logs'));
          }
          return RefreshIndicator(
            onRefresh: () async => context.read<AdminBloc>().add(const LoadAuditLogs()),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.auditLogs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _AuditLogCard(log: state.auditLogs[i]),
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

class _AuditLogCard extends StatelessWidget {
  final AdminAuditLogEntity log;
  const _AuditLogCard({required this.log});

  Color _actionColor(String action) {
    if (action.contains('APPROVED') || action.contains('CREATED')) return Colors.green;
    if (action.contains('REJECTED') || action.contains('DELETED')) return Colors.red;
    if (action.contains('UPDATED')) return AppColors.cyanBlue;
    return AppColors.secondaryGrayText;
  }

  IconData _actionIcon(String action) {
    if (action.contains('APPROVED')) return Icons.check_circle_outline;
    if (action.contains('REJECTED')) return Icons.cancel_outlined;
    if (action.contains('CREATED')) return Icons.add_circle_outline;
    if (action.contains('DELETED')) return Icons.delete_outline;
    if (action.contains('UPDATED')) return Icons.edit_outlined;
    return Icons.history;
  }

  @override
  Widget build(BuildContext context) {
    final color = _actionColor(log.action);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(_actionIcon(log.action), size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(log.action, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 2),
                Text('${log.entityType} · ${log.entityId}',
                    style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                if (log.user != null) ...[
                  const SizedBox(height: 2),
                  Text('By: ${log.user!.name}', style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
                ],
                if (log.ts != null) ...[
                  const SizedBox(height: 2),
                  Text(_fmtDate(log.ts!), style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
