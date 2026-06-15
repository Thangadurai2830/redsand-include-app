import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/admin_listing_entity.dart';
import '../bloc/admin_bloc.dart';

class AdminListingsPage extends StatefulWidget {
  const AdminListingsPage({super.key});

  @override
  State<AdminListingsPage> createState() => _AdminListingsPageState();
}

class _AdminListingsPageState extends State<AdminListingsPage> {
  String? _statusFilter;
  final _statuses = ['PENDING', 'ACTIVE', 'REJECTED', 'SOLD'];

  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(LoadListings(status: _statusFilter));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        title: const Text('Listings'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primaryDarkText,
        elevation: 0,
        actions: [
          PopupMenuButton<String?>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter by status',
            onSelected: (v) {
              setState(() => _statusFilter = v);
              context.read<AdminBloc>().add(LoadListings(status: v));
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All statuses')),
              ..._statuses.map((s) => PopupMenuItem(value: s, child: Text(s))),
            ],
          ),
        ],
      ),
      body: BlocConsumer<AdminBloc, AdminState>(
        listenWhen: (p, c) => p.listingActionStatus != c.listingActionStatus,
        listener: (context, state) {
          if (state.listingActionStatus == AdminStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage ?? 'Action failed'), backgroundColor: Colors.red),
            );
          } else if (state.listingActionStatus == AdminStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Updated successfully'), backgroundColor: Colors.green),
            );
          }
        },
        builder: (context, state) {
          if (state.listingsStatus == AdminStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.listingsStatus == AdminStatus.failure) {
            return Center(child: Text(state.errorMessage ?? 'Error', style: const TextStyle(color: Colors.red)));
          }
          return RefreshIndicator(
            onRefresh: () async => context.read<AdminBloc>().add(LoadListings(status: _statusFilter)),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.listings.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _ListingCard(
                listing: state.listings[i],
                onApprove: () => context.read<AdminBloc>().add(ApproveListing(state.listings[i].id)),
                onReject: () => _showRejectDialog(context, state.listings[i].id),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showRejectDialog(BuildContext context, String listingId) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Reject Listing'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Reason (optional)', border: OutlineInputBorder()),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              context.read<AdminBloc>().add(RejectListing(
                    listingId: listingId,
                    reason: controller.text.trim().isEmpty ? null : controller.text.trim(),
                  ));
              Navigator.pop(dialogCtx);
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final AdminListingEntity listing;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _ListingCard({required this.listing, required this.onApprove, required this.onReject});

  Color _statusColor(String status) => switch (status) {
        'ACTIVE' => Colors.green,
        'PENDING' => Colors.orange,
        'REJECTED' => Colors.red,
        'SOLD' => AppColors.cyanBlue,
        _ => AppColors.secondaryGrayText,
      };

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(listing.status);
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
          Row(
            children: [
              Expanded(child: Text(listing.title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkText))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(listing.status, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(children: [
            if (listing.city != null) ...[
              const Icon(Icons.location_on_outlined, size: 13, color: AppColors.secondaryGrayText),
              const SizedBox(width: 2),
              Text(listing.city!, style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
              const SizedBox(width: 12),
            ],
            if (listing.price != null) ...[
              const Icon(Icons.currency_rupee, size: 13, color: AppColors.secondaryGrayText),
              Text('₹${listing.price!.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
            ],
          ]),
          if (listing.owner != null) ...[
            const SizedBox(height: 4),
            Text('Owner: ${listing.owner!.name} (${listing.owner!.email})',
                style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
          ],
          const SizedBox(height: 8),
          Row(children: [
            _CountChip(Icons.image_outlined, '${listing.mediaCount} media'),
            const SizedBox(width: 8),
            _CountChip(Icons.calendar_today_outlined, '${listing.siteVisitCount} visits'),
            const Spacer(),
            if (listing.status == 'PENDING') ...[
              TextButton.icon(
                icon: const Icon(Icons.check, size: 16, color: Colors.green),
                label: const Text('Approve', style: TextStyle(color: Colors.green)),
                onPressed: onApprove,
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
              ),
              TextButton.icon(
                icon: const Icon(Icons.close, size: 16, color: Colors.red),
                label: const Text('Reject', style: TextStyle(color: Colors.red)),
                onPressed: onReject,
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
              ),
            ],
          ]),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _CountChip(this.icon, this.label);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 13, color: AppColors.secondaryGrayText),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
        ],
      );
}
