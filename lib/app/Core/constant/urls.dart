import 'const_res.dart';
export 'const_res.dart';

class Urls {
  ///------------------------ Urls ------------------------///
  static const String sendOtp = '${ConstRes.aBaseUrl}send-otp';
  static const String verifyOtp = '${ConstRes.aBaseUrl}verify-otp';
  static const String logOut = '${ConstRes.aBaseUrl}logOut';
  static const String deleteAccount = '${ConstRes.aBaseUrl}delete-account';
  static const String resendOtp = '${ConstRes.aBaseUrl}resendOtp';

  // v2: send-otp returns nextStep / otpCharge for non-India numbers
  static const String v2SendOtp = '${ConstRes.aBaseUrl}v2/send-otp';
  static const String v2ResendOtp = '${ConstRes.aBaseUrl}v2/resend-otp';
  static const String v2VerifyOtp = '${ConstRes.aBaseUrl}v2/verify-otp';
  static const String otpChargeConfig =
      '${ConstRes.aBaseUrl}v2/otp-charge/config';
  static const String otpChargeCreateOrder =
      '${ConstRes.aBaseUrl}v2/otp-charge/create-order';
  static const String otpChargePaymentSuccess =
      '${ConstRes.aBaseUrl}v2/otp-charge/payment-success';
  static const String otpChargePaymentFailed =
      '${ConstRes.aBaseUrl}v2/otp-charge/payment-failed';
  // Logged in: OTP price for the user's own number (side-menu screen)
  static const String otpChargeMyRate =
      '${ConstRes.aBaseUrl}v2/otp-charge/my-rate';
  static const String updateProfile = '${ConstRes.aBaseUrl}updateProfile';
  static const String banner = '${ConstRes.aBaseUrl}banners';
  static const String bannerKycStatus = '${ConstRes.aBaseUrl}banners/kyc/status';
  static const String bannerKycPersonalDigilockerCreateUrl =
      '${ConstRes.aBaseUrl}banners/kyc/personal/digilocker/create-url';
  static const String bannerKycPersonalDigilockerCheck =
      '${ConstRes.aBaseUrl}banners/kyc/personal/digilocker/check';
  static const String bannerKycVerifyPan =
      '${ConstRes.aBaseUrl}banners/kyc/verify-pan';
  static const String bannerKycInternational =
      '${ConstRes.aBaseUrl}banners/kyc/international';
  static const String bannerKycVerifyGstin =
      '${ConstRes.aBaseUrl}banners/kyc/verify-gstin';
  static const String bannerKycAadhaarSendOtp =
      '${ConstRes.aBaseUrl}banners/kyc/aadhaar/send-otp';
  static const String bannerKycAadhaarVerifyOtp =
      '${ConstRes.aBaseUrl}banners/kyc/aadhaar/verify-otp';
  static const String bannerKycDigilockerCreateUrl =
      '${ConstRes.aBaseUrl}banners/kyc/digilocker/create-url';
  static const String bannerKycDigilockerCheck =
      '${ConstRes.aBaseUrl}banners/kyc/digilocker/check';
  static const String bannerKycDigilockerVerify =
      '${ConstRes.aBaseUrl}banners/kyc/digilocker/verify';
  static const String bannerPlans = '${ConstRes.aBaseUrl}banners/plans';
  static const String bannerSlotsAvailability =
      '${ConstRes.aBaseUrl}banners/slots/availability';
  static const String bannerDraft = '${ConstRes.aBaseUrl}banners/draft';
  static const String bannerEligibleCoupons =
      '${ConstRes.aBaseUrl}banners/coupons/eligible';
  static const String bannerApplyCoupon =
      '${ConstRes.aBaseUrl}banners/coupons/apply';
  static const String bannerCreateOrder =
      '${ConstRes.aBaseUrl}banners/payment/create-order';
  static const String bannerVerifyPayment =
      '${ConstRes.aBaseUrl}banners/payment/verify';
  static const String myBanners = '${ConstRes.aBaseUrl}banners/my-banners';
  static String bannerResubmit(int id) =>
      '${ConstRes.aBaseUrl}banners/my-banners/$id/resubmit';
  static String bannerRefund(int id) =>
      '${ConstRes.aBaseUrl}banners/my-banners/$id/refund';
  static String bannerRenew(int id) =>
      '${ConstRes.aBaseUrl}banners/my-banners/$id/renew';
  static String bannerDeleteDraft(int id) =>
      '${ConstRes.aBaseUrl}banners/my-banners/$id';
  static const String bannerClearUnpaidDrafts =
      '${ConstRes.aBaseUrl}banners/my-banners/unpaid-drafts';
  static String bannerTrack(int id) => '${ConstRes.aBaseUrl}banners/$id/track';
  static const String getAllGroup = '${ConstRes.aBaseUrl}get-all-group';
  static const String recentCallHistory = '${ConstRes.aBaseUrl}history'
      '';
  static const String allGroupMembers = '${ConstRes.aBaseUrl}all-group-members';
  static const String usersWithinRadius =
      '${ConstRes.aBaseUrl}users-within-radius';
  static const String userWithinRadiusFallback =
      '${ConstRes.aBaseUrl}user-within-radius';
  static const String initialize = '${ConstRes.aBaseUrl}initialize';
  static const String trialOverview = '${ConstRes.aBaseUrl}trial/overview';
  static const String walkieTrialStart = '${ConstRes.aBaseUrl}walkie/trial/start';
  static const String attendanceTrialStart = '${ConstRes.aBaseUrl}attendance/trial/start';
  static const String safeTrialStart = '${ConstRes.aBaseUrl}safe/trial/start';
  static const String walkiePlans = '${ConstRes.aBaseUrl}walkie/plans';
  static const String walkieEligibleCoupons =
      '${ConstRes.aBaseUrl}walkie/coupons/eligible';
  static const String walkieApplyCoupon =
      '${ConstRes.aBaseUrl}walkie/coupons/apply';

