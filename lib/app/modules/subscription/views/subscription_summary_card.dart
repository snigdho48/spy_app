import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spy_love/app/core/navigation/app_navigator.dart';
import 'package:spy_love/app/modules/auth/controllers/auth_controller.dart';
import 'package:spy_love/app/routes/app_routes.dart';

class SubscriptionSummaryCard extends StatelessWidget {
  const SubscriptionSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        final user = auth.user;
        final sub = user?.subscription;
        if (user == null || user.needsWorkspace || sub == null) {
          return const SizedBox.shrink();
        }

        return Card(
          child: ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text('${sub.planName} plan'),
            subtitle: Text(
              '${sub.monitoredSeats} user${sub.monitoredSeats == 1 ? '' : 's'} · '
              '${sub.priceMonthlyUsd == 0 ? 'Free' : '\$${sub.priceMonthlyUsd.toStringAsFixed(2)} / month'}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => AppNavigator.toNamed(AppRoutes.subscriptions),
          ),
        );
      },
    );
  }
}
