import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Banner informatif untuk status mode lokal/offline atau galat sinkronisasi API.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.onRetry,
    this.isOfflineMode = false,
    this.actionLabel,
  });

  final String message;
  final VoidCallback? onRetry;
  final bool isOfflineMode;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final bgColor = isOfflineMode ? c.subtleBg : c.dangerBg;
    final fgColor = isOfflineMode ? c.ink : c.danger;
    final borderColor = isOfflineMode ? c.borderSubtle : c.danger;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        children: [
          Icon(
            isOfflineMode ? Icons.cloud_off_outlined : Icons.error_outline,
            size: 20,
            color: fgColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: fgColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: fgColor,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(
                actionLabel ?? (isOfflineMode ? 'Sinkronkan' : 'Coba Lagi'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
