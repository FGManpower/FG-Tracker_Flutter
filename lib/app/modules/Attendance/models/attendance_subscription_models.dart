import 'package:fgtracker/app/Core/util/currency_format.dart';
import 'package:fgtracker/app/Model/trial_overview_model.dart';

class AttendancePlanModel {
  final int id;
  final String name;
  final String? description;
  final String billingInterval;
  final int durationMonths;
  final int? durationDays;
  final double pricePerMember;
  final bool safeZoneAddonEnabled;
  final double safeZoneAddonPrice;
  final String currency;
  final int minMembers;
  final int? maxMembers;

  AttendancePlanModel({
    required this.id,
    required this.name,
    this.description,
    required this.billingInterval,
    required this.durationMonths,
    this.durationDays,
    required this.pricePerMember,
    this.safeZoneAddonEnabled = false,
    this.safeZoneAddonPrice = 0,
    required this.currency,
    required this.minMembers,
    this.maxMembers,
  });

  factory AttendancePlanModel.fromJson(Map<String, dynamic> json) {
    return AttendancePlanModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      billingInterval: (json['billingInterval'] ?? 'monthly').toString(),
      durationMonths: (json['durationMonths'] as num?)?.toInt() ?? 1,
      durationDays: (json['durationDays'] as num?)?.toInt(),
      pricePerMember: double.tryParse('${json['pricePerMember'] ?? 0}') ?? 0.0,
      safeZoneAddonEnabled: json['safeZoneAddonEnabled'] == true,
      safeZoneAddonPrice:
          double.tryParse('${json['safeZoneAddonPrice'] ?? 0}') ?? 0.0,
      currency: (json['currency'] ?? 'INR').toString().toUpperCase(),
      minMembers: (json['minMembers'] as num?)?.toInt() ?? 1,
      maxMembers: (json['maxMembers'] as num?)?.toInt(),
    );
  }

  String get durationFullLabel {
    if (billingInterval == 'days' && (durationDays ?? 0) > 0) {
      final d = durationDays!;
      return '$d ${d == 1 ? 'day' : 'days'}';
    }
    return '$durationMonths ${durationMonths == 1 ? 'month' : 'months'}';
  }

  AttendancePlanModel copyWithPrice({
    required double pricePerMember,
    required String currency,
  }) {
    return AttendancePlanModel(
      id: id,
      name: name,
      description: description,
      billingInterval: billingInterval,
      durationMonths: durationMonths,
      durationDays: durationDays,
      pricePerMember: pricePerMember,
      safeZoneAddonEnabled: safeZoneAddonEnabled,
      safeZoneAddonPrice: safeZoneAddonPrice,
      currency: currency,
      minMembers: minMembers,
      maxMembers: maxMembers,
    );
  }
}

class AttendancePricingModel {
  final double pricePerMember;
  final int purchasedSeats;
  final bool includeSafeZone;
  final double safeZoneAddonAmount;
  final double subtotal;
  final double discountAmount;
  final double amountAfterDiscount;
  final String taxName;
  final bool isExport;
  final double gstPercent;
  final double gstAmount;
  final double finalAmount;

  AttendancePricingModel({
    required this.pricePerMember,
    required this.purchasedSeats,
    this.includeSafeZone = false,
    this.safeZoneAddonAmount = 0,
    required this.subtotal,
    required this.discountAmount,
    required this.amountAfterDiscount,
    required this.taxName,
    required this.isExport,
    required this.gstPercent,
    required this.gstAmount,
    required this.finalAmount,
  });

