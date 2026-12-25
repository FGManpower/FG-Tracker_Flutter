import 'dart:io';

class StarterRenewalPlanModel {
  final int id;
  final String name;
  final double pricePerMember;
  final String currency;
  final String billingInterval;
  final int durationMonths;

  const StarterRenewalPlanModel({
    required this.id,
    required this.name,
    required this.pricePerMember,
    required this.currency,
    required this.billingInterval,
    required this.durationMonths,
  });

  factory StarterRenewalPlanModel.fromJson(Map<String, dynamic> json) {
    return StarterRenewalPlanModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      pricePerMember: (json['pricePerMember'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? 'INR',
      billingInterval: json['billingInterval']?.toString() ?? 'monthly',
      durationMonths: (json['durationMonths'] as num?)?.toInt() ?? 1,
    );
  }

  String get formattedPrice {
    final symbol = currency == 'INR' ? '₹' : (currency == 'USD' ? '\$' : '$currency ');
    final value = pricePerMember == pricePerMember.roundToDouble()
        ? pricePerMember.toInt().toString()
        : pricePerMember.toStringAsFixed(2);
    return '$symbol$value';
  }
}

class StarterOfferModel {
  final bool eligible;
  final num price;
  final num androidPrice;
  final num iosPrice;
  final String currency;
  final int durationDays;
  final String billingInterval;
  final int seats;
  final String? appleProductId;
  final StarterRenewalPlanModel? renewalPlan;

  const StarterOfferModel({
    this.eligible = false,
    this.price = 2,
    this.androidPrice = 2,
    this.iosPrice = 9,
    this.currency = 'INR',
    this.durationDays = 30,
    this.billingInterval = 'monthly',
    this.seats = 1,
    this.appleProductId,
    this.renewalPlan,
  });

  factory StarterOfferModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const StarterOfferModel();
    final rawRenewal = json['renewalPlan'];
    final currency = json['currency']?.toString() ?? 'INR';
    final androidP = (json['androidPrice'] as num?) ?? (currency == 'INR' ? 2 : 1);
    final iosP = (json['iosPrice'] as num?) ?? (currency == 'INR' ? 9 : 1);
    final platformPrice = Platform.isIOS ? iosP : androidP;
    return StarterOfferModel(
      eligible: json['eligible'] == true,
      price: platformPrice,
      androidPrice: androidP,
      iosPrice: iosP,
      currency: currency,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 30,
      billingInterval: json['billingInterval']?.toString() ?? 'monthly',
      seats: (json['seats'] as num?)?.toInt() ?? 1,
      appleProductId: json['appleProductId']?.toString(),
      renewalPlan: rawRenewal is Map
          ? StarterRenewalPlanModel.fromJson(Map<String, dynamic>.from(rawRenewal))
          : null,
    );
  }

  String get formattedPrice {
    final symbol = currency == 'INR' ? '₹' : '\$';
    final value = price == price.roundToDouble() ? price.toInt().toString() : price.toString();
    return '$symbol$value';
  }

  String get badgeLabel => 'Start @ $formattedPrice';
}

class TrialModuleItem {
  final String module;
  final String name;
  final String description;
  final bool trialSupported;
  final int trialDays;
  final String status; // not_started, active, expired, subscribed, paid_only, starter_available
  final bool isTrialActive;
  final bool isTrialExpired;
  final bool canStartTrial;
  final bool hasActiveSubscription;
  final String? startedAt;
  final String? expiresAt;
  final int daysRemaining;
  final int remainingSeconds;
  final int totalDurationSeconds;
  final int consumedSeconds;
  final StarterOfferModel starterOffer;

  TrialModuleItem({
    required this.module,
    required this.name,
    required this.description,
    required this.trialSupported,
    required this.trialDays,
    required this.status,
    required this.isTrialActive,
    required this.isTrialExpired,
    required this.canStartTrial,
    required this.hasActiveSubscription,
    this.startedAt,
    this.expiresAt,
    required this.daysRemaining,
    this.remainingSeconds = 0,
    this.totalDurationSeconds = 0,
    this.consumedSeconds = 0,
    this.starterOffer = const StarterOfferModel(),
  });

  bool get isStarterEligible => starterOffer.eligible && !hasActiveSubscription && !isTrialActive;

  factory TrialModuleItem.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v, [int fallback = 0]) {
      if (v == null) return fallback;
      if (v is int) return v;
      return int.tryParse(v.toString()) ?? fallback;
    }

    final rawStarter = json['starterOffer'];

    return TrialModuleItem(
      module: json['module']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      trialSupported: json['trialSupported'] == true,
      trialDays: parseInt(json['trialDays'], 0),
      status: json['status']?.toString() ?? 'not_started',
      isTrialActive: json['isTrialActive'] == true,
      isTrialExpired: json['isTrialExpired'] == true,
      canStartTrial: json['canStartTrial'] == true,
      hasActiveSubscription: json['hasActiveSubscription'] == true,
      startedAt: json['startedAt']?.toString(),
      expiresAt: json['expiresAt']?.toString(),
      daysRemaining: parseInt(json['daysRemaining'], 0),
      remainingSeconds: parseInt(json['remainingSeconds'], 0),
      totalDurationSeconds: parseInt(json['totalDurationSeconds'], 0),
      consumedSeconds: parseInt(json['consumedSeconds'], 0),
      starterOffer: rawStarter is Map
          ? StarterOfferModel.fromJson(Map<String, dynamic>.from(rawStarter))
          : const StarterOfferModel(),
    );
  }
}

class TrialOverviewModel {
  final int trialDays;
  final bool hasAnyActiveTrial;
  final bool hasAnyEligibleTrial;
  final bool hasAnyStarterOffer;
  final int activeTrialCount;
  final int maxRemainingDays;
  final bool shouldShowTrialOverview;
  final List<TrialModuleItem> modules;

  TrialModuleItem? moduleByKey(String key) {
    for (final m in modules) {
      if (m.module == key) return m;
    }
    return null;
  }

  TrialOverviewModel({
    required this.trialDays,
    required this.hasAnyActiveTrial,
    required this.hasAnyEligibleTrial,
    this.hasAnyStarterOffer = false,
    required this.activeTrialCount,
    required this.maxRemainingDays,
    required this.shouldShowTrialOverview,
    required this.modules,
  });

  factory TrialOverviewModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v, [int fallback = 0]) {
      if (v == null) return fallback;
      if (v is int) return v;
      return int.tryParse(v.toString()) ?? fallback;
    }

    final rawModules = json['modules'];
    final modulesList = rawModules is List
        ? rawModules
            .whereType<Map>()
            .map((m) => TrialModuleItem.fromJson(Map<String, dynamic>.from(m)))
            .toList()
        : <TrialModuleItem>[];

    return TrialOverviewModel(
      trialDays: parseInt(json['trialDays'], 7),
      hasAnyActiveTrial: json['hasAnyActiveTrial'] == true,
      hasAnyEligibleTrial: json['hasAnyEligibleTrial'] == true,
      hasAnyStarterOffer: json['hasAnyStarterOffer'] == true,
      activeTrialCount: parseInt(json['activeTrialCount'], 0),
      maxRemainingDays: parseInt(json['maxRemainingDays'], 0),
      shouldShowTrialOverview: json['shouldShowTrialOverview'] == true,
      modules: modulesList,
    );
  }
}
