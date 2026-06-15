import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/admin_moderation_entity.dart';
import '../bloc/admin_bloc.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  String? _statusFilter;
  final _statuses = ['PENDING', 'APPROVED', 'REJECTED'];

  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(LoadReports(status: _statusFilter));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        title: const Text('Reports'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primaryDarkText,
        elevation: 0,
        actions: [
          PopupMenuButton<String?>(
            icon: const Icon(Icons.filter_list),
            onSelected: (v) {
              setState(() => _statusFilter = v);
              context.read<AdminBloc>().add(LoadReports(status: v));
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All')),
              ..._statuses.map((s) => PopupMenuItem(value: s, child: Text(s))),
            ],
          ),
        ],
      ),
      body: BlocConsumer<AdminBloc, AdminState>(
        listenWhen: (p, c) => p.reportsStatus != c.reportsStatus,
        listener: (context, state) {
          if (state.reportsStatus == AdminStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage ?? 'Failed'), backgroundColor: Colors.red),
            );
          }
        },
        builder: (context, state) {
          if (state.reportsStatus == AdminStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.reports.isEmpty) {
            return const Center(child: Text('No reports'));
          }
          return RefreshIndicator(
            onRefresh: () async => context.read<AdminBloc>().add(LoadReports(status: _statusFilter)),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.reports.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _ReportCard(
                report: state.reports[i],
                onResolve: (status, note) => context.read<AdminBloc>().add(
                      ResolveReport(reportId: state.reports[i].id, status: status, note: note),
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

class _ReportCard extends StatelessWidget {
  final AdminModerationEntity report;
  final void Function(String status, String? note) onResolve;

  const _ReportCard({required this.report, required this.onResolve});

  Color _statusColor(String s) => switch (s) {
        'APPROVED' => Colors.green,
        'REJECTED' => Colors.red,
        _ => Colors.orange,
      };

  void _showResolveDialog(BuildContext context) {
    final noteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Resolve Report'),
        content: TextField(
          controller: noteCtrl,
          decoration: const InputDecoration(labelText: 'Note (optional)', border: OutlineInputBorder()),
          maxLines: 2,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              onResolve('REJECTED', noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim());
              Navigator.pop(dialogCtx);
            },
            child: const Text('Reject', style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () {
              onResolve('APPROVED', noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim());
              Navigator.pop(dialogCtx);
            },
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(report.status);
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
              child: Text('${report.entityType} report',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkText)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(report.status, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 4),
          Text('Entity: ${report.entityId}', style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
          if (report.reason != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Reason: ${report.reason}', style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
            ),
          if (report.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Note: ${report.note}', style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
            ),
          if (report.reviewer != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Reviewer: ${report.reviewer!.name}', style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
            ),
          const SizedBox(height: 8),
          Row(children: [
            if (report.createdAt != null)
              Text(_fmtDate(report.createdAt!), style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
            const Spacer(),
            if (report.status == 'PENDING')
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
