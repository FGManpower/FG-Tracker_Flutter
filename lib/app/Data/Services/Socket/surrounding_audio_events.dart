class SurroundingAudioEvents {
  SurroundingAudioEvents._();

  static const String namespace = '/surroundingAudio';

  // Sharing
  static const String sharingStart = 'audioSharingStart';
  static const String sharingStop = 'audioSharingStop';
  static const String sharingStatus = 'audioSharingStatus';
  static const String sharingChanged = 'audioSharingChanged';

  // Session
  static const String sessionRequest = 'audioSessionRequest';
  static const String sessionRequested = 'audioSessionRequested';
  static const String sessionStarted = 'audioSessionStarted';
  static const String sessionAccept = 'audioSessionAccept';
  static const String sessionAccepted = 'audioSessionAccepted';
  static const String sessionReject = 'audioSessionReject';
  static const String sessionHandled = 'audioSessionHandled';
  static const String sessionStop = 'audioSessionStop';
  static const String sessionEnded = 'audioSessionEnded';

  // WebRTC signaling
  static const String offer = 'audioOffer';
  static const String answer = 'audioAnswer';
  static const String iceCandidate = 'audioIceCandidate';
}