  static const String walkieOverview = '${ConstRes.aBaseUrl}walkie/overview';
  static const String walkieOrderSummary =
      '${ConstRes.aBaseUrl}walkie/orders/summary';
  static const String walkieCreateOrder =
      '${ConstRes.aBaseUrl}walkie/payment/create-order';
  static const String walkieVerifyPayment =
      '${ConstRes.aBaseUrl}walkie/payment/verify';
  static const String appleIapProducts =
      '${ConstRes.aBaseUrl}apple-iap/products';
  static const String appleIapInitiate =
      '${ConstRes.aBaseUrl}apple-iap/initiate';
  static const String appleIapFail =
      '${ConstRes.aBaseUrl}apple-iap/fail';
  static const String appleIapVerify =
      '${ConstRes.aBaseUrl}apple-iap/verify';
  static const String appleIapVerifyOtp =
      '${ConstRes.aBaseUrl}apple-iap/verify-otp';
  static const String appleIapRestore =
      '${ConstRes.aBaseUrl}apple-iap/restore';
  static const String razorpayStarterCreate =
      '${ConstRes.aBaseUrl}razorpay-subscriptions/starter/create';
  static const String razorpayStarterVerify =
      '${ConstRes.aBaseUrl}razorpay-subscriptions/starter/verify';
  static const String razorpayStarterFail =
      '${ConstRes.aBaseUrl}razorpay-subscriptions/starter/fail';
  static const String razorpayCancelAutoRenew =
      '${ConstRes.aBaseUrl}razorpay-subscriptions/cancel-auto-renew';
  static const String callingStatus = '${ConstRes.aBaseUrl}calling-status';
  static const String walkieUpdateMemberSubscription =
      '${ConstRes.aBaseUrl}walkie/update-member-subscription';

  static const String walkieChannels = '${ConstRes.aBaseUrl}walkie/channels';
  static String walkieChannelNotifications(dynamic groupId) =>
      '${ConstRes.aBaseUrl}walkie/channels/$groupId/notifications';
  static const String walkieActiveChannel =
      '${ConstRes.aBaseUrl}walkie/active-channel';

  // Package Pricing (contract: docs/packages/02_backend_requirements.md)
  static const String packages = '${ConstRes.aBaseUrl}packages';

