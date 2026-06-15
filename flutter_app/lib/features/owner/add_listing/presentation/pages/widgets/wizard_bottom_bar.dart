import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_colors.dart';

class WizardBottomBar extends StatelessWidget {
  final VoidCallback? onNext;
  final String nextLabel;
  final bool isLoading;
  final VoidCallback? onBack;

  const WizardBottomBar({
    super.key,
    required this.onNext,
    this.nextLabel = 'Continue',
    this.isLoading = false,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final enabled = onNext != null && !isLoading;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomPad),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: enabled
                ? AppColors.heroGradient
                : const LinearGradient(
                    colors: [Color(0xFFD6CEFC), Color(0xFFD6CEFC)]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppColors.mainPurple.withOpacity(0.30),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : [],
          ),
          child: MaterialButton(
            onPressed: isLoading ? null : onNext,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        nextLabel,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: enabled
                              ? Colors.white
                              : Colors.white.withOpacity(0.6),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: enabled
                            ? Colors.white
                            : Colors.white.withOpacity(0.6),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
