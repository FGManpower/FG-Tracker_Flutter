class TrialModuleItem {
  final String module;
  final String name;
  final String description;
  final bool trialSupported;
  final int trialDays;
  final String status; // not_started, active, expired, subscribed, paid_only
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
  });

  factory TrialModuleItem.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v, [int fallback = 0]) {
      if (v == null) return fallback;
      if (v is int) return v;
      return int.tryParse(v.toString()) ?? fallback;
    }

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
    );
  }
}

class TrialOverviewModel {
  final int trialDays;
  final bool hasAnyActiveTrial;
  final bool hasAnyEligibleTrial;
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
      activeTrialCount: parseInt(json['activeTrialCount'], 0),
      maxRemainingDays: parseInt(json['maxRemainingDays'], 0),
      shouldShowTrialOverview: json['shouldShowTrialOverview'] == true,
      modules: modulesList,
    );
  }
}
