import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spy_love/app/core/navigation/app_transitions.dart';
import 'package:spy_love/app/core/storage/token_storage.dart';
import 'package:spy_love/app/modules/audit/views/audit_log_view.dart';
import 'package:spy_love/app/modules/auth/controllers/auth_controller.dart';
import 'package:spy_love/app/modules/auth/views/auth_view.dart';
import 'package:spy_love/app/modules/dashboard/models/device_model.dart';
import 'package:spy_love/app/modules/dashboard/repositories/device_repository.dart';
import 'package:spy_love/app/modules/dashboard/views/dashboard_view.dart';
import 'package:spy_love/app/modules/device_detail/controllers/device_detail_controller.dart';
import 'package:spy_love/app/modules/device_detail/repositories/event_repository.dart';
import 'package:spy_love/app/modules/device_detail/views/device_detail_view.dart';
import 'package:spy_love/app/modules/device_detail/views/event_detail_view.dart';
import 'package:spy_love/app/modules/pairing/views/pairing_complete_view.dart';
import 'package:spy_love/app/modules/pairing/views/pairing_initiate_view.dart';
import 'package:spy_love/app/modules/pairing/views/pairing_start_view.dart';
import 'package:spy_love/app/modules/pairing/views/permission_setup_view.dart';
import 'package:spy_love/app/modules/subscription/views/subscription_plans_view.dart';

abstract final class AppRoutes {
  static const login = '/';
  static const dashboard = '/';
  static const pairing = '/pairing';
  static const pairingInitiate = '/pairing/initiate';
  static const pairingComplete = '/pairing/complete';
  static const permissionSetup = '/pairing/permissions';
  static const subscriptions = '/subscriptions';
  static const deviceDetail = '/devices/detail';
  static const eventDetail = '/events/detail';
  static const audit = '/audit';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case pairing:
        return SpyPageRoute(
          settings: settings,
          builder: (_) => const PairingStartView(),
        );
      case pairingInitiate:
        return SpyPageRoute(
          settings: settings,
          builder: (_) => const PairingInitiateView(),
        );
      case pairingComplete:
        return SpyPageRoute(
          settings: settings,
          builder: (_) => const PairingCompleteView(),
        );
      case permissionSetup:
        return SpyPageRoute(
          settings: settings,
          builder: (_) => const PermissionSetupView(),
        );
      case subscriptions:
        return SpyPageRoute(
          settings: settings,
          builder: (_) => const SubscriptionPlansView(),
        );
      case audit:
        return SpyPageRoute(
          settings: settings,
          builder: (_) => const AuditLogView(),
        );
      case deviceDetail:
        final device = settings.arguments as DeviceModel;
        return SpyPageRoute(
          settings: settings,
          builder: (context) => ChangeNotifierProvider(
            create: (ctx) => DeviceDetailController(
              ctx.read<DeviceRepository>(),
              ctx.read<EventRepository>(),
              device,
              ctx.read<TokenStorage>(),
            ),
            child: const DeviceDetailView(),
          ),
        );
      case eventDetail:
        return SpyPageRoute(
          settings: settings,
          builder: (_) => EventDetailView(args: settings.arguments as Map<String, dynamic>? ?? {}),
        );
      default:
        return SpyPageRoute(
          settings: settings,
          builder: (_) => const AuthGate(),
        );
    }
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        if (!auth.isLoggedIn) return const AuthView();
        return const DashboardView();
      },
    );
  }
}
