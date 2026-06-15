import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/boost_history_entity.dart';
import '../../domain/usecases/get_boost_history.dart';

// ── Minimal cubit just for this page ─────────────────────────────────────────

enum _BoostHistoryStatus { loading, loaded, failure }

class _BoostHistoryCubit extends Cubit<
    ({_BoostHistoryStatus status, List<BoostHistoryEntity> items, String? error})> {
  final GetBoostHistory _usecase;

  _BoostHistoryCubit(this._usecase)
      : super((
          status: _BoostHistoryStatus.loading,
          items: const [],
          error: null,
        ));

  Future<void> load({int page = 1}) async {
    emit((status: _BoostHistoryStatus.loading, items: state.items, error: null));
    final result = await _usecase(page: page);
    result.fold(
      (failure) => emit((
        status: _BoostHistoryStatus.failure,
        items: state.items,
        error: 'Could not load boost history.',
      )),
      (items) => emit((
        status: _BoostHistoryStatus.loaded,
        items: items,
        error: null,
      )),
    );
  }
}

// ── Page ─────────────────────────────────────────────────────────────────────

class BoostHistoryPage extends StatelessWidget {
  const BoostHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _BoostHistoryCubit(di.sl<GetBoostHistory>())..load(),
      child: const _BoostHistoryView(),
    );
  }
}

class _BoostHistoryView extends StatelessWidget {
  const _BoostHistoryView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        foregroundColor: AppColors.primaryDarkText,
        title: const Text(
          'Boost History',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                context.read<_BoostHistoryCubit>().load(),
          ),
        ],
      ),
      body: BlocBuilder<_BoostHistoryCubit,
          ({_BoostHistoryStatus status, List<BoostHistoryEntity> items, String? error})>(
        builder: (context, state) {
          if (state.status == _BoostHistoryStatus.loading &&
              state.items.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.mainPurple),
            );
          }
          if (state.status == _BoostHistoryStatus.failure &&
              state.items.isEmpty) {
            return _ErrorState(
              message: state.error ?? 'Something went wrong.',
              onRetry: () => context.read<_BoostHistoryCubit>().load(),
            );
          }
          if (state.items.isEmpty) {
            return const _EmptyState();
          }
          return RefreshIndicator(
            onRefresh: () => context.read<_BoostHistoryCubit>().load(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) =>
                  _BoostTile(entry: state.items[i]),
            ),
          );
        },
      ),
    );
  }
}

class _BoostTile extends StatelessWidget {
  final BoostHistoryEntity entry;

  const _BoostTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: entry.isActive
                  ? Colors.amber.withOpacity(0.15)
                  : AppColors.lightGrayBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.rocket_launch_rounded,
              color: entry.isActive ? Colors.amber.shade700 : AppColors.secondaryGrayText,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.boostType,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDarkText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.listingLocality}, ${entry.listingCity}',
                  style: const TextStyle(
                    color: AppColors.secondaryGrayText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.duration} day${entry.duration == 1 ? '' : 's'} · Expires ${_formatDate(entry.expiresAt)}',
                  style: const TextStyle(
                    color: AppColors.secondaryGrayText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: entry.isActive
                  ? Colors.green.withOpacity(0.12)
                  : AppColors.lightGrayBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              entry.isActive ? 'ACTIVE' : 'EXPIRED',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: entry.isActive ? Colors.green : AppColors.secondaryGrayText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    if (iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.rocket_launch_outlined,
                size: 56, color: AppColors.secondaryGrayText.withOpacity(0.5)),
            const SizedBox(height: 16),
            const Text(
              'No boosts yet',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: AppColors.primaryDarkText,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your listing boosts will appear here once you start promoting.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryGrayText),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 48, color: AppColors.secondaryGrayText),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.primaryDarkText),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
