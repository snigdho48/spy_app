import 'package:flutter/material.dart';
import 'package:spy_love/app/core/config/app_config.dart';

/// Persistent offline bar in the same floating style as [SnackBarTheme].
class SpyOfflineBar extends StatelessWidget {
  const SpyOfflineBar({super.key});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
      child: Material(
        color: AppConfig.surface(context),
        elevation: 0,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.wifi_off, color: AppConfig.warningColor, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Check your internet and try again.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppConfig.onSurface(context),
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
