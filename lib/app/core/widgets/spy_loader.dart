import 'package:flutter/material.dart';
import 'package:spy_love/app/core/config/app_config.dart';
import 'package:spy_love/app/core/theme/app_colors.dart';
import 'package:spy_love/app/core/theme/app_tokens.dart';

/// Branded request loader used by one_request custom builders.
class SpyLoader extends StatefulWidget {
  const SpyLoader({super.key, this.status});

  final String? status;

  @override
  State<SpyLoader> createState() => _SpyLoaderState();
}

class _SpyLoaderState extends State<SpyLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = (widget.status == null || widget.status!.trim().isEmpty)
        ? 'Please wait'
        : widget.status!.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 72,
          height: 72,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_pulse.value);
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 58 + (12 * t),
                    height: 58 + (12 * t),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.35 + (0.35 * t)),
                        width: 2,
                      ),
                    ),
                  ),
                  child!,
                ],
              );
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.health_and_safety_rounded,
                color: AppColors.white,
                size: 26,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppConfig.onSurface(context),
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
