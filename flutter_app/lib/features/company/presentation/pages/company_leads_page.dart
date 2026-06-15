import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/company_agent_entity.dart';
import '../../domain/entities/company_lead_entity.dart';
import '../../domain/entities/lead_status.dart';
import '../bloc/agents/company_agents_bloc.dart';
import '../bloc/leads/company_leads_bloc.dart';

class CompanyLeadsPage extends StatelessWidget {
  const CompanyLeadsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CompanyLeadsBloc, CompanyLeadsState>(
      builder: (context, state) {
        return Column(
          children: [
            _FilterBar(
              selected: state.selectedStatus,
              onChanged: (s) => context
                  .read<CompanyLeadsBloc>()
                  .add(CompanyLeadsFilterChanged(s)),
            ),
            Expanded(
              child: state.isLoading && state.leads.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.mainPurple))
                  : state.filteredLeads.isEmpty
                      ? const _EmptyLeads()
                      : RefreshIndicator(
                          onRefresh: () async => context
                              .read<CompanyLeadsBloc>()
                              .add(const CompanyLeadsLoadRequested()),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: state.filteredLeads.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) =>
                                _LeadCard(lead: state.filteredLeads[i]),
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterBar extends StatelessWidget {
  final LeadStatus? selected;
  final ValueChanged<LeadStatus?> onChanged;

  const _FilterBar({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.lightGrayBg,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: const Text('All'),
                selected: selected == null,
                onSelected: (_) => onChanged(null),
              ),
            ),
            for (final s in LeadStatus.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(s.label),
                  selected: selected == s,
                  onSelected: (_) => onChanged(s),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LeadCard extends StatelessWidget {
  final CompanyLeadEntity lead;
  const _LeadCard({required this.lead});

  void _showAssignSheet(BuildContext context) {
    final agents = context.read<CompanyAgentsBloc>().state.agents;
    if (agents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No agents available to assign')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Assign Lead',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Select an agent for ${lead.buyerName}',
                style: const TextStyle(
                    color: AppColors.secondaryGrayText, fontSize: 13)),
            const SizedBox(height: 16),
            ...agents.map((agent) => _AgentTile(
                  agent: agent,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.read<CompanyLeadsBloc>().add(
                          CompanyLeadAssignRequested(
                            leadId: lead.id,
                            agentId: agent.id,
                          ),
                        );
                  },
                )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.veryLightPurpleBg,
                child: Text(
                  lead.buyerName.isNotEmpty
                      ? lead.buyerName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                      color: AppColors.mainPurple,
                      fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lead.buyerName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDarkText)),
                    const SizedBox(height: 2),
                    Text(
                      lead.listingAddress.isNotEmpty
                          ? '${lead.listingAddress}, ${lead.listingCity}'
                          : lead.listingCity,
                      style: const TextStyle(
                          color: AppColors.secondaryGrayText,
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
              _ScoreChip(score: lead.score),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatusChip(status: lead.status),
              if (lead.buyerEmail.isNotEmpty)
                _InfoPill(
                    icon: Icons.email_outlined, label: lead.buyerEmail),
              if (lead.buyerPhone.isNotEmpty)
                _InfoPill(
                    icon: Icons.phone_outlined, label: lead.buyerPhone),
              if (lead.createdAt != null)
                _InfoPill(
                    icon: Icons.schedule_outlined,
                    label: _formatDate(lead.createdAt!)),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _showAssignSheet(context),
              icon: const Icon(Icons.person_add_outlined, size: 16),
              label: const Text('Assign'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.mainPurple,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AgentTile extends StatelessWidget {
  final CompanyAgentEntity agent;
  final VoidCallback onTap;
  const _AgentTile({required this.agent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: AppColors.veryLightPurpleBg,
        child: Text(
          agent.name.isNotEmpty ? agent.name[0].toUpperCase() : '?',
          style: const TextStyle(
              color: AppColors.mainPurple, fontWeight: FontWeight.w700),
        ),
      ),
      title: Text(agent.name,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(agent.email,
          style: const TextStyle(
              fontSize: 12, color: AppColors.secondaryGrayText)),
      trailing: agent.isActive
          ? const Icon(Icons.check_circle_outline,
              color: AppColors.mintGreen, size: 18)
          : null,
      onTap: onTap,
    );
  }
}

class _StatusChip extends StatelessWidget {
  final LeadStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Text(status.label,
          style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700)),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  final LeadScore score;
  const _ScoreChip({required this.score});

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (score) {
      LeadScore.hot => (Colors.deepOrange, Icons.local_fire_department),
      LeadScore.warm => (Colors.orange, Icons.wb_sunny_outlined),
      LeadScore.cold => (AppColors.cyanBlue, Icons.ac_unit_outlined),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(score.label,
            style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: AppColors.lightGrayBg,
          borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.secondaryGrayText),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.primaryDarkText)),
        ],
      ),
    );
  }
}

class _EmptyLeads extends StatelessWidget {
  const _EmptyLeads();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline_rounded,
              size: 56, color: AppColors.mainPurple),
          SizedBox(height: 16),
          Text('No leads yet',
              style:
                  TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          SizedBox(height: 8),
          Text('Leads from your listings will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryGrayText)),
        ],
      ),
    );
  }
}

Color _statusColor(LeadStatus s) => switch (s) {
      LeadStatus.newLead => AppColors.cyanBlue,
      LeadStatus.contacted => AppColors.mainPurple,
      LeadStatus.siteVisit => AppColors.deepRoyalPurple,
      LeadStatus.negotiation => Colors.orange,
      LeadStatus.closed => AppColors.mintGreen,
      LeadStatus.lost => Colors.deepOrange,
    };

String _formatDate(DateTime dt) =>
    '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
