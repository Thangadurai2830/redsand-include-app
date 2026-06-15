import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../../../core/di/injection_container.dart' as di;

enum _MetricsStatus { loading, loaded, failure }

class _MetricsCubit extends ChangeNotifier {
  final AdminRepository _repo;

  _MetricsStatus status = _MetricsStatus.loading;
  Map<String, dynamic> data = {};
  String? error;

  _MetricsCubit(this._repo) {
    load();
  }

  Future<void> load() async {
    status = _MetricsStatus.loading;
    error = null;
    notifyListeners();

    final result = await _repo.getPlatformMetrics();
    result.fold(
      (failure) {
        status = _MetricsStatus.failure;
        error = 'Could not load metrics.';
      },
      (metrics) {
        status = _MetricsStatus.loaded;
        data = metrics;
      },
    );
    notifyListeners();
  }
}

class AdminMetricsPage extends StatefulWidget {
  const AdminMetricsPage({super.key});

  @override
  State<AdminMetricsPage> createState() => _AdminMetricsPageState();
}

class _AdminMetricsPageState extends State<AdminMetricsPage> {
  late final _MetricsCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = _MetricsCubit(di.sl<AdminRepository>());
    _cubit.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _cubit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        foregroundColor: AppColors.primaryDarkText,
        title: const Text('Platform Metrics',
            style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _cubit.load,
          ),
        ],
      ),
      body: switch (_cubit.status) {
        _MetricsStatus.loading => const Center(
            child: CircularProgressIndicator(color: AppColors.mainPurple)),
        _MetricsStatus.failure => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_rounded,
                    size: 48, color: AppColors.secondaryGrayText),
                const SizedBox(height: 12),
                Text(_cubit.error ?? 'Error',
                    style:
                        const TextStyle(color: AppColors.primaryDarkText)),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _cubit.load,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mainPurple,
                      foregroundColor: Colors.white),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        _MetricsStatus.loaded => _MetricsBody(data: _cubit.data),
      },
    );
  }
}

class _MetricsBody extends StatelessWidget {
  final Map<String, dynamic> data;

  const _MetricsBody({required this.data});

  @override
  Widget build(BuildContext context) {
    final users = data['users'] as Map<String, dynamic>? ?? {};
    final listings = data['listings'] as Map<String, dynamic>? ?? {};
    final leads = data['leads'] as Map<String, dynamic>? ?? {};
    final reviews = data['reviews'] as Map<String, dynamic>? ?? {};
    final contacts = data['contactEvents'] as Map<String, dynamic>? ?? {};
    final generatedAt = data['generatedAt'] as String? ?? '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (generatedAt.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Generated: ${_formatDate(generatedAt)}',
              style: const TextStyle(
                  color: AppColors.secondaryGrayText, fontSize: 12),
            ),
          ),
        _SectionCard(
          title: 'Users',
          icon: Icons.people_outline,
          color: AppColors.mainPurple,
          children: [
            _MetricRow('Total', '${users['total'] ?? 0}'),
            ..._byMap(users['byRole']),
          ],
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Listings',
          icon: Icons.home_work_outlined,
          color: AppColors.cyanBlue,
          children: [
            _MetricRow('Total', '${listings['total'] ?? 0}'),
            ..._byMap(listings['byStatus']),
          ],
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Leads',
          icon: Icons.trending_up_rounded,
          color: Colors.orange,
          children: [
            _MetricRow('Total', '${leads['total'] ?? 0}'),
            ..._byMap(leads['byStatus']),
          ],
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Other',
          icon: Icons.bar_chart_rounded,
          color: Colors.teal,
          children: [
            _MetricRow('Reviews', '${reviews['total'] ?? 0}'),
            _MetricRow('Contact Events', '${contacts['total'] ?? 0}'),
          ],
        ),
      ],
    );
  }

  List<_MetricRow> _byMap(dynamic map) {
    if (map is! Map<String, dynamic>) return [];
    return map.entries
        .map((e) => _MetricRow('  ${e.key}', '${e.value}'))
        .toList();
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<_MetricRow> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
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
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.primaryDarkText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetricRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style:
                  const TextStyle(color: AppColors.secondaryGrayText)),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDarkText)),
        ],
      ),
    );
  }
}
