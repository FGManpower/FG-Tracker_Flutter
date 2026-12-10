import 'package:fgtracker/app/Core/constant/const_res.dart';

class bannermodel {
  bool? success;
  String? message;
  List<BannerData>? data;

  bannermodel({this.success, this.message, this.data});

  bannermodel.fromJson(Map<String, dynamic> json) {
    success = json['success'];
    message = json['message'];
    if (json['data'] != null) {
      data = <BannerData>[];
      json['data'].forEach((v) {
        data!.add(BannerData.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['success'] = success;
    data['message'] = message;
    if (this.data != null) {
      data['data'] = this.data!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class BannerData {
  int? id;
  int? userId;
  String? advertiserType;
  String? targetScope;
  String? targetState;
  String? targetCity;
  String? targetPincode;
  int? slotNumber;
  bool isSponsored;
  String? title;
  String? description;
  String? targetUrl;
  String? ctaText;
  int impressionsCount;
  int clicksCount;
  int ctaClicksCount;
  String? imageUrl;
  String? startsAt;
  String? expiresAt;

  BannerData({
    this.id,
    this.userId,
    this.advertiserType,
    this.targetScope,
    this.targetState,
    this.targetCity,
    this.targetPincode,
    this.slotNumber,
    this.isSponsored = false,
    this.title,
    this.description,
    this.targetUrl,
    this.ctaText,
    this.impressionsCount = 0,
    this.clicksCount = 0,
    this.ctaClicksCount = 0,
    this.imageUrl,
    this.startsAt,
    this.expiresAt,
  });

  BannerData.fromJson(Map<String, dynamic> json)
      : isSponsored = json['isSponsored'] == true,
        impressionsCount = (json['impressionsCount'] as num?)?.toInt() ?? 0,
        clicksCount = (json['clicksCount'] as num?)?.toInt() ?? 0,
        ctaClicksCount = (json['ctaClicksCount'] as num?)?.toInt() ?? 0 {
    id = json['id'];
    userId = (json['userId'] as num?)?.toInt();
    advertiserType = json['advertiserType']?.toString();
    targetScope = json['targetScope']?.toString();
    targetState = json['targetState']?.toString();
    targetCity = json['targetCity']?.toString();
    targetPincode = json['targetPincode']?.toString();
    slotNumber = json['slotNumber'];
    title = json['title'];
    description = json['description'];
    targetUrl = json['targetUrl']?.toString();
    ctaText = json['ctaText']?.toString();
    imageUrl = (json['imageUrl'] ??
            json['image'] ??
            json['image_url'] ??
            json['banner_image'])
        ?.toString();
    startsAt = json['startsAt']?.toString();
    expiresAt = json['expiresAt']?.toString();
  }

  /// Resolves the banner image URL to a full network URL if relative.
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

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['userId'] = userId;
    data['slotNumber'] = slotNumber;
    data['isSponsored'] = isSponsored;
    data['title'] = title;
    data['description'] = description;
    data['targetUrl'] = targetUrl;
    data['ctaText'] = ctaText;
    data['impressionsCount'] = impressionsCount;
    data['clicksCount'] = clicksCount;
    data['ctaClicksCount'] = ctaClicksCount;
    data['imageUrl'] = imageUrl;
    data['startsAt'] = startsAt;
    data['expiresAt'] = expiresAt;
    return data;
  }
}
