import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/theme/app_colors.dart';
import '../bloc/leads_management_bloc.dart';
import '../bloc/leads_management_event.dart';
import '../bloc/leads_management_state.dart';

/// Shows a bottom sheet for a buyer to express interest in a listing.
/// Call [showExpressInterestSheet] from any page.
Future<void> showExpressInterestSheet(
  BuildContext context, {
  required String listingId,
  required String listingTitle,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider(
      create: (_) => di.sl<LeadsManagementBloc>(),
      child: _ExpressInterestSheet(
        listingId: listingId,
        listingTitle: listingTitle,
      ),
    ),
  );
}

class _ExpressInterestSheet extends StatefulWidget {
  final String listingId;
  final String listingTitle;

  const _ExpressInterestSheet({
    required this.listingId,
    required this.listingTitle,
  });

  @override
  State<_ExpressInterestSheet> createState() => _ExpressInterestSheetState();
}

class _ExpressInterestSheetState extends State<_ExpressInterestSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final message = _controller.text.trim();
    context.read<LeadsManagementBloc>().add(
          LeadCreateRequested(
            listingId: widget.listingId,
            message: message.isNotEmpty ? message : null,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return BlocConsumer<LeadsManagementBloc, LeadsManagementState>(
      listener: (context, state) {
        if (state.status == LeadsManagementStatus.success) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message ?? 'Interest expressed!'),
              backgroundColor: Colors.green,
            ),
          );
        }
        if (state.status == LeadsManagementStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message ?? 'Something went wrong.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state.status == LeadsManagementStatus.loading;
        return Container(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderGray,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.veryLightPurpleBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.favorite_border_rounded,
                        color: AppColors.mainPurple, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Express Interest',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDarkText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.listingTitle,
                          style: const TextStyle(
                            color: AppColors.secondaryGrayText,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Message (optional)',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDarkText,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                maxLines: 4,
                enabled: !isLoading,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText:
                      'e.g. I\'m available on weekends and would like to know more about the price...',
                  filled: true,
                  fillColor: AppColors.lightGrayBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isLoading ? null : () => _submit(context),
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(isLoading ? 'Sending...' : 'Express Interest'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainPurple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
