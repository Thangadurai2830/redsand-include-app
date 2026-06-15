import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/contact_history_entity.dart';
import '../bloc/contact_bloc.dart';
import '../bloc/contact_event.dart';
import '../bloc/contact_state.dart';

class ContactHistoryPage extends StatelessWidget {
  const ContactHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          di.sl<ContactBloc>()..add(const ContactHistoryRequested()),
      child: const _ContactHistoryView(),
    );
  }
}

class _ContactHistoryView extends StatelessWidget {
  const _ContactHistoryView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        foregroundColor: AppColors.primaryDarkText,
        title: const Text(
          'Contact History',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context
                .read<ContactBloc>()
                .add(const ContactHistoryRequested()),
          ),
        ],
      ),
      body: BlocConsumer<ContactBloc, ContactState>(
        listener: (context, state) {
          if (state.message != null &&
              state.status == ContactStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message!),
                backgroundColor: Colors.red,
              ),
            );
            context.read<ContactBloc>().add(const ContactMessageCleared());
          }
        },
        builder: (context, state) {
          if (state.status == ContactStatus.loading && state.history.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.mainPurple),
            );
          }

          if (state.status == ContactStatus.failure && state.history.isEmpty) {
            return _ErrorState(
              message: state.message ?? 'Could not load contact history.',
              onRetry: () => context
                  .read<ContactBloc>()
                  .add(const ContactHistoryRequested()),
            );
          }

          if (state.history.isEmpty) {
            return const _EmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async => context
                .read<ContactBloc>()
                .add(const ContactHistoryRequested()),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.history.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _HistoryTile(entry: state.history[index]),
            ),
          );
        },
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final ContactHistoryEntity entry;

  const _HistoryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final isReveal = entry.type == 'REVEAL';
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
              color: isReveal
                  ? AppColors.mainPurple.withOpacity(0.12)
                  : AppColors.veryLightPurpleBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isReveal ? Icons.contact_phone_rounded : Icons.send_rounded,
              color: AppColors.mainPurple,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isReveal ? 'Contact Revealed' : 'Enquiry Sent',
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
                if (entry.ownerName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Owner: ${entry.ownerName}',
                    style: const TextStyle(
                      color: AppColors.secondaryGrayText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusColor(entry.listingStatus).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  entry.listingStatus,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _statusColor(entry.listingStatus),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    return switch (status.toUpperCase()) {
      'ACTIVE' => Colors.green,
      'RENTED' || 'SOLD' => Colors.blue,
      'REJECTED' => Colors.red,
      _ => AppColors.secondaryGrayText,
    };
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
            Icon(Icons.history_rounded,
                size: 56, color: AppColors.secondaryGrayText.withOpacity(0.5)),
            const SizedBox(height: 16),
            const Text(
              'No contact history yet',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: AppColors.primaryDarkText,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your contact reveals and enquiries will appear here.',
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