  static const String createStatus = "status/create";
  static const String statusFeed = "status/feed";
  static const String myStatus = "status/my-status";
  static String viewStatus(int id) => "status/$id/view";
  static String replyStatus(int id) => "status/$id/reply";
  static String deleteStatus(int id) => "status/$id";

  // Contact Sync & Contact Locations
  static const String syncContacts = '${ConstRes.aBaseUrl}sync-contacts';
  static const String contacts = '${ConstRes.aBaseUrl}contacts';
  static const String contactsLocations = '${ConstRes.aBaseUrl}contacts-locations';

  ///------------------------ WebRTC TURN / STUN Configuration ------------------------///
  // Production TURN credentials are fetched short-lived via GET /api/calls/turn-credentials.
  // Never bundle LiveKit server secrets in mobile binaries.
  static const String _awsRtcUserName =
      String.fromEnvironment('TURN_FALLBACK_USER', defaultValue: '');
  static const String _awsRtcCredential =
      String.fromEnvironment('TURN_FALLBACK_CRED', defaultValue: '');
  static const List<String> _awsRtcUrl = [
    'stun:sfu.fgtracker.fgmanpower.co.in:3478',
    'stun:stun.l.google.com:19302',
    'turn:sfu.fgtracker.fgmanpower.co.in:3478?transport=udp',
    'turn:sfu.fgtracker.fgmanpower.co.in:3478?transport=tcp',
    // TURN over TLS on 443 for networks that block 3478 (BUG-CALL-07).
    'turns:sfu.fgtracker.fgmanpower.co.in:443?transport=tcp',
  ];

  // Hostinger VPS Coturn Credentials (Testing / Staging)
  static const String _vpsRtcUserName = 'fgtracker';
  static const String _vpsRtcCredential = 'FGM_Tracker@2025';
  static const List<String> _vpsRtcUrl = [
    'turn:89.116.23.2:3478?transport=udp',
    'turn:89.116.23.2:3478?transport=tcp',
    'turns:89.116.23.2:443?transport=tcp',
  ];

  /// Active WebRTC Credentials (selected by ConstRes.isProduction)
  static const String rtcUserName =
      ConstRes.isProduction ? _awsRtcUserName : _vpsRtcUserName;
  static const String rtcCredential =
      ConstRes.isProduction ? _awsRtcCredential : _vpsRtcCredential;
  static const List rtcUrl =
      ConstRes.isProduction ? _awsRtcUrl : _vpsRtcUrl;

  ///------------------------ LiveKit SFU Endpoints ------------------------///
  static const String livekitToken = '${ConstRes.aBaseUrl}calls/livekit-token';
  static const String livekitWsUrl = 'wss://sfu.fgtracker.fgmanpower.co.in';

  // Call Links endpoints
  static const String createCallLink = '${ConstRes.aBaseUrl}calls/create-link';
  static String getCallLinkDetails(String linkToken) =>
      '${ConstRes.aBaseUrl}calls/link/$linkToken';
  static String joinCallLink(String linkToken) =>
      '${ConstRes.aBaseUrl}calls/link/$linkToken/join';
  static String deactivateCallLink(String linkToken) =>
      '${ConstRes.aBaseUrl}calls/link/$linkToken';

  // Call Privacy & Feedback endpoints
  static const String callPrivacy = '${ConstRes.aBaseUrl}calls/privacy';
  static String callFeedback(String callId) =>
      '${ConstRes.aBaseUrl}calls/$callId/feedback';

  // Ongoing & Scheduled Group Calls
  static const String activeGroupCalls = '${ConstRes.aBaseUrl}calls/active';
  static const String scheduledCalls = '${ConstRes.aBaseUrl}calls/scheduled';
  static String cancelScheduledCall(dynamic scheduleId) =>
      '${ConstRes.aBaseUrl}calls/scheduled/$scheduleId';
  static String startScheduledCall(dynamic scheduleId) =>
      '${ConstRes.aBaseUrl}calls/scheduled/$scheduleId/start';

  // Live Support System
  static const String supportProfile = '${ConstRes.aBaseUrl}support/profile';
  static const String supportChatOpen = '${ConstRes.aBaseUrl}support/chat/open';
}
