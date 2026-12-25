import 'package:fgtracker/app/Core/constant/const_res.dart';

class BannerPlanPricing {
  final String currency;
  final double baseAmount;
  final double gstPercent;
  final double gstAmount;
  final double totalAmount;
  final int amountInMinorUnits;

  BannerPlanPricing({
    required this.currency,
    required this.baseAmount,
    required this.gstPercent,
    required this.gstAmount,
    required this.totalAmount,
    required this.amountInMinorUnits,
  });

  factory BannerPlanPricing.fromJson(Map<String, dynamic> json) {
    return BannerPlanPricing(
      currency: (json['currency'] ?? 'INR').toString().toUpperCase(),
      baseAmount: (json['baseAmount'] as num?)?.toDouble() ?? 0.0,
      gstPercent: (json['gstPercent'] as num?)?.toDouble() ?? 0.0,
      gstAmount: (json['gstAmount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      amountInMinorUnits: (json['amountInMinorUnits'] as num?)?.toInt() ?? 0,
    );
  }

  String formatAmount(double value) {
    switch (currency) {
      case 'USD':
        return '\$${value.toStringAsFixed(2)}';
      case 'INR':
        return '₹${value.toStringAsFixed(2)}';
      case 'EUR':
        return '€${value.toStringAsFixed(2)}';
      case 'GBP':
        return '£${value.toStringAsFixed(2)}';
      case 'JPY':
        return '¥${value.toStringAsFixed(0)}';
      default:
        return '$currency ${value.toStringAsFixed(2)}';
    }
  }
}

class BannerPlanModel {
  final int id;
  final String name;
  final String? description;
  final int durationDays;
  final int? slotNumber;
  final String advertiserType;
  final String targetScope;
  final int maxLocations;
  final double price;
  final String currency;
  final BannerPlanPricing pricing;

  BannerPlanModel({
    required this.id,
    required this.name,
    this.description,
    required this.durationDays,
    this.slotNumber,
    this.advertiserType = 'all',
    this.targetScope = 'all',
    this.maxLocations = 3,
    required this.price,
    required this.currency,
    required this.pricing,
  });

  factory BannerPlanModel.fromJson(Map<String, dynamic> json) {
    final pricingObj = BannerPlanPricing.fromJson(
      (json['pricing'] as Map<String, dynamic>?) ?? const {},
    );
    return BannerPlanModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 7,
      slotNumber: (json['slotNumber'] as num?)?.toInt(),
      advertiserType: (json['advertiserType'] ?? 'all').toString(),
      targetScope: (json['targetScope'] ?? 'all').toString(),
      maxLocations: (json['maxLocations'] as num?)?.toInt() ?? 3,
      price: (json['price'] as num?)?.toDouble() ?? pricingObj.baseAmount,
      currency: (json['currency'] ?? pricingObj.currency).toString().toUpperCase(),
      pricing: pricingObj,
    );
  }

  BannerPlanModel copyWithStorePrice(double rawPrice, String currencyCode) {
    final cur = currencyCode.isNotEmpty ? currencyCode.toUpperCase() : currency;
    return BannerPlanModel(
      id: id,
      name: name,
      description: description,
      durationDays: durationDays,
      slotNumber: slotNumber,
      advertiserType: advertiserType,
      targetScope: targetScope,
      maxLocations: maxLocations,
      price: rawPrice,
      currency: cur,
      pricing: BannerPlanPricing(
        currency: cur,
        baseAmount: rawPrice,
        gstPercent: 0,
        gstAmount: 0,
        totalAmount: rawPrice,
        amountInMinorUnits: (rawPrice * 100).round(),
      ),
    );
  }
}

class BannerKycProfile {
  final int id;
  final String advertiserType;
  final String? panNumber;
  final String? gstin;
  final String? gstLegalName;
  final String? aadhaarMasked;
  final String? verifiedName;
  final String? constituency;
  final String? partyName;
  final String? mcmcDocumentUrl;
  final bool isInternational;
  final String verificationStatus;
  final String? rejectionReason;

  BannerKycProfile({
    required this.id,
    required this.advertiserType,
    this.panNumber,
    this.gstin,
    this.gstLegalName,
    this.aadhaarMasked,
    this.verifiedName,
    this.constituency,
    this.partyName,
    this.mcmcDocumentUrl,
    this.isInternational = false,
    required this.verificationStatus,
    this.rejectionReason,
  });

