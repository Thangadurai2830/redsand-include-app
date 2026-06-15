import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/company_agent_entity.dart';
import '../bloc/agents/company_agents_bloc.dart';

class CompanyAgentsPage extends StatelessWidget {
  const CompanyAgentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CompanyAgentsBloc, CompanyAgentsState>(
      listenWhen: (p, c) =>
          p.successMessage != c.successMessage && c.successMessage != null ||
          p.errorMessage != c.errorMessage && c.errorMessage != null,
      listener: (context, state) {
        final msg = state.successMessage ?? state.errorMessage;
        if (msg != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(msg)));
        }
      },
      builder: (context, state) {
        if (state.status == CompanyAgentsStatus.loading &&
            state.agents.isEmpty) {
          return const Center(
              child:
                  CircularProgressIndicator(color: AppColors.mainPurple));
        }
        if (state.agents.isEmpty) {
          return _EmptyAgents(
              onAdd: () => _showAddAgentSheet(context));
        }
        return RefreshIndicator(
          onRefresh: () async => context
              .read<CompanyAgentsBloc>()
              .add(const CompanyAgentsLoadRequested()),
          child: Column(
            children: [
              _SummaryBar(total: state.agents.length, active: state.activeCount),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.agents.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) =>
                      _AgentCard(agent: state.agents[i]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddAgentSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add Agent',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            _FieldInput(controller: nameCtrl, label: 'Full Name'),
            const SizedBox(height: 12),
            _FieldInput(
                controller: emailCtrl,
                label: 'Email',
                keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 12),
            _FieldInput(
                controller: phoneCtrl,
                label: 'Phone',
                keyboardType: TextInputType.phone),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty ||
                      emailCtrl.text.trim().isEmpty ||
                      phoneCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx);
                  context.read<CompanyAgentsBloc>().add(
                        CompanyAgentAddRequested(
                          name: nameCtrl.text.trim(),
                          email: emailCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                        ),
                      );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.mainPurple,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Add Agent'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final int total;
  final int active;
  const _SummaryBar({required this.total, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.lightGrayBg,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          _Stat(label: 'Total', value: '$total'),
          const SizedBox(width: 24),
          _Stat(label: 'Active', value: '$active'),
          _Stat(label: 'Inactive', value: '${total - active}'),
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
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDarkText)),
          Text(label,
              style: const TextStyle(
                  color: AppColors.secondaryGrayText, fontSize: 12)),
        ],
      ),
    );
  }
}

class _AgentCard extends StatelessWidget {
  final CompanyAgentEntity agent;
  const _AgentCard({required this.agent});

  void _showEditSheet(BuildContext context) {
    final nameCtrl = TextEditingController(text: agent.name);
    final emailCtrl = TextEditingController(text: agent.email);
    final phoneCtrl = TextEditingController(text: agent.phone);
    bool isActive = agent.isActive;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Edit Agent',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              _FieldInput(controller: nameCtrl, label: 'Full Name'),
              const SizedBox(height: 12),
              _FieldInput(
                  controller: emailCtrl,
                  label: 'Email',
                  keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),
              _FieldInput(
                  controller: phoneCtrl,
                  label: 'Phone',
                  keyboardType: TextInputType.phone),
              const SizedBox(height: 12),
              Row(children: [
                const Text('Active'),
                const Spacer(),
                Switch(
                  value: isActive,
                  onChanged: (v) => setSheetState(() => isActive = v),
                  activeColor: AppColors.mainPurple,
                ),
              ]),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    context.read<CompanyAgentsBloc>().add(
                          CompanyAgentUpdateRequested(
                            id: agent.id,
                            name: nameCtrl.text.trim(),
                            email: emailCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                            isActive: isActive,
                          ),
                        );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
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

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGray),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.veryLightPurpleBg,
            child: Text(
              agent.name.isNotEmpty ? agent.name[0].toUpperCase() : '?',
              style: const TextStyle(
                  color: AppColors.mainPurple, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(agent.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDarkText)),
                const SizedBox(height: 2),
                Text(agent.email,
                    style: const TextStyle(
                        color: AppColors.secondaryGrayText, fontSize: 12)),
                if (agent.phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(agent.phone,
                      style: const TextStyle(
                          color: AppColors.secondaryGrayText,
                          fontSize: 12)),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: agent.isActive
                  ? AppColors.mintGreen.withOpacity(0.12)
                  : Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              agent.isActive ? 'Active' : 'Inactive',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: agent.isActive
                    ? AppColors.mintGreen
                    : AppColors.secondaryGrayText,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: AppColors.secondaryGrayText,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () => _showEditSheet(context),
          ),
        ],
      ),
    );
  }
}

class _EmptyAgents extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyAgents({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.people_outline_rounded,
                size: 56, color: AppColors.mainPurple),
            const SizedBox(height: 16),
            const Text('No agents yet',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Add agents to manage your listings.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryGrayText)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Add Agent'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType keyboardType;

  const _FieldInput({
    required this.controller,
    required this.label,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border:
            OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}
