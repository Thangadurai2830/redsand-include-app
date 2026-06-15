import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/listing_entity.dart';
import '../bloc/listings_bloc.dart';

class CreateEditListingPage extends StatefulWidget {
  final ListingEntity? existing;

  const CreateEditListingPage({super.key, this.existing});

  bool get isEdit => existing != null;

  @override
  State<CreateEditListingPage> createState() => _CreateEditListingPageState();
}

class _CreateEditListingPageState extends State<CreateEditListingPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _localityCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _pincodeCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _bedroomsCtrl;
  late final TextEditingController _areaCtrl;
  late final TextEditingController _descCtrl;

  String _listingFor = 'rent';
  String _type = 'apartment';

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _localityCtrl = TextEditingController(text: e?.locality ?? '');
    _cityCtrl = TextEditingController(text: e?.city ?? '');
    _stateCtrl = TextEditingController(text: e?.state ?? '');
    _pincodeCtrl = TextEditingController(text: e?.pincode ?? '');
    _priceCtrl = TextEditingController(
        text: e != null ? e.price.toStringAsFixed(0) : '');
    _bedroomsCtrl = TextEditingController(
        text: e != null ? e.bedrooms.toString() : '');
    _areaCtrl = TextEditingController(
        text: e != null ? e.areaSqft.toStringAsFixed(0) : '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    if (e != null) {
      _listingFor = e.listingFor;
      _type = e.type;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _localityCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _pincodeCtrl.dispose();
    _priceCtrl.dispose();
    _bedroomsCtrl.dispose();
    _areaCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final fields = <String, dynamic>{
      'title': _titleCtrl.text.trim(),
      'locality': _localityCtrl.text.trim(),
      'city': _cityCtrl.text.trim(),
      if (_stateCtrl.text.trim().isNotEmpty) 'state': _stateCtrl.text.trim(),
      if (_pincodeCtrl.text.trim().isNotEmpty)
        'pincode': _pincodeCtrl.text.trim(),
      'price': double.tryParse(_priceCtrl.text) ?? 0,
      'bedrooms': int.tryParse(_bedroomsCtrl.text) ?? 0,
      'area_sqft': double.tryParse(_areaCtrl.text) ?? 0,
      'listing_for': _listingFor,
      'type': _type,
      if (_descCtrl.text.trim().isNotEmpty)
        'description': _descCtrl.text.trim(),
    };

    if (widget.isEdit) {
      context.read<ListingsBloc>().add(ListingUpdateRequested(
          listingId: widget.existing!.id, fields: fields));
    } else {
      context.read<ListingsBloc>().add(ListingCreateRequested(fields));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ListingsBloc, ListingsState>(
      listenWhen: (prev, curr) =>
          prev.mutationStatus != curr.mutationStatus &&
          curr.mutationStatus == ListingMutationStatus.success,
      listener: (context, state) {
        Navigator.of(context).pop();
      },
      builder: (context, state) {
        final isBusy = state.isMutating;

        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          appBar: AppBar(
            backgroundColor: AppColors.deepRoyalPurple,
            foregroundColor: Colors.white,
            title: Text(
              widget.isEdit ? 'Edit Listing' : 'New Listing',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              TextButton(
                onPressed: isBusy ? null : _submit,
                child: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        'Save',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16),
                      ),
              ),
            ],
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                const _Section('Listing Type'),
                const SizedBox(height: 10),
                _SegmentRow(
                  options: const ['rent', 'buy'],
                  labels: const ['For Rent', 'For Sale'],
                  selected: _listingFor,
                  onChanged: (v) => setState(() => _listingFor = v),
                ),
                const SizedBox(height: 16),
                const _Section('Property Type'),
                const SizedBox(height: 10),
                _TypeGrid(
                  selected: _type,
                  onChanged: (v) => setState(() => _type = v),
                ),
                const SizedBox(height: 20),
                const _Section('Basic Details'),
                const SizedBox(height: 10),
                _Card(
                  child: Column(
                    children: [
                      _Field(
                        label: 'Title',
                        controller: _titleCtrl,
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: _Field(
                            label: 'Locality',
                            controller: _localityCtrl,
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Field(
                            label: 'City',
                            controller: _cityCtrl,
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: _Field(
                              label: 'State', controller: _stateCtrl),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Field(
                            label: 'Pincode',
                            controller: _pincodeCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _Section('Pricing & Size'),
                const SizedBox(height: 10),
                _Card(
                  child: Column(
                    children: [
                      _Field(
                        label: _listingFor == 'rent' ? 'Rent (₹/mo)' : 'Price (₹)',
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: _Field(
                            label: 'Bedrooms',
                            controller: _bedroomsCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Field(
                            label: 'Area (sq.ft)',
                            controller: _areaCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _Section('Description'),
                const SizedBox(height: 10),
                _Card(
                  child: _Field(
                    label: 'Description (optional)',
                    controller: _descCtrl,
                    maxLines: 4,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String text;

  const _Section(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDarkText));
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: child,
    );
  }
}

class _SegmentRow extends StatelessWidget {
  final List<String> options;
  final List<String> labels;
  final String selected;
  final ValueChanged<String> onChanged;

  const _SegmentRow({
    required this.options,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(options.length, (i) {
        final isSelected = options[i] == selected;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(options[i]),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: EdgeInsets.only(right: i < options.length - 1 ? 10 : 0),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.mainPurple : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppColors.mainPurple
                      : AppColors.borderGray,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                labels[i],
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.primaryDarkText,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _TypeGrid extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  static const _types = ['apartment', 'villa', 'pg', 'commercial'];
  static const _icons = [
    Icons.apartment_outlined,
    Icons.house_outlined,
    Icons.hotel_outlined,
    Icons.business_outlined,
  ];

  const _TypeGrid({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_types.length, (i) {
        final isSelected = _types[i] == selected;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(_types[i]),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: EdgeInsets.only(right: i < _types.length - 1 ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.mainPurple.withOpacity(0.1)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppColors.mainPurple
                      : AppColors.borderGray,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_icons[i],
                      size: 22,
                      color: isSelected
                          ? AppColors.mainPurple
                          : AppColors.secondaryGrayText),
                  const SizedBox(height: 4),
                  Text(
                    _types[i][0].toUpperCase() + _types[i].substring(1),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppColors.mainPurple
                          : AppColors.secondaryGrayText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final List<TextInputFormatter> inputFormatters;
  final String? Function(String?)? validator;
  final int maxLines;

  const _Field({
    required this.label,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.inputFormatters = const [],
    this.validator,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.lightGrayBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.mainPurple, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade400),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}
