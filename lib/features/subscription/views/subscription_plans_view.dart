import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spy_love/core/theme/app_colors.dart';
import 'package:spy_love/core/theme/app_tokens.dart';
import 'package:spy_love/shared/widgets/app_button.dart';
import 'package:spy_love/shared/widgets/app_card.dart';
import 'package:spy_love/shared/widgets/app_page.dart';
import 'package:spy_love/shared/widgets/app_states.dart';
import 'package:spy_love/shared/widgets/status_badge.dart';
import 'package:spy_love/features/subscription/controllers/subscription_controller.dart';
import 'package:spy_love/features/subscription/models/subscription_models.dart';

class SubscriptionPlansView extends StatelessWidget {
  const SubscriptionPlansView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SubscriptionController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Packages'),
        leading: controller.wizardStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: controller.goBack,
              )
            : null,
      ),
      body: controller.isLoading && controller.plans.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: LoadingSkeleton(lines: 3),
            )
          : AppPage(
              onRefresh: () async {
                await controller.loadPlans();
                await controller.loadCurrent();
              },
              children: [
                PageIntro(
                  title: _titleForStep(controller.wizardStep),
                  subtitle: _subtitleForStep(controller.wizardStep),
                ),
                if (controller.current != null) ...[
                  _CurrentPlanCard(info: controller.current!),
                  const SizedBox(height: 24),
                ],
                if (controller.errorMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ErrorState(
                      message: controller.errorMessage,
                      onRetry: controller.loadPlans,
                    ),
                  ),
                if (controller.wizardStep == 0) ...[
                  _PackageStep(controller: controller),
                  const SizedBox(height: 24),
                  _MembersCard(controller: controller),
                ],
                if (controller.wizardStep == 1)
                  _FeatureStep(controller: controller),
                if (controller.wizardStep == 2)
                  _SeatStep(controller: controller),
              ],
            ),
    );
  }

  String _titleForStep(int step) {
    switch (step) {
      case 1:
        return 'Choose features';
      case 2:
        return 'Choose users';
      default:
        return 'Choose a package';
    }
  }

  String _subtitleForStep(int step) {
    switch (step) {
      case 1:
        return 'Each selected feature adds to the monthly price per monitored user.';
      case 2:
        return 'Monthly total = (package price + feature prices) × number of users.';
      default:
        return 'Start with a 30-day Free plan for 1 user, or pick Personal, Family, or Distributor.';
    }
  }
}

class _CurrentPlanCard extends StatelessWidget {
  const _CurrentPlanCard({required this.info});

  final SubscriptionInfo info;

  @override
  Widget build(BuildContext context) {
    final price = info.priceMonthlyUsd == 0
        ? 'Free'
        : '\$${info.priceMonthlyUsd.toStringAsFixed(2)} / month';
    return AppCard(
      color: context.tokens.primarySoft,
      borderColor: AppColors.primary.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CURRENT PACKAGE',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            info.planName,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '${info.monitoredSeats} monitored user${info.monitoredSeats == 1 ? '' : 's'} · $price',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.tokens.secondaryText,
            ),
          ),
          if (info.planCode == 'free' && info.trialEndsAt != null) ...[
            const SizedBox(height: 4),
            Text(
              info.trialExpired
                  ? 'Free trial ended on ${info.trialEndsAt}. Choose a paid package to continue.'
                  : 'Free trial ends on ${info.trialEndsAt}.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.tokens.secondaryText,
              ),
            ),
          ],
          if (info.paymentRequired && info.pendingPayment != null) ...[
            const SizedBox(height: 4),
            Text(
              'Payment pending: ${info.pendingPayment!.planCode} · \$${info.pendingPayment!.amountUsd.toStringAsFixed(2)} / month. Staff must confirm payment before the paid package starts.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.tokens.secondaryText,
              ),
            ),
          ],
          if (info.paidExpired) ...[
            const SizedBox(height: 4),
            Text(
              'Monthly package expired. Renew to continue monitoring.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.tokens.secondaryText,
              ),
            ),
          ],
          const SizedBox(height: 12),
          StatusBadge(
            label: info.paymentRequired
                ? 'Payment pending'
                : (info.trialExpired || info.paidExpired
                      ? 'Inactive'
                      : 'Current'),
            tone: info.paymentRequired || info.trialExpired || info.paidExpired
                ? StatusTone.warning
                : StatusTone.success,
          ),
        ],
      ),
    );
  }
}

