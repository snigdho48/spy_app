class SubscriptionInfo {
  const SubscriptionInfo({
    required this.planCode,
    required this.planName,
    required this.isActive,
    required this.priceMonthlyUsd,
    required this.maxDevices,
    required this.maxMembers,
    required this.eventRetentionDays,
    required this.features,
    this.monitoredSeats = 1,
    this.pricePerUserUsd = 0,
    this.featurePricePerUserUsd = 0,
    this.unitPriceUsd = 0,
    this.featureLabels = const [],
    this.billingInterval = 'month',
    this.trialEndsAt,
    this.trialExpired = false,
    this.paidUntil,
    this.paidExpired = false,
    this.paymentRequired = false,
    this.pendingPayment,
  });

  final String planCode;
  final String planName;
  final bool isActive;
  final double priceMonthlyUsd;
  final double pricePerUserUsd;
  final double featurePricePerUserUsd;
  final double unitPriceUsd;
  final int maxDevices;
  final int maxMembers;
  final int monitoredSeats;
  final int eventRetentionDays;
  final List<String> features;
  final List<String> featureLabels;
  final String billingInterval;
  final String? trialEndsAt;
  final bool trialExpired;
  final String? paidUntil;
  final bool paidExpired;
  final bool paymentRequired;
  final PendingPayment? pendingPayment;

  factory SubscriptionInfo.fromJson(Map<String, dynamic> json) {
    return SubscriptionInfo(
      planCode: json['plan_code'] as String? ?? 'free',
      planName: json['plan_name'] as String? ?? 'Free',
      isActive: json['is_active'] as bool? ?? false,
      priceMonthlyUsd: (json['price_monthly_usd'] as num?)?.toDouble() ?? 0,
      pricePerUserUsd: (json['price_per_user_usd'] as num?)?.toDouble() ?? 0,
      featurePricePerUserUsd:
          (json['feature_price_per_user_usd'] as num?)?.toDouble() ?? 0,
      unitPriceUsd: (json['unit_price_usd'] as num?)?.toDouble() ?? 0,
      maxDevices: json['max_devices'] as int? ?? 1,
      maxMembers: json['max_members'] as int? ?? 2,
      monitoredSeats: json['monitored_seats'] as int? ?? 1,
      eventRetentionDays: json['event_retention_days'] as int? ?? 7,
      features: (json['features'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      featureLabels: (json['feature_labels'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      billingInterval: json['billing_interval'] as String? ?? 'month',
      trialEndsAt: json['trial_ends_at'] as String?,
      trialExpired: json['trial_expired'] as bool? ?? false,
      paidUntil: json['paid_until'] as String?,
      paidExpired: json['paid_expired'] as bool? ?? false,
      paymentRequired: json['payment_required'] as bool? ?? false,
      pendingPayment: json['pending_payment'] is Map<String, dynamic>
          ? PendingPayment.fromJson(
              json['pending_payment'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class PendingPayment {
  const PendingPayment({
    required this.id,
    required this.planCode,
    required this.monitoredSeats,
    required this.featureCodes,
    required this.amountUsd,
    required this.status,
  });

  final String id;
  final String planCode;
  final int monitoredSeats;
  final List<String> featureCodes;
  final double amountUsd;
  final String status;

  factory PendingPayment.fromJson(Map<String, dynamic> json) {
    return PendingPayment(
      id: json['id'] as String? ?? '',
      planCode: json['plan_code'] as String? ?? '',
      monitoredSeats: json['monitored_seats'] as int? ?? 1,
      featureCodes: (json['feature_codes'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      amountUsd: (json['amount_usd'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'pending',
    );
  }
}

class SubscribeResult {
  const SubscribeResult({
    required this.subscription,
    required this.paymentRequired,
    this.pendingPayment,
  });

  final SubscriptionInfo subscription;
  final bool paymentRequired;
  final PendingPayment? pendingPayment;
}

class SubscriptionPlan {
  const SubscriptionPlan({
    required this.code,
    required this.name,
    required this.priceMonthlyUsd,
    required this.maxDevices,
    required this.maxMembers,
    required this.eventRetentionDays,
    required this.features,
    this.pricePerUserUsd = 0,
    this.trialDays = 0,
  });

  final String code;
  final String name;
  final double priceMonthlyUsd;
  final double pricePerUserUsd;
  final int maxDevices;
  final int maxMembers;
  final int eventRetentionDays;
  final int trialDays;
  final List<String> features;

  bool get isFree => code == 'free' || pricePerUserUsd == 0;

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final perUser =
        (json['price_per_user_usd'] as num?)?.toDouble() ??
        (json['price_monthly_usd'] as num).toDouble();
    return SubscriptionPlan(
      code: json['code'] as String,
      name: json['name'] as String,
      priceMonthlyUsd: (json['price_monthly_usd'] as num).toDouble(),
      pricePerUserUsd: perUser,
      maxDevices: json['max_devices'] as int,
      maxMembers: json['max_members'] as int,
      eventRetentionDays: json['event_retention_days'] as int,
      trialDays: json['trial_days'] as int? ?? 0,
      features: (json['features'] as List<dynamic>)
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class PackageFeature {
  const PackageFeature({
    required this.code,
    required this.name,
    required this.description,
    required this.pricePerUserUsd,
    required this.includedInFree,
  });

  final String code;
  final String name;
  final String description;
  final double pricePerUserUsd;
  final bool includedInFree;

  factory PackageFeature.fromJson(Map<String, dynamic> json) {
    return PackageFeature(
      code: json['code'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      pricePerUserUsd: (json['price_per_user_usd'] as num?)?.toDouble() ?? 0,
      includedInFree: json['included_in_free'] as bool? ?? false,
    );
  }
}

class PackageCatalog {
  const PackageCatalog({required this.plans, required this.features});

  final List<SubscriptionPlan> plans;
  final List<PackageFeature> features;
}

class PackageQuote {
  const PackageQuote({
    required this.planCode,
    required this.planName,
    required this.monitoredSeats,
    required this.featureCodes,
    required this.packagePricePerUserUsd,
    required this.featurePricePerUserUsd,
    required this.unitPriceUsd,
    required this.priceMonthlyUsd,
  });

  final String planCode;
  final String planName;
  final int monitoredSeats;
  final List<String> featureCodes;
  final double packagePricePerUserUsd;
  final double featurePricePerUserUsd;
  final double unitPriceUsd;
  final double priceMonthlyUsd;

  factory PackageQuote.fromJson(Map<String, dynamic> json) {
    return PackageQuote(
      planCode: json['plan_code'] as String,
      planName: json['plan_name'] as String? ?? '',
      monitoredSeats: json['monitored_seats'] as int? ?? 1,
      featureCodes: (json['feature_codes'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      packagePricePerUserUsd:
          (json['package_price_per_user_usd'] as num?)?.toDouble() ?? 0,
      featurePricePerUserUsd:
          (json['feature_price_per_user_usd'] as num?)?.toDouble() ?? 0,
      unitPriceUsd: (json['unit_price_usd'] as num?)?.toDouble() ?? 0,
      priceMonthlyUsd: (json['price_monthly_usd'] as num?)?.toDouble() ?? 0,
    );
  }
}