  factory BannerKycProfile.fromJson(Map<String, dynamic> json) {
    return BannerKycProfile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      advertiserType: (json['advertiserType'] ?? 'personal').toString(),
      panNumber: json['panNumber']?.toString(),
      gstin: json['gstin']?.toString(),
      gstLegalName: json['gstLegalName']?.toString(),
      aadhaarMasked: json['aadhaarMasked']?.toString(),
      verifiedName: json['verifiedName']?.toString(),
      constituency: json['constituency']?.toString(),
      partyName: json['partyName']?.toString(),
      mcmcDocumentUrl: json['mcmcDocumentUrl']?.toString(),
      isInternational: json['isInternational'] == true,
      verificationStatus: (json['verificationStatus'] ?? 'pending').toString(),
      rejectionReason: json['rejectionReason']?.toString(),
    );
  }
}

class BannerKycStatusResponse {
  final bool isIndian;
  final bool politicalAdsEnabled;
  final bool isVerified;
  final BannerKycProfile? profile;

  BannerKycStatusResponse({
    this.isIndian = true,
    required this.politicalAdsEnabled,
    required this.isVerified,
    this.profile,
  });

  factory BannerKycStatusResponse.fromJson(Map<String, dynamic> json) {
    final prof = json['profile'];
    return BannerKycStatusResponse(
      isIndian: json['isIndian'] != false,
      politicalAdsEnabled: json['politicalAdsEnabled'] == true,
      isVerified: json['isVerified'] == true,
      profile: prof is Map<String, dynamic>
          ? BannerKycProfile.fromJson(prof)
          : null,
    );
  }
}

class SlotAvailabilityItem {
  final int slotNumber;
  final bool planAllowed;
  final bool available;
  final String? reason;
  final String? bookedUntil;
  final String nextAvailableDate;

  SlotAvailabilityItem({
    required this.slotNumber,
    required this.planAllowed,
    required this.available,
    this.reason,
    this.bookedUntil,
    required this.nextAvailableDate,
  });

  factory SlotAvailabilityItem.fromJson(Map<String, dynamic> json) {
    return SlotAvailabilityItem(
      slotNumber: (json['slotNumber'] as num).toInt(),
      planAllowed: json['planAllowed'] == true,
      available: json['available'] == true,
      reason: json['reason']?.toString(),
      bookedUntil: json['bookedUntil']?.toString(),
      nextAvailableDate: (json['nextAvailableDate'] ?? '').toString(),
    );
  }
}

class SlotAvailabilityResponse {
  final String startDate;
  final String endDate;
  final List<SlotAvailabilityItem> slots;

  SlotAvailabilityResponse({
    required this.startDate,
    required this.endDate,
    required this.slots,
  });

  factory SlotAvailabilityResponse.fromJson(Map<String, dynamic> json) {
    final range =
        (json['requestedRange'] as Map<String, dynamic>?) ?? const {};
    final rawSlots = (json['slots'] as List?) ?? const [];
    return SlotAvailabilityResponse(
      startDate: (range['startDate'] ?? '').toString(),
      endDate: (range['endDate'] ?? '').toString(),
      slots: rawSlots
          .whereType<Map<String, dynamic>>()
          .map(SlotAvailabilityItem.fromJson)
          .toList(),
    );
  }
}

class BannerOrderResponse {
  final int paymentId;
  final String orderId;
  final int bannerId;
  final int slotNumber;
  final BannerPlanPricing pricing;
  final String? customerName;
  final String? customerEmail;
  final String? customerContact;
  final String keyId;
  final String razorpayOrderId;
  final int amountMinorUnits;
  final String currency;

  BannerOrderResponse({
    required this.paymentId,
    required this.orderId,
    required this.bannerId,
    required this.slotNumber,
    required this.pricing,
    this.customerName,
    this.customerEmail,
    this.customerContact,
    required this.keyId,
    required this.razorpayOrderId,
    required this.amountMinorUnits,
    required this.currency,
  });

  factory BannerOrderResponse.fromJson(Map<String, dynamic> json) {
    final rzp = (json['razorpay'] as Map<String, dynamic>?) ?? const {};
    final cust = (json['customer'] as Map<String, dynamic>?) ?? const {};
    return BannerOrderResponse(
      paymentId: (json['paymentId'] as num).toInt(),
      orderId: (json['orderId'] ?? '').toString(),
      bannerId: (json['bannerId'] as num).toInt(),
      slotNumber: (json['slotNumber'] as num?)?.toInt() ?? 1,
      pricing: BannerPlanPricing.fromJson(
        (json['pricing'] as Map<String, dynamic>?) ?? const {},
      ),
      customerName: cust['name']?.toString(),
      customerEmail: cust['email']?.toString(),
      customerContact: cust['contact']?.toString(),
      keyId: (rzp['keyId'] ?? '').toString(),
      razorpayOrderId: (rzp['orderId'] ?? '').toString(),
      amountMinorUnits: (rzp['amount'] as num?)?.toInt() ?? 0,
      currency: (rzp['currency'] ?? 'INR').toString().toUpperCase(),
    );
  }
}