  factory AttendancePricingModel.fromJson(Map<String, dynamic> json) {
    return AttendancePricingModel(
      pricePerMember: double.tryParse('${json['pricePerMember'] ?? 0}') ?? 0.0,
      purchasedSeats: (json['purchasedSeats'] as num?)?.toInt() ?? 1,
      includeSafeZone: json['includeSafeZone'] == true,
      safeZoneAddonAmount:
          double.tryParse('${json['safeZoneAddonAmount'] ?? 0}') ?? 0.0,
      subtotal: double.tryParse('${json['subtotal'] ?? 0}') ?? 0.0,
      discountAmount: double.tryParse('${json['discountAmount'] ?? 0}') ?? 0.0,
      amountAfterDiscount:
          double.tryParse('${json['amountAfterDiscount'] ?? 0}') ?? 0.0,
      taxName: (json['taxName'] ?? 'GST').toString(),
      isExport: json['isExport'] == true,
      gstPercent: double.tryParse('${json['gstPercent'] ?? 0}') ?? 0.0,
      gstAmount: double.tryParse('${json['gstAmount'] ?? 0}') ?? 0.0,
      finalAmount: double.tryParse('${json['finalAmount'] ?? 0}') ?? 0.0,
    );
  }
}

class AttendanceOrderSummaryModel {
  final AttendancePlanModel plan;
  final int purchasedSeats;
  final String currency;
  final bool couponApplied;
  final String? couponCode;
  final AttendancePricingModel pricing;

  AttendanceOrderSummaryModel({
    required this.plan,
    required this.purchasedSeats,
    required this.currency,
    required this.couponApplied,
    this.couponCode,
    required this.pricing,
  });

