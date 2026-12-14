class AgeVerificationResponse {
  final bool success;
  final String? message;
  final AgeVerificationData? data;
  AgeVerificationResponse({required this.success, this.message, this.data});

  factory AgeVerificationResponse.fromJson(Map<String, dynamic> json) => AgeVerificationResponse(
    success: json['success'] == true,
    message: json['message']?.toString(),
    data: json['data'] is Map ? AgeVerificationData.fromJson(Map<String, dynamic>.from(json['data'])) : null,
  );
}

class AgeVerificationData {
  final String sessionId;
  final String status;
  final String? authorizationUrl;
  final bool? isEligible;
  final String? ageCategory;
  AgeVerificationData({required this.sessionId, required this.status, this.authorizationUrl, this.isEligible, this.ageCategory});
  factory AgeVerificationData.fromJson(Map<String, dynamic> json) => AgeVerificationData(
    sessionId: json['sessionId']?.toString() ?? '',
    status: json['status']?.toString().toUpperCase() ?? '',
    authorizationUrl: json['authorizationUrl']?.toString(),
    isEligible: json['isEligible'] is bool ? json['isEligible'] : null,
    ageCategory: json['ageCategory']?.toString().toUpperCase(),
  );
}
