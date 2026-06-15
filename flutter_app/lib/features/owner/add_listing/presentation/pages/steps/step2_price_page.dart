import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../../core/theme/app_colors.dart';
import '../../bloc/add_listing_bloc.dart';
import '../widgets/wizard_bottom_bar.dart';
import '../widgets/wizard_section_label.dart';

class Step2PricePage extends StatefulWidget {
  const Step2PricePage({super.key});

  @override
  State<Step2PricePage> createState() => _Step2PricePageState();
}

class _Step2PricePageState extends State<Step2PricePage> {
  final _rentController = TextEditingController();
  final _depositController = TextEditingController();
  final _maintenanceController = TextEditingController();
  DateTime? _availableFrom;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final draft = context.read<AddListingBloc>().state.draft;
    if (_rentController.text.isEmpty && draft.rent != null) {
      _rentController.text = draft.rent!.toStringAsFixed(0);
    }
    if (_depositController.text.isEmpty && draft.deposit != null) {
      _depositController.text = draft.deposit!.toStringAsFixed(0);
    }
    if (_maintenanceController.text.isEmpty &&
        draft.maintenanceCharges != null) {
      _maintenanceController.text =
          draft.maintenanceCharges!.toStringAsFixed(0);
    }
    if (_availableFrom == null && draft.availableFrom != null) {
      _availableFrom = DateTime.tryParse(draft.availableFrom!);
    }
  }

  @override
  void dispose() {
    _rentController.dispose();
    _depositController.dispose();
    _maintenanceController.dispose();
    super.dispose();
  }

  void _emit(BuildContext context) {
    context.read<AddListingBloc>().add(AddListingPriceUpdated(
          rent: double.tryParse(_rentController.text),
          deposit: double.tryParse(_depositController.text),
          maintenanceCharges: double.tryParse(_maintenanceController.text),
          availableFrom: _availableFrom?.toIso8601String(),
        ));
  }

  Future<void> _pickDate(BuildContext ctx) async {
    final picked = await showDatePicker(
      context: ctx,
      initialDate: _availableFrom ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (themeCtx, child) => Theme(
        data: Theme.of(themeCtx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.mainPurple),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _availableFrom = picked);
      _emit(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddListingBloc, AddListingState>(
      builder: (context, state) {
        final draft = state.draft;
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PriceField(
                      controller: _rentController,
                      label: 'Monthly Rent *',
                      hint: 'e.g. 25000',
                      prefix: '₹',
                      onChanged: (_) => _emit(context),
                    ),
                    const SizedBox(height: 16),
                    _PriceField(
                      controller: _depositController,
                      label: 'Security Deposit',
                      hint: 'e.g. 100000',
                      prefix: '₹',
                      onChanged: (_) => _emit(context),
                    ),
                    const SizedBox(height: 16),
                    _PriceField(
                      controller: _maintenanceController,
                      label: 'Maintenance Charges',
                      hint: 'e.g. 2000',
                      prefix: '₹',
                      onChanged: (_) => _emit(context),
                    ),
                    const SizedBox(height: 20),
                    const WizardSectionLabel('Available From'),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () => _pickDate(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderGray),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined,
                                size: 18, color: AppColors.secondaryGrayText),
                            const SizedBox(width: 10),
                            Text(
                              _availableFrom != null
                                  ? '${_availableFrom!.day}/${_availableFrom!.month}/${_availableFrom!.year}'
                                  : 'Select date',
                              style: TextStyle(
                                color: _availableFrom != null
                                    ? AppColors.primaryDarkText
                                    : AppColors.secondaryGrayText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (draft.rent != null && draft.deposit != null) ...[
                      const SizedBox(height: 24),
                      _PriceSummaryCard(
                        rent: draft.rent!,
                        deposit: draft.deposit!,
                        maintenance: draft.maintenanceCharges ?? 0,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            WizardBottomBar(
              onNext: draft.isStep2Valid
                  ? () => context
                      .read<AddListingBloc>()
                      .add(const AddListingStepAdvanced())
                  : null,
              nextLabel: 'Next: Amenities',
              isLoading: state.isLoading,
            ),
          ],
        );
      },
    );
  }
}

class _PriceField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String prefix;
  final ValueChanged<String> onChanged;

  const _PriceField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.prefix,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionLabel(label),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.secondaryGrayText),
            prefixText: '$prefix ',
            prefixStyle: const TextStyle(
              color: AppColors.primaryDarkText,
              fontWeight: FontWeight.w700,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderGray),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderGray),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.mainPurple, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _PriceSummaryCard extends StatelessWidget {
  final double rent;
  final double deposit;
  final double maintenance;

  const _PriceSummaryCard({
    required this.rent,
    required this.deposit,
    required this.maintenance,
  });

  @override
  Widget build(BuildContext context) {
    final moveIn = rent + deposit + maintenance;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.veryLightPurpleBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightLavender),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cost Summary',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDarkText,
            ),
          ),
          const SizedBox(height: 12),
          _SummaryRow(
              label: 'Monthly Rent', value: '₹${rent.toStringAsFixed(0)}'),
          _SummaryRow(
              label: 'Deposit', value: '₹${deposit.toStringAsFixed(0)}'),
          if (maintenance > 0)
            _SummaryRow(
                label: 'Maintenance',
                value: '₹${maintenance.toStringAsFixed(0)}/mo'),
          const Divider(height: 20, color: AppColors.lightLavender),
          _SummaryRow(
            label: 'Move-in Cost',
            value: '₹${moveIn.toStringAsFixed(0)}',
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _SummaryRow(
      {required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: bold ? AppColors.deepRoyalPurple : AppColors.primaryDarkText,
      fontSize: bold ? 15 : 13,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