  factory AttendanceOrderSummaryModel.fromJson(Map<String, dynamic> json) {
    final coupon = json['coupon'] as Map<String, dynamic>?;
    return AttendanceOrderSummaryModel(
      plan: AttendancePlanModel.fromJson(
        (json['plan'] as Map<String, dynamic>?) ?? const {},
      ),
      purchasedSeats: (json['purchasedSeats'] as num?)?.toInt() ?? 1,
      currency: (json['currency'] ?? 'INR').toString().toUpperCase(),
      couponApplied: json['couponApplied'] == true,
      couponCode: coupon?['code']?.toString(),
      pricing: AttendancePricingModel.fromJson(
        (json['pricing'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class AttendanceSubscriptionStatusModel {
  final bool allowed;
  final String accessType;
  final bool hasActiveSubscription;
  final bool hasSafeZone;
  final bool isExpired;
  final bool canStartTrial;
  final StarterOfferModel starterOffer;
  final bool canCreateAttendance;
  final int groupMemberCount;
  final int seatsUsed;
  final int seatsRemaining;
  final List<int> assignedMemberIds;
  final int? subscriptionId;
  final int? planId;
  final String? planName;
  final int purchasedSeats;
  final int daysRemaining;
  final String? expiresAt;

  AttendanceSubscriptionStatusModel({
    required this.allowed,
    required this.accessType,
    required this.hasActiveSubscription,
    this.hasSafeZone = false,
    this.isExpired = false,
    required this.canStartTrial,
    this.starterOffer = const StarterOfferModel(),
    required this.canCreateAttendance,
    required this.groupMemberCount,
    required this.seatsUsed,
    required this.seatsRemaining,
    required this.assignedMemberIds,
    this.subscriptionId,
    this.planId,
    this.planName,
    this.purchasedSeats = 0,
    this.daysRemaining = 0,
    this.expiresAt,
  });

  factory AttendanceSubscriptionStatusModel.fromJson(
      Map<String, dynamic> json) {
    final sub = json['subscription'] as Map<String, dynamic>?;
    final trial = json['trial'] as Map<String, dynamic>?;
    final rawStarter = json['starterOffer'];
    final rawIds = (json['assignedMemberIds'] as List?) ?? const [];
    return AttendanceSubscriptionStatusModel(
      allowed: json['allowed'] == true,
      accessType: (json['accessType'] ?? 'none').toString(),
      hasActiveSubscription: json['hasActiveSubscription'] == true,
      hasSafeZone: json['hasSafeZone'] == true || sub?['hasSafeZone'] == true,
      isExpired: json['isExpired'] == true,
      canStartTrial: json['canStartTrial'] == true,
      starterOffer: rawStarter is Map
          ? StarterOfferModel.fromJson(Map<String, dynamic>.from(rawStarter))
          : const StarterOfferModel(),
      canCreateAttendance: json['canCreateAttendance'] == true,
      groupMemberCount: (json['groupMemberCount'] as num?)?.toInt() ?? 1,
      seatsUsed: (json['seatsUsed'] as num?)?.toInt() ?? 0,
      seatsRemaining: (json['seatsRemaining'] as num?)?.toInt() ?? 0,
      assignedMemberIds: rawIds.map((e) => (e as num).toInt()).toList(),
      subscriptionId: (sub?['id'] as num?)?.toInt(),
      planId: (sub?['planId'] as num?)?.toInt(),
      planName: sub?['planName']?.toString(),
      purchasedSeats: (sub?['purchasedSeats'] as num?)?.toInt() ?? 0,
      daysRemaining:
          ((sub?['daysRemaining'] ?? trial?['daysRemaining']) as num?)
                  ?.toInt() ??
              0,
      expiresAt: (sub?['expiresAt'] ?? trial?['expiresAt'])?.toString(),
    );
  }
}

class AttendanceAssignedSeatModel {
  final int seatId;
  final int subscriptionId;
  final int groupId;
  final String groupName;
  final String planName;
  final String billingInterval;
  final String assignedByName;
  final String? startsAt;
  final String? expiresAt;
  final int daysRemaining;
  final String status;

  AttendanceAssignedSeatModel({
    required this.seatId,
    required this.subscriptionId,
    required this.groupId,
    required this.groupName,
    required this.planName,
    required this.billingInterval,
    required this.assignedByName,
    this.startsAt,
    this.expiresAt,
    required this.daysRemaining,
    required this.status,
  });

  factory AttendanceAssignedSeatModel.fromJson(Map<String, dynamic> json) {
    final assigner = json['assignedBy'] as Map<String, dynamic>?;
    return AttendanceAssignedSeatModel(
      seatId: (json['seatId'] as num?)?.toInt() ?? 0,
      subscriptionId: (json['subscriptionId'] as num?)?.toInt() ?? 0,
      groupId: (json['groupId'] as num?)?.toInt() ?? 0,
      groupName: (json['groupName'] ?? '').toString(),
      planName: (json['planName'] ?? 'Attendance Plan').toString(),
      billingInterval: (json['billingInterval'] ?? 'monthly').toString(),
      assignedByName: (assigner?['name'] ?? 'Group Admin').toString(),
      startsAt: json['startsAt']?.toString(),
      expiresAt: json['expiresAt']?.toString(),
      daysRemaining: (json['daysRemaining'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'active').toString(),
    );
  }
}

class AttendanceOwnedSubscriptionModel {
  final int id;
  final int? groupId;
  final String groupName;
  final int planId;
  final String planName;
  final String billingInterval;
  final String currency;
  final double pricePerMember;
  final int purchasedSeats;
  final int seatsUsed;
  final int seatsRemaining;
  final String? startsAt;
  final String? expiresAt;
  final int daysRemaining;
  final String status;
  final bool autoRenew;
  final bool isStarterPlan;

  AttendanceOwnedSubscriptionModel({
    required this.id,
    this.groupId,
    required this.groupName,
    required this.planId,
    required this.planName,
    required this.billingInterval,
    required this.currency,
    required this.pricePerMember,
    required this.purchasedSeats,
    required this.seatsUsed,
    required this.seatsRemaining,
    this.startsAt,
    this.expiresAt,
    required this.daysRemaining,
    required this.status,
    this.autoRenew = false,
    this.isStarterPlan = false,
  });

  factory AttendanceOwnedSubscriptionModel.fromJson(
      Map<String, dynamic> json) {
    return AttendanceOwnedSubscriptionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      groupId: (json['groupId'] as num?)?.toInt(),
      groupName: (json['groupName'] ?? 'All Admin Groups').toString(),
      planId: (json['planId'] as num?)?.toInt() ?? 0,
      planName: (json['planName'] ?? 'Attendance Plan').toString(),
      billingInterval: (json['billingInterval'] ?? 'monthly').toString(),
      currency: (json['currency'] ?? 'INR').toString().toUpperCase(),
      pricePerMember: double.tryParse('${json['pricePerMember'] ?? 0}') ?? 0.0,
      purchasedSeats: (json['purchasedSeats'] as num?)?.toInt() ?? 1,
      seatsUsed: (json['seatsUsed'] as num?)?.toInt() ?? 0,
      seatsRemaining: (json['seatsRemaining'] as num?)?.toInt() ?? 0,
      startsAt: json['startsAt']?.toString(),
      expiresAt: json['expiresAt']?.toString(),
      daysRemaining: (json['daysRemaining'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'active').toString(),
      autoRenew: json['autoRenew'] == true,
      isStarterPlan: json['isStarterPlan'] == true,
    );
  }
}

class AttendanceMyPlanModel {
  final bool canStartTrial;
  final String? trialStatus;
  final String? trialExpiresAt;
  final int trialDaysRemaining;
  final StarterOfferModel starterOffer;
  final List<AttendanceAssignedSeatModel> myAssignedPlans;
  final List<AttendanceOwnedSubscriptionModel> myOwnedSubscriptions;

  AttendanceMyPlanModel({
    this.canStartTrial = false,
    this.trialStatus,
    this.trialExpiresAt,
    this.trialDaysRemaining = 0,
    this.starterOffer = const StarterOfferModel(),
    required this.myAssignedPlans,
    required this.myOwnedSubscriptions,
  });

  factory AttendanceMyPlanModel.fromJson(Map<String, dynamic> json) {
    final trial = json['trial'] as Map<String, dynamic>?;
    final rawStarter = json['starterOffer'];
    final assigned = (json['myAssignedPlans'] as List?) ?? const [];
    final owned = (json['myOwnedSubscriptions'] as List?) ?? const [];
    return AttendanceMyPlanModel(
      canStartTrial: json['canStartTrial'] == true,
      trialStatus: trial?['status']?.toString(),
      trialExpiresAt: trial?['expiresAt']?.toString(),
      trialDaysRemaining: (trial?['daysRemaining'] as num?)?.toInt() ?? 0,
      starterOffer: rawStarter is Map
          ? StarterOfferModel.fromJson(Map<String, dynamic>.from(rawStarter))
          : const StarterOfferModel(),
      myAssignedPlans: assigned
          .whereType<Map<String, dynamic>>()
          .map(AttendanceAssignedSeatModel.fromJson)
          .toList(),
      myOwnedSubscriptions: owned
          .whereType<Map<String, dynamic>>()
          .map(AttendanceOwnedSubscriptionModel.fromJson)
          .toList(),
    );
  }
}

class AttendancePaymentOrderModel {
  final int paymentId;
  final String orderId;
  final String razorpayKeyId;
  final String razorpayOrderId;
  final int amountMinor;
  final String currency;
  final String customerName;
  final String customerEmail;
  final String customerContact;
  final AttendancePricingModel pricing;

  AttendancePaymentOrderModel({
    required this.paymentId,
    required this.orderId,
    required this.razorpayKeyId,
    required this.razorpayOrderId,
    required this.amountMinor,
    required this.currency,
    required this.customerName,
    required this.customerEmail,
    required this.customerContact,
    required this.pricing,
  });

  factory AttendancePaymentOrderModel.fromJson(Map<String, dynamic> json) {
    final payment = (json['payment'] as Map<String, dynamic>?) ?? const {};
    final rzp = (json['razorpay'] as Map<String, dynamic>?) ?? const {};
    final cust = (json['customer'] as Map<String, dynamic>?) ?? const {};
    final pricing = (json['pricing'] as Map<String, dynamic>?) ?? const {};
    return AttendancePaymentOrderModel(
      paymentId: (payment['id'] as num).toInt(),
      orderId: (payment['orderId'] ?? '').toString(),
      razorpayKeyId: (rzp['keyId'] ?? '').toString(),
      razorpayOrderId: (rzp['orderId'] ?? '').toString(),
      amountMinor: (rzp['amount'] as num).toInt(),
      currency: (rzp['currency'] ?? 'INR').toString().toUpperCase(),
      customerName: (cust['name'] ?? '').toString(),
      customerEmail: (cust['email'] ?? '').toString(),
      customerContact: (cust['contact'] ?? '').toString(),
      pricing: AttendancePricingModel.fromJson(pricing),
    );
  }
}

class AttendanceMyMembersRes {
  final bool status;
  final String message;
  final List<Map<String, dynamic>> members;
  final List<int> assignedMemberIds;
  final int purchasedSeats;
  final int seatsUsed;
  final int seatsRemaining;
  final int? subscriptionId;
  final List<Map<String, dynamic>> subscriptions;

  AttendanceMyMembersRes({
    required this.status,
    required this.message,
    required this.members,
    required this.assignedMemberIds,
    required this.purchasedSeats,
    required this.seatsUsed,
    required this.seatsRemaining,
    this.subscriptionId,
    this.subscriptions = const [],
  });

  factory AttendanceMyMembersRes.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final rawMembers = data['members'] as List<dynamic>? ?? [];
    final rawAssigned = data['assignedMemberIds'] as List<dynamic>? ?? [];
    final rawSubs = data['subscriptions'] as List<dynamic>? ?? [];
    return AttendanceMyMembersRes(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      members: rawMembers
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      assignedMemberIds: rawAssigned
          .map((e) => int.tryParse('$e') ?? 0)
          .where((e) => e > 0)
          .toList(),
      purchasedSeats: (data['purchasedSeats'] as num?)?.toInt() ?? 0,
      seatsUsed: (data['seatsUsed'] as num?)?.toInt() ?? 0,
      seatsRemaining: (data['seatsRemaining'] as num?)?.toInt() ?? 0,
      subscriptionId: (data['subscriptionId'] as num?)?.toInt(),
      subscriptions: rawSubs
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }
}

class AttendanceCouponModel {
  final int id;
  final String code;
  final String? description;
  final String discountType;
  final double discountValue;
  final double? maxDiscountAmount;
  final double estimatedDiscount;
  final bool isEligible;
  final String? ineligibleReason;

  AttendanceCouponModel({
    required this.id,
    required this.code,
    this.description,
    required this.discountType,
    required this.discountValue,
    this.maxDiscountAmount,
    this.estimatedDiscount = 0,
    this.isEligible = true,
    this.ineligibleReason,
  });

  factory AttendanceCouponModel.fromJson(Map<String, dynamic> json) {
    return AttendanceCouponModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json['code'] ?? '').toString(),
      description: json['description']?.toString(),
      discountType: (json['discountType'] ?? 'percentage').toString(),
      discountValue: double.tryParse('${json['discountValue'] ?? 0}') ?? 0.0,
      maxDiscountAmount: json['maxDiscountAmount'] != null
          ? double.tryParse('${json['maxDiscountAmount']}')
          : null,
      estimatedDiscount:
          double.tryParse('${json['estimatedDiscount'] ?? 0}') ?? 0.0,
      isEligible: json['isEligible'] != false,
      ineligibleReason: json['ineligibleReason']?.toString(),
    );
  }
}

String formatAttendanceCurrency(num amount, String currency) {
  return CurrencyFormat.format(amount, currency);
}
