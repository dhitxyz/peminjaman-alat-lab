import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Widget bersama untuk menampilkan kondisi kosong atau kondisi error dengan aksi opsional.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  /// Preset untuk state error dengan tombol coba lagi opsional.
  const EmptyState.error({
    super.key,
    this.icon = Icons.error_outline,
    this.title = 'Terjadi kesalahan',
    this.message,
    this.actionLabel = 'Coba Lagi',
    this.onAction,
  }) : isError = true;

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = isError ? AppTheme.dangerColor : AppTheme.primaryColor;
    final badgeBackground = isError
        ? AppTheme.dangerBackground
        : AppTheme.primaryColor.withValues(alpha: 0.10);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: badgeBackground,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Icon(icon, size: 32, color: accentColor),
              ),
              const SizedBox(height: AppTheme.spacingLg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              if (message != null && message!.trim().isNotEmpty) ...[
                const SizedBox(height: AppTheme.spacingSm),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.secondaryTextColor,
                  ),
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppTheme.spacingLg),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
