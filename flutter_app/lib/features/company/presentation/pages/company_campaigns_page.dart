import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/company_campaign_entity.dart';
import '../bloc/campaigns/company_campaigns_bloc.dart';

class CompanyCampaignsPage extends StatelessWidget {
  const CompanyCampaignsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CompanyCampaignsBloc, CompanyCampaignsState>(
      listenWhen: (p, c) =>
          p.successMessage != c.successMessage && c.successMessage != null ||
          p.errorMessage != c.errorMessage && c.errorMessage != null,
      listener: (context, state) {
        final msg = state.successMessage ?? state.errorMessage;
        if (msg != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        }
      },
      builder: (context, state) {
        if (state.isLoading && state.campaigns.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: AppColors.mainPurple));
        }
        if (state.campaigns.isEmpty) {
          return _EmptyCampaigns(onAdd: () => _showCreateSheet(context));
        }
        return Stack(
          children: [
            RefreshIndicator(
              onRefresh: () async =>
                  context.read<CompanyCampaignsBloc>().add(const CompanyCampaignsLoadRequested()),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                itemCount: state.campaigns.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _CampaignCard(
                  campaign: state.campaigns[i],
                  onEdit: () => _showEditSheet(context, state.campaigns[i]),
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.extended(
                onPressed: () => _showCreateSheet(context),
                backgroundColor: AppColors.mainPurple,
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('New Campaign', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showCreateSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    String? selectedType;
    final types = ['AWARENESS', 'LEAD_GENERATION', 'RETARGETING', 'PROMOTION'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Create Campaign',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              _Field(controller: nameCtrl, label: 'Campaign Name'),
              const SizedBox(height: 12),
              _Field(
                  controller: budgetCtrl,
                  label: 'Budget (optional)',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedType,
                decoration: InputDecoration(
                  labelText: 'Type (optional)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
                items: types
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setSheetState(() => selectedType = v),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    context.read<CompanyCampaignsBloc>().add(
                          CompanyCampaignCreateRequested(
                            name: nameCtrl.text.trim(),
                            type: selectedType,
                            budget: double.tryParse(budgetCtrl.text.trim()),
                          ),
                        );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Create'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditSheet(BuildContext context, CompanyCampaignEntity campaign) {
    final nameCtrl = TextEditingController(text: campaign.name);
    final budgetCtrl = TextEditingController(
        text: campaign.budget != null ? campaign.budget!.toStringAsFixed(0) : '');
    String? selectedStatus = campaign.status;
    final statuses = ['DRAFT', 'ACTIVE', 'PAUSED', 'COMPLETED'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Edit Campaign',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              _Field(controller: nameCtrl, label: 'Campaign Name'),
              const SizedBox(height: 12),
              _Field(
                  controller: budgetCtrl,
                  label: 'Budget',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedStatus,
                decoration: InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
                items: statuses
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setSheetState(() => selectedStatus = v),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    context.read<CompanyCampaignsBloc>().add(
                          CompanyCampaignUpdateRequested(
                            id: campaign.id,
                            name: nameCtrl.text.trim(),
                            status: selectedStatus,
                            budget: double.tryParse(budgetCtrl.text.trim()),
                          ),
                        );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  final CompanyCampaignEntity campaign;
  final VoidCallback onEdit;
  const _CampaignCard({required this.campaign, required this.onEdit});

  Color _statusColor(String s) => switch (s) {
        'ACTIVE' => AppColors.mintGreen,
        'PAUSED' => Colors.orange,
        'COMPLETED' => Colors.blue,
        _ => AppColors.secondaryGrayText,
      };

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(campaign.status);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGray),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(campaign.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.primaryDarkText)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(campaign.status,
                  style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              color: AppColors.secondaryGrayText,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ]),
          if (campaign.type != null) ...[
            const SizedBox(height: 4),
            Text(campaign.type!,
                style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
          ],
          const SizedBox(height: 10),
          Row(children: [
            if (campaign.budget != null)
              _Stat(label: 'Budget', value: '₹${campaign.budget!.toStringAsFixed(0)}'),
            if (campaign.spent != null)
              _Stat(label: 'Spent', value: '₹${campaign.spent!.toStringAsFixed(0)}'),
            if (campaign.impressions != null)
              _Stat(label: 'Impressions', value: '${campaign.impressions}'),
            if (campaign.clicks != null)
              _Stat(label: 'Clicks', value: '${campaign.clicks}'),
            if (campaign.leads != null)
              _Stat(label: 'Leads', value: '${campaign.leads}'),
          ]),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryDarkText)),
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.secondaryGrayText)),
        ],
      ),
    );
  }
}

class _EmptyCampaigns extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyCampaigns({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.campaign_outlined, size: 56, color: AppColors.mainPurple),
            const SizedBox(height: 16),
            const Text('No campaigns yet',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Create campaigns to promote your listings.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryGrayText)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Create Campaign'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType keyboardType;
  const _Field({required this.controller, required this.label, this.keyboardType = TextInputType.text});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}