class UserBannerAdModel {
  final int id;
  final int slotNumber;
  final int? planId;
  final String title;
  final String? description;
  final String? targetUrl;
  final String? ctaText;
  final String status;
  final String? rejectionReason;
  final String? startsAt;
  final String? expiresAt;
  final int impressionsCount;
  final int clicksCount;
  final int ctaClicksCount;
  final String? imageUrl;
  final String? planName;
  final int? planDurationDays;
  final String? paymentStatus;
  final double? totalPaid;
  final String? currency;
  final String targetScope;
  final String? targetState;
  final String? targetCity;
  final String? targetPincode;
  final List<BannerTargetLocation> targetLocations;

  UserBannerAdModel({
    required this.id,
    required this.slotNumber,
    this.planId,
    required this.title,
    this.description,
    this.targetUrl,
    this.ctaText,
    required this.status,
    this.rejectionReason,
    this.startsAt,
    this.expiresAt,
    required this.impressionsCount,
    required this.clicksCount,
    this.ctaClicksCount = 0,
    this.imageUrl,
    this.planName,
    this.planDurationDays,
    this.paymentStatus,
    this.totalPaid,
    this.currency,
    this.targetScope = 'all',
    this.targetState,
    this.targetCity,
    this.targetPincode,
    this.targetLocations = const [],
  });

  factory UserBannerAdModel.fromJson(Map<String, dynamic> json) {
    final plan = json['plan'] as Map<String, dynamic>?;
    final payment = json['latestPayment'] as Map<String, dynamic>?;
    final rawScope = (json['targetScope'] ?? 'all').toString().toLowerCase();
    final tState = json['targetState']?.toString();
    final tCity = json['targetCity']?.toString();
    final tPin = json['targetPincode']?.toString();
    final List<BannerTargetLocation> parsedLocs = [];
    final rawLocs = json['targetLocations'];
    if (rawLocs is List) {
      for (final item in rawLocs) {
        if (item is Map<String, dynamic>) {
          final st = (item['state'] ?? item['targetState'] ?? '').toString();
          final ct = (item['city'] ?? item['targetCity'] ?? '').toString();
          final lc = (item['locality'] ?? item['targetLocality'] ?? '').toString();
          final pn = (item['pincode'] ?? item['targetPincode'] ?? '').toString();
          final addr = (item['displayAddress'] ?? [lc, ct, st, pn].where((e) => e.isNotEmpty).join(', ')).toString();
          parsedLocs.add(BannerTargetLocation(
            state: st,
            city: ct,
            locality: lc,
            pincode: pn,
            latitude: (item['latitude'] as num?)?.toDouble() ?? 20.5937,
            longitude: (item['longitude'] as num?)?.toDouble() ?? 78.9629,
            displayAddress: addr,
          ));
        }
      }
    } else if (rawScope != 'all' &&
        ((tState?.isNotEmpty ?? false) ||
            (tCity?.isNotEmpty ?? false) ||
            (tPin?.isNotEmpty ?? false))) {
      parsedLocs.add(BannerTargetLocation(
        state: tState ?? '',
        city: tCity ?? '',
        locality: '',
        pincode: tPin ?? '',
        latitude: 20.5937,
        longitude: 78.9629,
        displayAddress: [tCity ?? '', tState ?? '', tPin ?? '']
            .where((e) => e.isNotEmpty)
            .join(', '),
      ));
    }
    return UserBannerAdModel(
      id: (json['id'] as num).toInt(),
      slotNumber: (json['slotNumber'] as num?)?.toInt() ?? 1,
      planId: (json['planId'] as num?)?.toInt(),
      title: (json['title'] ?? 'Sponsored Banner').toString(),
      description: json['description']?.toString(),
      targetUrl: json['targetUrl']?.toString(),
      ctaText: json['ctaText']?.toString(),
      status: (json['status'] ?? 'pending_review').toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      startsAt: json['startsAt']?.toString(),
      expiresAt: json['expiresAt']?.toString(),
      impressionsCount: (json['impressionsCount'] as num?)?.toInt() ?? 0,
      clicksCount: (json['clicksCount'] as num?)?.toInt() ?? 0,
      ctaClicksCount: (json['ctaClicksCount'] as num?)?.toInt() ?? 0,
      imageUrl: json['imageUrl']?.toString(),
      planName: plan?['name']?.toString(),
      planDurationDays: (plan?['durationDays'] as num?)?.toInt(),
      paymentStatus: payment?['status']?.toString(),
      totalPaid: double.tryParse('${payment?['totalAmount'] ?? ''}'),
      currency: payment?['currency']?.toString(),
      targetScope: rawScope,
      targetState: tState,
      targetCity: tCity,
      targetPincode: tPin,
      targetLocations: parsedLocs,
    );
  }

  String get resolvedImageUrl {
    if (imageUrl == null || imageUrl!.trim().isEmpty) return '';
    final clean = imageUrl!.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    final base = ConstRes.aImageBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final path = clean.replaceFirst(RegExp(r'^/+'), '');
    return '$base/$path';
  }
}

