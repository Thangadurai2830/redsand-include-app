import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/repositories/admin_repository.dart';

class AdminCronPage extends StatefulWidget {
  const AdminCronPage({super.key});

  @override
  State<AdminCronPage> createState() => _AdminCronPageState();
}

class _AdminCronPageState extends State<AdminCronPage> {
  late final AdminRepository _repo;
  final Map<String, _CronJobState> _jobs = {
    'expire-listings': const _CronJobState(),
    'send-reminders': const _CronJobState(),
    'generate-reports': const _CronJobState(),
  };

  @override
  void initState() {
    super.initState();
    _repo = di.sl<AdminRepository>();
  }

  Future<void> _run(String key) async {
    setState(() => _jobs[key] = const _CronJobState(running: true));

    final result = await switch (key) {
      'expire-listings' => _repo.runExpireListings(),
      'send-reminders' => _repo.runSendReminders(),
      'generate-reports' => _repo.runGenerateReports(),
      _ => throw ArgumentError('Unknown cron job: $key'),
    };

    result.fold(
      (failure) => setState(() => _jobs[key] = _CronJobState(
            error: failure is NetworkFailure ? failure.message : 'Failed to run cron job.',
          )),
      (data) => setState(() => _jobs[key] = _CronJobState(result: data)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        foregroundColor: AppColors.primaryDarkText,
        title: const Text('Cron Jobs',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _CronJobCard(
            jobKey: 'expire-listings',
            title: 'Expire Listings',
            description:
                'Sets PENDING listings older than 30 days to REJECTED and deactivates expired boosts.',
            icon: Icons.timer_off_outlined,
            color: Colors.deepOrange,
            state: _jobs['expire-listings']!,
            resultBuilder: (data) => [
              _ResultRow('Expired listings',
                  '${data['data']?['expiredListings'] ?? data['expiredListings'] ?? 0}'),
              _ResultRow('Deactivated boosts',
                  '${data['data']?['deactivatedBoosts'] ?? data['deactivatedBoosts'] ?? 0}'),
            ],
            onRun: () => _run('expire-listings'),
          ),
          const SizedBox(height: 12),
          _CronJobCard(
            jobKey: 'send-reminders',
            title: 'Send Visit Reminders',
            description:
                'Sends reminder notifications for site visits scheduled within the next 24 hours.',
            icon: Icons.notifications_active_outlined,
            color: AppColors.mainPurple,
            state: _jobs['send-reminders']!,
            resultBuilder: (data) => [
              _ResultRow('Reminders sent',
                  '${data['data']?['remindersSent'] ?? data['remindersSent'] ?? 0}'),
            ],
            onRun: () => _run('send-reminders'),
          ),
          const SizedBox(height: 12),
          _CronJobCard(
            jobKey: 'generate-reports',
            title: 'Generate Reports',
            description:
                'Generates a daily platform report snapshot with user, listing, and lead stats.',
            icon: Icons.assessment_outlined,
            color: Colors.teal,
            state: _jobs['generate-reports']!,
            resultBuilder: (data) {
              final report = data['data']?['report'] ?? data['report'];
              if (report is Map<String, dynamic>) {
                return [
                  _ResultRow('Date', '${report['date'] ?? ''}'),
                  _ResultRow('Total users', '${report['totalUsers'] ?? 0}'),
                  _ResultRow('Total listings', '${report['totalListings'] ?? 0}'),
                  _ResultRow('Active listings', '${report['activeListings'] ?? 0}'),
                  _ResultRow('New leads today', '${report['newLeadsToday'] ?? 0}'),
                ];
              }
              return [const _ResultRow('Status', 'Done')];
            },
            onRun: () => _run('generate-reports'),
          ),
        ],
      ),
    );
  }
}

class _CronJobState {
  final bool running;
  final Map<String, dynamic>? result;
  final String? error;

  const _CronJobState({
    this.running = false,
    this.result,
    this.error,
  });
}

class _CronJobCard extends StatelessWidget {
  final String jobKey;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final _CronJobState state;
  final List<Widget> Function(Map<String, dynamic>) resultBuilder;
  final VoidCallback onRun;

  const _CronJobCard({
    required this.jobKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.state,
    required this.resultBuilder,
    required this.onRun,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 14,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppColors.primaryDarkText)),
                    const SizedBox(height: 2),
                    Text(description,
                        style: const TextStyle(
                            color: AppColors.secondaryGrayText,
                            fontSize: 12,
                            height: 1.4)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.error != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: Colors.red, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(state.error!,
                        style: const TextStyle(
                            color: Colors.red, fontSize: 13)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (state.result != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: Colors.green, size: 18),
                      SizedBox(width: 6),
                      Text('Completed',
                          style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...resultBuilder(state.result!),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: state.running ? null : onRun,
              icon: state.running
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.play_arrow_rounded, size: 18),
              label: Text(state.running ? 'Running…' : 'Run Now',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.borderGray,
                disabledForegroundColor: AppColors.secondaryGrayText,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;

  const _ResultRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.secondaryGrayText, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDarkText,
                  fontSize: 13)),
        ],
      ),
    );
  }
}
