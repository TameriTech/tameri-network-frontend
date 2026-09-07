import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class TameriLoadingIndicator extends StatelessWidget {
  final double size;
  final String? message;

  const TameriLoadingIndicator({
    super.key,
    this.size = 40,
    this.message = 'Loading...',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
            backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Text(
            message!,
            style: TextStyle(
              color: AppColors.primaryBlue.withOpacity(0.7),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
