import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/admin_feature_flag_entity.dart';
import '../bloc/admin_bloc.dart';

class AdminFeatureFlagsPage extends StatefulWidget {
  const AdminFeatureFlagsPage({super.key});

  @override
  State<AdminFeatureFlagsPage> createState() => _AdminFeatureFlagsPageState();
}

class _AdminFeatureFlagsPageState extends State<AdminFeatureFlagsPage> {
  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(const LoadFeatureFlags());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrayBg,
      appBar: AppBar(
        title: const Text('Feature Flags'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primaryDarkText,
        elevation: 0,
      ),
      body: BlocConsumer<AdminBloc, AdminState>(
        listenWhen: (p, c) => p.featureFlagsStatus != c.featureFlagsStatus,
        listener: (context, state) {
          if (state.featureFlagsStatus == AdminStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage ?? 'Failed'), backgroundColor: Colors.red),
            );
          }
        },
        builder: (context, state) {
          if (state.featureFlagsStatus == AdminStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.featureFlags.isEmpty) {
            return const Center(child: Text('No feature flags'));
          }
          return RefreshIndicator(
            onRefresh: () async => context.read<AdminBloc>().add(const LoadFeatureFlags()),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.featureFlags.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _FlagCard(
                flag: state.featureFlags[i],
                onToggle: (enabled) => context.read<AdminBloc>().add(
                      ToggleFeatureFlag(key: state.featureFlags[i].key, enabled: enabled),
                    ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FlagCard extends StatelessWidget {
  final AdminFeatureFlagEntity flag;
  final ValueChanged<bool> onToggle;

  const _FlagCard({required this.flag, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: flag.enabled ? AppColors.mintGreen.withOpacity(0.4) : AppColors.borderGray,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Icon(
            flag.enabled ? Icons.toggle_on : Icons.toggle_off,
            color: flag.enabled ? AppColors.mintGreen : AppColors.secondaryGrayText,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(flag.key, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkText, fontFamily: 'monospace')),
                const SizedBox(height: 2),
                Text(
                  'Value: ${flag.value?.toString() ?? 'null'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.secondaryGrayText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Switch(
            value: flag.enabled,
            onChanged: onToggle,
            activeColor: AppColors.mintGreen,
          ),
        ],
      ),
    );
  }
}
