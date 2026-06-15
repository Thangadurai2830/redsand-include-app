import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/admin_user_entity.dart';
import '../bloc/admin_bloc.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  String? _roleFilter;
  final _roles = ['USER', 'OWNER', 'SELLER', 'COMPANY', 'ADMIN'];

  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(LoadUsers(role: _roleFilter));
  }

  void _reload() => context.read<AdminBloc>().add(LoadUsers(role: _roleFilter));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        title: const Text('Users'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primaryDarkText,
        elevation: 0,
        actions: [
          PopupMenuButton<String?>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter by role',
            onSelected: (v) {
              setState(() => _roleFilter = v);
              context.read<AdminBloc>().add(LoadUsers(role: v));
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All roles')),
              ..._roles.map((r) => PopupMenuItem(value: r, child: Text(r))),
            ],
          ),
        ],
      ),
      body: BlocConsumer<AdminBloc, AdminState>(
        listenWhen: (p, c) => p.userActionStatus != c.userActionStatus,
        listener: (context, state) {
          if (state.userActionStatus == AdminStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage ?? 'Action failed'), backgroundColor: Colors.red),
            );
          } else if (state.userActionStatus == AdminStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Updated successfully'), backgroundColor: Colors.green),
            );
          }
        },
        builder: (context, state) {
          if (state.usersStatus == AdminStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.usersStatus == AdminStatus.failure) {
            return Center(child: Text(state.errorMessage ?? 'Error', style: const TextStyle(color: Colors.red)));
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.users.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _UserCard(
                user: state.users[i],
                onToggleStatus: (isActive) => context.read<AdminBloc>().add(
                      SetUserStatus(userId: state.users[i].id, isActive: isActive),
                    ),
                onEdit: () => _showEditDialog(context, state.users[i]),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showEditDialog(BuildContext context, AdminUserEntity user) {
    String selectedRole = user.role;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Edit ${user.name}'),
        content: StatefulBuilder(
          builder: (ctx, setState) => DropdownButtonFormField<String>(
            value: selectedRole,
            decoration: const InputDecoration(labelText: 'Role'),
            items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
            onChanged: (v) => setState(() => selectedRole = v!),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              context.read<AdminBloc>().add(UpdateUser(
                    userId: user.id,
                    data: {'role': selectedRole},
                  ));
              Navigator.pop(dialogCtx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final AdminUserEntity user;
  final ValueChanged<bool> onToggleStatus;
  final VoidCallback onEdit;

  const _UserCard({required this.user, required this.onToggleStatus, required this.onEdit});

  Color _roleColor(String role) => switch (role) {
        'ADMIN' => Colors.red,
        'COMPANY' => AppColors.deepRoyalPurple,
        'SELLER' => AppColors.cyanBlue,
        'OWNER' => AppColors.mintGreen,
        _ => AppColors.secondaryGrayText,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: _roleColor(user.role).withOpacity(0.15),
            child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                style: TextStyle(color: _roleColor(user.role), fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkText))),
                  _RoleBadge(user.role, _roleColor(user.role)),
                ]),
                const SizedBox(height: 2),
                Text(user.email, style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText)),
                const SizedBox(height: 4),
                const Row(children: [
                  _PlanBadge('FREE'),
                ]),
              ],
            ),
          ),
          Column(
            children: [
              Switch(
                value: user.isActive,
                onChanged: onToggleStatus,
                activeColor: AppColors.mintGreen,
              ),
              const SizedBox(height: 4),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.secondaryGrayText),
                onPressed: onEdit,
                tooltip: 'Edit user',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  final Color color;
  const _RoleBadge(this.role, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
        child: Text(role, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold)),
      );
}

class _PlanBadge extends StatelessWidget {
  final String plan;
  const _PlanBadge(this.plan);

  Color get _color => switch (plan) {
        'ENTERPRISE' => Colors.purple,
        'PRO' => AppColors.cyanBlue,
        'BASIC' => AppColors.mintGreen,
        _ => AppColors.secondaryGrayText,
      };

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: _color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
        child: Text(plan, style: TextStyle(fontSize: 10, color: _color, fontWeight: FontWeight.bold)),
      );
}