class BannerTargetLocation {
  final String state;
  final String city;
  final String locality;
  final String pincode;
  final double latitude;
  final double longitude;
  final String displayAddress;

  const BannerTargetLocation({
    required this.state,
    required this.city,
    required this.locality,
    required this.pincode,
    required this.latitude,
    required this.longitude,
    required this.displayAddress,
  });

  Map<String, dynamic> toJson() => {
        'state': state.trim(),
        'city': city.trim(),
        'locality': locality.trim(),
        'pincode': pincode.trim(),
        'latitude': latitude,
        'longitude': longitude,
        'displayAddress': displayAddress.trim(),
      };

  String dedupKey(String scope) {
    switch (scope) {
      case 'state':
        return state.trim().toUpperCase();
      case 'city':
        return '${city.trim().toUpperCase()}|${state.trim().toUpperCase()}';
      case 'locality':
        return '${locality.trim().toUpperCase()}|${city.trim().toUpperCase()}';
      case 'pincode':
        return pincode.trim().toUpperCase();
      default:
        return '${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}';
    }
  }

  String shortLabel(String scope) {
    switch (scope) {
      case 'state':
        return state.isNotEmpty ? state : displayAddress;
      case 'city':
        final parts = [city, state].where((s) => s.trim().isNotEmpty).toList();
        return parts.isNotEmpty ? parts.join(', ') : displayAddress;
      case 'locality':
        final parts = [locality, city].where((s) => s.trim().isNotEmpty).toList();
        return parts.isNotEmpty ? parts.join(', ') : displayAddress;
      case 'pincode':
        final area = locality.isNotEmpty ? locality : city;
        if (area.isNotEmpty && pincode.isNotEmpty) return '$area • $pincode';
        return pincode.isNotEmpty ? pincode : displayAddress;
      default:
        return displayAddress;
    }
  }

  bool isValidForScope(String scope) {
    switch (scope) {
      case 'state':
        return state.trim().isNotEmpty;
      case 'city':
        return city.trim().isNotEmpty;
      case 'locality':
        return locality.trim().isNotEmpty;
      case 'pincode':
        return pincode.trim().isNotEmpty;
      default:
        return true;
    }
  }
}

class BannerCouponItem {
  final int id;
  final String code;
  final String discountType;
  final double discountValue;
  final double minOrderAmount;
  final double? maxDiscountAmount;
  final bool eligible;
  final String? reason;
  final double discountAmount;
  final double finalBaseAmount;
  final double gstAmount;
  final double totalAmount;
  final String currency;

  const BannerCouponItem({
    required this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    required this.minOrderAmount,
    this.maxDiscountAmount,
    required this.eligible,
    this.reason,
    required this.discountAmount,
    required this.finalBaseAmount,
    required this.gstAmount,
    required this.totalAmount,
    required this.currency,
  });

  factory BannerCouponItem.fromJson(Map<String, dynamic> json) {
    return BannerCouponItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json['code'] ?? '').toString().toUpperCase(),
      discountType: (json['discountType'] ?? 'fixed').toString(),
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0.0,
      minOrderAmount: (json['minOrderAmount'] as num?)?.toDouble() ?? 0.0,
      maxDiscountAmount: (json['maxDiscountAmount'] as num?)?.toDouble(),
      eligible: json['eligible'] == true,
      reason: json['reason']?.toString(),
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
      finalBaseAmount: (json['finalBaseAmount'] as num?)?.toDouble() ?? 0.0,
      gstAmount: (json['gstAmount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'INR').toString().toUpperCase(),
    );
  }
}

class BannerCouponApplyResult {
  final String code;
  final double discountAmount;
  final double finalBaseAmount;
  final double gstPercent;
  final double gstAmount;
  final double totalAmount;
  final int amountInMinorUnits;
  final String currency;

  const BannerCouponApplyResult({
    required this.code,
    required this.discountAmount,
    required this.finalBaseAmount,
    required this.gstPercent,
    required this.gstAmount,
    required this.totalAmount,
    required this.amountInMinorUnits,
    required this.currency,
  });

  factory BannerCouponApplyResult.fromJson(Map<String, dynamic> json) {
    return BannerCouponApplyResult(
      code: (json['code'] ?? '').toString().toUpperCase(),
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
      finalBaseAmount: (json['finalBaseAmount'] as num?)?.toDouble() ?? 0.0,
      gstPercent: (json['gstPercent'] as num?)?.toDouble() ?? 0.0,
      gstAmount: (json['gstAmount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      amountInMinorUnits: (json['amountInMinorUnits'] as num?)?.toInt() ?? 0,
      currency: (json['currency'] ?? 'INR').toString().toUpperCase(),
    );
  }
}