class _PackageStep extends StatelessWidget {
  const _PackageStep({required this.controller});

  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: controller.plans
          .map(
            (plan) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _PlanCard(plan: plan),
            ),
          )
          .toList(),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});

  final SubscriptionPlan plan;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SubscriptionController>();
    final isCurrent = controller.current?.planCode == plan.code;
    final price = plan.isFree
        ? 'Free for 30 days'
        : '\$${plan.pricePerUserUsd.toStringAsFixed(2)} / user / month';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Text(price, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            plan.isFree
                ? '1 monitored user'
                : '1 to ${plan.maxDevices} monitored users',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.tokens.secondaryText,
            ),
          ),
          const SizedBox(height: 12),
          ...plan.features.map(
            (feature) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.check, size: 16, color: context.tokens.consented),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(feature)),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (isCurrent)
            const Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(
                label: 'Current package',
                tone: StatusTone.success,
                pulse: true,
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: plan.isFree ? 'Use Free plan' : 'Select ${plan.name}',
            onPressed: () => controller.selectPlan(plan.code),
          ),
        ],
      ),
    );
  }
}

class _FeatureStep extends StatelessWidget {
  const _FeatureStep({required this.controller});

  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...controller.catalogFeatures.map(
          (feature) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => controller.toggleFeature(feature.code),
              child: Row(
                children: [
                  Checkbox(
                    value: controller.selectedFeatureCodes.contains(
                      feature.code,
                    ),
                    onChanged: (_) => controller.toggleFeature(feature.code),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feature.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          feature.description,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.tokens.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '+\$${feature.pricePerUserUsd.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Features add \$${controller.featureUnitPrice.toStringAsFixed(2)} per user.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Continue to user count',
          onPressed: controller.goToSeats,
        ),
      ],
    );
  }
}

class _SeatStep extends StatelessWidget {
  const _SeatStep({required this.controller});

  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    final plan = controller.selectedPlan;
    final isFree = plan?.isFree ?? true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                plan?.name ?? 'Package',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                isFree
                    ? 'Free includes 1 monitored user for 30 days.'
                    : 'How many users do you want to monitor?',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton(
                    onPressed: isFree
                        ? null
                        : () => controller.setSeats(
                            controller.monitoredSeats - 1,
                          ),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '${controller.monitoredSeats}',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  IconButton(
                    onPressed: isFree
                        ? null
                        : () => controller.setSeats(
                            controller.monitoredSeats + 1,
                          ),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                  const Spacer(),
                  Text(
                    isFree
                        ? 'Free'
                        : '\$${controller.monthlyTotal.toStringAsFixed(2)} / month',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              if (!isFree) ...[
                const SizedBox(height: 8),
                Text(
                  '\$${(controller.quotedUnitPrice ?? controller.unitPrice).toStringAsFixed(2)} per user × ${controller.monitoredSeats}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.tokens.secondaryText,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: isFree ? 'Start Free plan' : 'Request monthly package',
          loading: controller.isSubmitting,
          onPressed: controller.isSubmitting
              ? null
              : controller.subscribeSelected,
        ),
      ],
    );
  }
}

class _MembersCard extends StatefulWidget {
  const _MembersCard({required this.controller});

  final SubscriptionController controller;

  @override
  State<_MembersCard> createState() => _MembersCardState();
}

class _MembersCardState extends State<_MembersCard> {
  final _email = TextEditingController();
  String _role = 'monitor';

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxMembers = widget.controller.current?.maxMembers ?? 2;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Workspace members',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.controller.members.length} of $maxMembers seats used',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          ...widget.controller.members.map(
            (member) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('${member['email']} · ${member['role']}'),
            ),
          ),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Invite email'),
          ),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: _role,
            items: const [
              DropdownMenuItem(value: 'admin', child: Text('Admin')),
              DropdownMenuItem(value: 'monitor', child: Text('Monitor')),
              DropdownMenuItem(value: 'viewer', child: Text('Viewer')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _role = value);
            },
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Invite member',
            onPressed: () =>
                widget.controller.inviteMember(_email.text.trim(), _role),
          ),
        ],
      ),
    );
  }
}
