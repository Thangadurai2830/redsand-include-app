import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/company_project_entity.dart';
import '../../domain/entities/company_unit_entity.dart';
import '../../domain/entities/project_status.dart';
import '../../domain/entities/unit_status.dart';
import '../bloc/projects/company_projects_bloc.dart';

class CompanyProjectsPage extends StatelessWidget {
  const CompanyProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CompanyProjectsBloc, CompanyProjectsState>(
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
        return Column(
          children: [
            _FilterBar(
              selected: state.selectedStatus,
              onChanged: (s) => context
                  .read<CompanyProjectsBloc>()
                  .add(CompanyProjectsFilterChanged(s)),
            ),
            Expanded(
              child: state.status == CompanyProjectsStatus.loading &&
                      state.projects.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.mainPurple))
                  : state.filteredProjects.isEmpty
                      ? _EmptyProjects(
                          onAdd: () => _showProjectForm(context, null),
                        )
                      : RefreshIndicator(
                          onRefresh: () async => context
                              .read<CompanyProjectsBloc>()
                              .add(const CompanyProjectsLoadRequested()),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: state.filteredProjects.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) => _ProjectCard(
                              project: state.filteredProjects[i],
                              onEdit: () => _showProjectForm(
                                  context, state.filteredProjects[i]),
                              onViewUnits: () => _showUnitsSheet(
                                  context, state.filteredProjects[i]),
                            ),
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }

  void _showProjectForm(
      BuildContext context, CompanyProjectEntity? existing) {
    final nameCtrl =
        TextEditingController(text: existing?.name ?? '');
    final descCtrl =
        TextEditingController(text: existing?.description ?? '');
    final phaseCtrl =
        TextEditingController(text: existing?.phase ?? '');
    String selectedStatus =
        existing?.status.name.toUpperCase() ?? 'UPCOMING';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(existing == null ? 'New Project' : 'Edit Project',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 20),
                _FormField(controller: nameCtrl, label: 'Project Name'),
                const SizedBox(height: 12),
                _FormField(
                    controller: descCtrl,
                    label: 'Description',
                    maxLines: 3),
                const SizedBox(height: 12),
                _FormField(controller: phaseCtrl, label: 'Phase'),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  decoration: InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'UPCOMING', child: Text('Upcoming')),
                    DropdownMenuItem(
                        value: 'ONGOING', child: Text('Ongoing')),
                    DropdownMenuItem(
                        value: 'COMPLETED', child: Text('Completed')),
                  ],
                  onChanged: (v) =>
                      setState(() => selectedStatus = v ?? 'UPCOMING'),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (existing == null) {
                        context.read<CompanyProjectsBloc>().add(
                              CompanyProjectCreateRequested(
                                name: nameCtrl.text.trim(),
                                description: descCtrl.text.trim(),
                                phase: phaseCtrl.text.trim(),
                                status: selectedStatus,
                              ),
                            );
                      } else {
                        context.read<CompanyProjectsBloc>().add(
                              CompanyProjectUpdateRequested(
                                id: existing.id,
                                name: nameCtrl.text.trim(),
                                description: descCtrl.text.trim(),
                                phase: phaseCtrl.text.trim(),
                                status: selectedStatus,
                              ),
                            );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mainPurple,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child:
                        Text(existing == null ? 'Create' : 'Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showUnitsSheet(
      BuildContext context, CompanyProjectEntity project) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        expand: false,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.borderGray,
                    borderRadius: BorderRadius.circular(999))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Text('${project.name} — Units',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline,
                        color: AppColors.mainPurple),
                    onPressed: () {
                      Navigator.pop(context);
                      _showAddUnitSheet(context, project.id);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: project.units.isEmpty
                  ? const Center(
                      child: Text('No units yet',
                          style: TextStyle(
                              color: AppColors.secondaryGrayText)))
                  : ListView.separated(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: project.units.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, i) =>
                          _UnitTile(unit: project.units[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddUnitSheet(BuildContext context, String projectId) {
    final nameCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final bhkCtrl = TextEditingController();
    final floorCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Unit',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              _FormField(controller: nameCtrl, label: 'Unit Name'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _FormField(
                        controller: areaCtrl,
                        label: 'Area (sqft)',
                        keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(
                    child: _FormField(
                        controller: priceCtrl,
                        label: 'Price (₹)',
                        keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _FormField(
                        controller: bhkCtrl,
                        label: 'BHK (optional)',
                        keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(
                    child: _FormField(
                        controller: floorCtrl,
                        label: 'Floor (optional)',
                        keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final area = double.tryParse(areaCtrl.text.trim());
                    final price = double.tryParse(priceCtrl.text.trim());
                    if (nameCtrl.text.trim().isEmpty ||
                        area == null ||
                        price == null) return;
                    Navigator.pop(ctx);
                    // Unit adding is handled via CompanyProjectsBloc detail refresh
                    // after AddCompanyUnit use case — wire via a dedicated units bloc
                    // or extend projects bloc as needed.
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Add Unit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final ProjectStatus? selected;
  final ValueChanged<ProjectStatus?> onChanged;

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
            for (final s in ProjectStatus.values)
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

class _ProjectCard extends StatelessWidget {
  final CompanyProjectEntity project;
  final VoidCallback onEdit;
  final VoidCallback onViewUnits;

  const _ProjectCard({
    required this.project,
    required this.onEdit,
    required this.onViewUnits,
  });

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
              Expanded(
                child: Text(project.name,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDarkText)),
              ),
              _StatusChip(status: project.status),
            ],
          ),
          if (project.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(project.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.secondaryGrayText, height: 1.4)),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (project.phase.isNotEmpty)
                _Pill(
                    icon: Icons.layers_outlined, label: project.phase),
              _Pill(
                  icon: Icons.apartment_outlined,
                  label: '${project.unitCount} units'),
              if (project.launchDate != null)
                _Pill(
                    icon: Icons.calendar_today_outlined,
                    label: _formatDate(project.launchDate!)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onViewUnits,
                  icon: const Icon(Icons.apartment_outlined, size: 18),
                  label: const Text('View Units'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.mainPurple,
                    side: const BorderSide(color: AppColors.mainPurple),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnitTile extends StatelessWidget {
  final CompanyUnitEntity unit;
  const _UnitTile({required this.unit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightGrayBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(unit.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDarkText)),
                const SizedBox(height: 4),
                Text(
                  [
                    if (unit.bhk != null) '${unit.bhk} BHK',
                    '${unit.area.toStringAsFixed(0)} sqft',
                    if (unit.floor != null) 'Floor ${unit.floor}',
                  ].join(' · '),
                  style: const TextStyle(
                      color: AppColors.secondaryGrayText, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('₹${_formatPrice(unit.price)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDarkText)),
              const SizedBox(height: 4),
              _UnitStatusChip(status: unit.status),
            ],
          ),
        ],
      ),
    );
  }

  String _formatPrice(double p) {
    if (p >= 10000000) return '${(p / 10000000).toStringAsFixed(2)}Cr';
    if (p >= 100000) return '${(p / 100000).toStringAsFixed(2)}L';
    return p.toStringAsFixed(0);
  }
}

class _StatusChip extends StatelessWidget {
  final ProjectStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      ProjectStatus.upcoming => AppColors.cyanBlue,
      ProjectStatus.ongoing => AppColors.mintGreen,
      ProjectStatus.completed => AppColors.secondaryGrayText,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withOpacity(0.4))),
      child: Text(status.label,
          style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700)),
    );
  }
}

class _UnitStatusChip extends StatelessWidget {
  final UnitStatus status;
  const _UnitStatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      UnitStatus.available => AppColors.mintGreen,
      UnitStatus.sold => Colors.deepOrange,
      UnitStatus.reserved => AppColors.cyanBlue,
      UnitStatus.pending => AppColors.secondaryGrayText,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(999)),
      child: Text(status.label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Pill({required this.icon, required this.label});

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

class _EmptyProjects extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyProjects({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_city_outlined,
                size: 56, color: AppColors.mainPurple),
            const SizedBox(height: 16),
            const Text('No projects yet',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Create your first project to manage units.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryGrayText)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('New Project'),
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

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType keyboardType;
  final int maxLines;

  const _FormField({
    required this.controller,
    required this.label,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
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

String _formatDate(DateTime dt) =>
    '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
