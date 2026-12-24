import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:spy_love/app/core/permissions/app_permission.dart';
import 'package:spy_love/app/core/permissions/permission_service.dart';
import 'package:spy_love/app/core/theme/app_tokens.dart';
import 'package:spy_love/app/core/widgets/app_button.dart';
import 'package:spy_love/app/core/widgets/app_card.dart';
import 'package:spy_love/app/core/widgets/app_page.dart';
import 'package:spy_love/app/core/widgets/status_badge.dart';

/// Permission setup for the monitored phone. Android still shows its own
/// dialogs and settings pages; the app can only request and then re-check.
class PermissionSetupView extends StatefulWidget {
  const PermissionSetupView({super.key});

  @override
  State<PermissionSetupView> createState() => _PermissionSetupViewState();
}

class _PermissionSetupViewState extends State<PermissionSetupView>
    with WidgetsBindingObserver {
  bool _busy = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PermissionService>().refreshStatuses();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<PermissionService>().refreshStatuses();
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions = context.watch<PermissionService>();
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final runtimeItems = [
      ...AppPermission.monitoring,
      if (_isAndroid) ...AppPermission.dataCollection,
    ];
    final specialItems = _isAndroid ? SpecialAndroidAccess.all : const <SpecialAndroidAccess>[];
    final total = runtimeItems.length + specialItems.length + (_isAndroid ? 1 : 0);
    final grantedRuntime = runtimeItems
        .where((item) => _isGranted(permissions.statuses[item.scope]))
        .length;
    final grantedSpecial =
        specialItems.where((item) => permissions.specialAccess[item.id] == true).length;
    final backgroundGranted =
        !_isAndroid || _isGranted(permissions.statuses['location_background']);
    final grantedCount =
        grantedRuntime + grantedSpecial + (backgroundGranted && _isAndroid ? 1 : 0);
    final progress = total == 0 ? 1.0 : grantedCount / total;
    final canContinue = permissions.setupComplete;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Grant device permissions'),
            Text(
              '● MUTUAL TRANSPARENCY ACTIVE',
              style: theme.textTheme.labelSmall?.copyWith(color: tokens.consented),
            ),
          ],
        ),
      ),
      body: AppPage(
        children: [
          Text(
            'STEP 2 OF 3 · DEVICE SETUP',
            style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: tokens.surfaceContainer,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '$grantedCount / $total Granted',
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Grant Device Permissions', style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Android and iOS always ask the person holding the phone. Spy Love can request each permission and open the matching settings page. It cannot grant them silently.',
            style: theme.textTheme.bodyMedium?.copyWith(color: tokens.secondaryText),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Request all permissions',
            icon: Icons.security,
            loading: _busy,
            onPressed: _busy
                ? null
                : () => _run(() async {
                      await permissions.requestSetupPermissions();
                    }),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final item in runtimeItems) ...[
            _PermissionCard(
              icon: _iconFor(item.scope),
              title: item.title,
              body: item.description,
              granted: _isGranted(permissions.statuses[item.scope]),
              buttonLabel: 'Grant ${item.title}',
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                        await permissions.requestScope(item.scope);
                      }),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_isAndroid) ...[
            _PermissionCard(
              icon: Icons.my_location,
              title: 'Background location',
              body:
                  'After foreground location is allowed, Android asks separately for Allow all the time.',
              granted: backgroundGranted,
              buttonLabel: 'Grant background location',
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                        await permissions.requestScope('location');
                      }),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final item in specialItems) ...[
              _PermissionCard(
                icon: _iconFor(item.id),
                title: item.title,
                body: item.description,
                granted: permissions.specialAccess[item.id] == true,
                buttonLabel: 'Open ${item.title} settings',
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          await permissions.openSpecialAccess(item.id);
                        }),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
          AppCard(
            color: tokens.surfaceContainerLow,
            elevated: false,
            child: Text(
              'If a permission stays denied, open system Settings and allow it there. Restricted settings on sideloaded Android builds can also block Usage Access and Notification Listener until you allow restricted settings for Spy Love.',
              style: theme.textTheme.bodyMedium?.copyWith(color: tokens.secondaryText),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: canContinue ? 'Continue' : 'Complete Permissions to Continue',
            icon: canContinue ? Icons.check : Icons.lock_outline,
            onPressed: canContinue ? () => Navigator.of(context).pop(true) : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Open app settings',
            variant: AppButtonVariant.secondary,
            icon: Icons.settings_outlined,
            onPressed: permissions.openAppSettingsPage,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Revocable anytime in device Settings',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(color: tokens.secondaryText),
          ),
        ],
      ),
    );
  }

  bool _isGranted(PermissionStatus? status) =>
      status == PermissionStatus.granted || status == PermissionStatus.limited;

  IconData _iconFor(String id) {
    return switch (id) {
      'location' => Icons.location_on_outlined,
      'notifications' => Icons.notifications_outlined,
      'pairing' => Icons.qr_code_scanner,
      'call_log' => Icons.call_outlined,
      'sms' => Icons.sms_outlined,
      'sim' => Icons.sim_card_outlined,
      'usage' => Icons.query_stats,
      'notification_listener' => Icons.notifications_active_outlined,
      'battery' => Icons.battery_saver_outlined,
      _ => Icons.security,
    };
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.granted,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool granted;
  final String buttonLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              StatusBadge(
                label: granted ? 'Granted' : 'Action Required',
                tone: granted ? StatusTone.success : StatusTone.warning,
                pulse: granted,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(body, style: theme.textTheme.bodyMedium?.copyWith(color: tokens.secondaryText)),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: granted ? 'Granted' : buttonLabel,
            icon: granted ? Icons.check : Icons.open_in_new,
            onPressed: granted ? null : onPressed,
          ),
        ],
      ),
    );
  }
}
