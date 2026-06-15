import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_colors.dart';

class WizardSectionLabel extends StatelessWidget {
  final String text;
  final bool required;

  const WizardSectionLabel(this.text, {super.key, this.required = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDarkText,
            letterSpacing: 0.1,
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.mainPurple,
            ),
          ),
      ],
    );
  }
}
