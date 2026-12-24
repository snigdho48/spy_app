import 'dart:async';

import 'package:flutter/material.dart';
import 'package:spy_love/app/core/navigation/app_navigator.dart';
import 'package:spy_love/app/modules/auth/controllers/auth_controller.dart';
import 'package:spy_love/app/modules/auth/models/auth_user.dart';
import 'package:spy_love/app/modules/subscription/models/subscription_models.dart';
import 'package:spy_love/app/modules/subscription/repositories/subscription_repository.dart';

class SubscriptionController extends ChangeNotifier {
  SubscriptionController(this._repository);

  final SubscriptionRepository _repository;
  AuthController? _auth;
  bool _wasLoggedIn = false;

  List<SubscriptionPlan> plans = <SubscriptionPlan>[];
  List<PackageFeature> catalogFeatures = <PackageFeature>[];
  SubscriptionInfo? current;
  bool needsWorkspace = false;
  bool isLoading = false;
  String errorMessage = '';

  int wizardStep = 0;
  String? selectedPlanCode;
  final Set<String> selectedFeatureCodes = <String>{};
  int monitoredSeats = 1;
  bool isSubmitting = false;
  int _quoteSeq = 0;
  List<Map<String, dynamic>> members = <Map<String, dynamic>>[];

  void bindAuth(AuthController auth) {
    _auth?.removeListener(_onAuthChanged);
    _auth = auth;
    _auth!.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  void _onAuthChanged() {
    final loggedIn = _auth?.isLoggedIn ?? false;
    if (loggedIn == _wasLoggedIn) return;
    _wasLoggedIn = loggedIn;
    if (loggedIn) {
      applyFromUser(_auth?.user);
      loadPlans();
      loadCurrent();
      loadMembers();
    } else {
      plans = <SubscriptionPlan>[];
      catalogFeatures = <PackageFeature>[];
      current = null;
      needsWorkspace = true;
      members = <Map<String, dynamic>>[];
      errorMessage = '';
      resetWizard();
      notifyListeners();
    }
  }

  void applyFromUser(AuthUser? value) {
    needsWorkspace = value?.needsWorkspace ?? true;
    current = value?.subscription;
    notifyListeners();
  }

  SubscriptionPlan? get selectedPlan {
    for (final plan in plans) {
      if (plan.code == selectedPlanCode) return plan;
    }
    return null;
  }

  double get featureUnitPrice {
    var total = 0.0;
    for (final feature in catalogFeatures) {
      if (selectedFeatureCodes.contains(feature.code)) {
        total += feature.pricePerUserUsd;
      }
    }
    return total;
  }

  double get unitPrice {
    final plan = selectedPlan;
    if (plan == null || plan.isFree) return 0;
    return plan.pricePerUserUsd + featureUnitPrice;
  }

  double get monthlyTotal =>
      quotedMonthlyTotal ?? (unitPrice * monitoredSeats);

  double? quotedMonthlyTotal;
  double? quotedUnitPrice;

  void resetWizard() {
    wizardStep = 0;
    selectedPlanCode = current?.planCode;
    selectedFeatureCodes
      ..clear()
      ..addAll(current?.features ?? const <String>[]);
    monitoredSeats = current?.monitoredSeats ?? 1;
  }

  void selectPlan(String code) {
    selectedPlanCode = code;
    quotedMonthlyTotal = null;
    quotedUnitPrice = null;
    final plan = selectedPlan;
    if (plan == null) return;
    if (plan.isFree) {
      monitoredSeats = 1;
      selectedFeatureCodes
        ..clear()
        ..addAll(
          catalogFeatures
              .where((feature) => feature.includedInFree)
              .map((feature) => feature.code),
        );
      wizardStep = 2;
      unawaited(refreshQuote());
    } else {
      if (monitoredSeats < 1) monitoredSeats = 1;
      if (monitoredSeats > plan.maxDevices) {
        monitoredSeats = plan.maxDevices;
      }
      wizardStep = 1;
    }
    notifyListeners();
  }

  void toggleFeature(String code) {
    if (selectedFeatureCodes.contains(code)) {
      selectedFeatureCodes.remove(code);
    } else {
      selectedFeatureCodes.add(code);
    }
    quotedMonthlyTotal = null;
    quotedUnitPrice = null;
    notifyListeners();
  }

  void goToSeats() {
    if (selectedFeatureCodes.isEmpty) {
      errorMessage = 'Select at least one feature';
      notifyListeners();
      return;
    }
    errorMessage = '';
    quotedMonthlyTotal = null;
    quotedUnitPrice = null;
    wizardStep = 2;
    notifyListeners();
    unawaited(refreshQuote());
  }

  void setSeats(int value) {
    final plan = selectedPlan;
    final max = plan?.maxDevices ?? 1;
    monitoredSeats = value.clamp(1, max);
    quotedMonthlyTotal = null;
    quotedUnitPrice = null;
    notifyListeners();
    unawaited(refreshQuote());
  }

  Future<void> refreshQuote() async {
    final plan = selectedPlan;
    if (plan == null) return;
    final seq = ++_quoteSeq;
    final result = await _repository.quote(
      planCode: plan.code,
      monitoredSeats: plan.isFree ? 1 : monitoredSeats,
      featureCodes: plan.isFree
          ? catalogFeatures
              .where((feature) => feature.includedInFree)
              .map((feature) => feature.code)
              .toList()
          : selectedFeatureCodes.toList(),
    );
    if (seq != _quoteSeq) return;
    result.fold(
      (quote) {
        quotedMonthlyTotal = quote.priceMonthlyUsd;
        quotedUnitPrice = quote.unitPriceUsd;
        errorMessage = '';
      },
      (error) => errorMessage = error,
    );
    notifyListeners();
  }

  void goBack() {
    if (wizardStep == 0) return;
    if (selectedPlan?.isFree == true) {
      wizardStep = 0;
    } else {
      wizardStep -= 1;
    }
    notifyListeners();
  }

  Future<void> loadPlans() async {
    isLoading = true;
    errorMessage = '';
    notifyListeners();
    final result = await _repository.listPlans();
    result.fold(
      (catalog) {
        plans = catalog.plans;
        catalogFeatures = catalog.features;
        if (selectedPlanCode == null) resetWizard();
      },
      (error) => errorMessage = error,
    );
    isLoading = false;
    notifyListeners();
  }

  Future<void> loadCurrent() async {
    final result = await _repository.getCurrent();
    result.fold(
      (data) {
        needsWorkspace = data['needs_workspace'] as bool? ?? false;
        final sub = data['subscription'];
        if (sub is Map<String, dynamic>) {
          current = SubscriptionInfo.fromJson(sub);
        } else {
          current = null;
        }
        if (current != null) _syncAuthUser(current!);
      },
      (error) => errorMessage = error,
    );
    notifyListeners();
  }

  Future<void> loadMembers() async {
    final result = await _repository.listMembers();
    result.fold(
      (rows) => members = rows,
      (error) => errorMessage = error,
    );
    notifyListeners();
  }

  Future<bool> inviteMember(String email, String role) async {
    errorMessage = '';
    notifyListeners();
    final result = await _repository.inviteMember(email: email, role: role);
    return result.fold(
      (_) {
        unawaited(loadMembers());
        AppNavigator.snackbar('Member invited', '$email can now open this workspace.');
        return true;
      },
      (error) {
        errorMessage = error;
        notifyListeners();
        return false;
      },
    );
  }

  Future<bool> subscribeSelected() async {
    if (isSubmitting) return false;
    final plan = selectedPlan;
    if (plan == null) {
      errorMessage = 'Choose a package first';
      notifyListeners();
      return false;
    }
    errorMessage = '';
    isSubmitting = true;
    notifyListeners();
    final result = await _repository.subscribe(
      planCode: plan.code,
      monitoredSeats: plan.isFree ? 1 : monitoredSeats,
      featureCodes: plan.isFree
          ? catalogFeatures
              .where((feature) => feature.includedInFree)
              .map((feature) => feature.code)
              .toList()
          : selectedFeatureCodes.toList(),
    );
    isSubmitting = false;
    return result.fold(
      (payload) {
        final info = payload.subscription;
        current = info;
        _syncAuthUser(info);
        resetWizard();
        if (payload.paymentRequired) {
          final amount = payload.pendingPayment?.amountUsd ?? 0;
          AppNavigator.snackbar(
            'Payment pending',
            'Monthly package request saved for \$${amount.toStringAsFixed(2)}. Staff will confirm payment before the paid package starts.',
          );
        } else {
          AppNavigator.snackbar(
            'Package updated',
            plan.isFree
                ? 'You are on the Free plan for 1 user until ${info.trialEndsAt ?? 'the trial ends'}'
                : '${info.planName}: ${info.monitoredSeats} users, \$${info.priceMonthlyUsd.toStringAsFixed(2)} / month',
          );
        }
        notifyListeners();
        return true;
      },
      (error) {
        errorMessage = error;
        notifyListeners();
        return false;
      },
    );
  }

  Future<bool> createWorkspace(String name) async {
    errorMessage = '';
    notifyListeners();
    final result = await _repository.createWorkspace(name);
    return result.fold(
      (data) {
        needsWorkspace = false;
        final sub = data['subscription'];
        if (sub is Map<String, dynamic>) {
          current = SubscriptionInfo.fromJson(sub);
        }
        final tenant = data['tenant'] as Map<String, dynamic>?;
        final auth = _auth;
        final user = auth?.user;
        if (auth != null && user != null && tenant != null) {
          auth.applyUser(
            user.copyWith(
              tenantName: tenant['name'] as String?,
              role: data['role'] as String?,
              needsWorkspace: false,
              subscription: current,
            ),
          );
        }
        AppNavigator.snackbar('Workspace ready', 'You can now pair devices and monitor.');
        notifyListeners();
        return true;
      },
      (error) {
        errorMessage = error;
        notifyListeners();
        return false;
      },
    );
  }

  void _syncAuthUser(SubscriptionInfo info) {
    final auth = _auth;
    final user = auth?.user;
    if (auth != null && user != null) {
      auth.applyUser(user.copyWith(subscription: info));
    }
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChanged);
    super.dispose();
  }
}
