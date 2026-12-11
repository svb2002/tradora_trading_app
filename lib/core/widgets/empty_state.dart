import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: const BoxDecoration(color: AppColors.violetTint, shape: BoxShape.circle),
            child: Icon(icon, size: 40, color: AppColors.violet),
          ),
          const SizedBox(height: 20),
          Text(title, style: AppText.title(20), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            message,
            style: AppText.label(14).copyWith(height: 1.4),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 24), action!],
        ],
      ),
    );
  }
}
