import 'dart:developer';

import 'package:flutter_webrtc/flutter_webrtc.dart';

class SurroundingAudioWebRtcService {
  RTCPeerConnection? _peerConnection;
  MediaStream? _remoteStream;
  MediaStream? _localStream;

  final List<RTCIceCandidate> _pendingIceCandidates = [];

  Future<void>? _closingFuture;
  Future<void>? _setupFuture;

  String? _sessionId;

  bool _remoteDescriptionSet = false;
  bool _isSender = false;
  bool _cleanupFailed = false;

  bool get isCleanupComplete =>
      !_cleanupFailed &&
          _closingFuture == null &&
          _setupFuture == null &&
          _peerConnection == null &&
          _localStream == null &&
          _remoteStream == null;
  int _generation = 0;

  double _volume = 0.75;

  bool get hasConnection => _peerConnection != null;

  MediaStream? get remoteStream => _remoteStream;

  String? get sessionId => _sessionId;

  bool get hasRemoteDescription => _remoteDescriptionSet;

  bool get isSender => _isSender;

  bool get hasRemoteAudio =>
      _remoteStream?.getAudioTracks().isNotEmpty ?? false;

  bool _isCurrentPeer(
      RTCPeerConnection peer,
      int generation,
      ) {
    return identical(_peerConnection, peer) &&
        generation == _generation;
  }

  RTCPeerConnection _requirePeer(
      String sessionId,
      ) {
    final peer = _peerConnection;

    if (peer == null ||
        _sessionId != sessionId ||
        _closingFuture != null) {
      throw StateError(
        'WebRTC session is not available',
      );
    }

    return peer;
  }

  void _validatePeer(
      RTCPeerConnection peer,
      int generation,
      ) {
    if (!_isCurrentPeer(peer, generation)) {
      throw StateError(
        'WebRTC session changed',
      );
    }
  }

  void _validateGeneration(int generation) {
    if (generation != _generation) {
      throw StateError(
        'WebRTC initialization cancelled',
      );
    }
  }

  void _attachPeerCallbacks(
      RTCPeerConnection peer,
      int generation,
      void Function(RTCIceCandidate) onIceCandidate,
      void Function(RTCPeerConnectionState) onConnectionState,
      ) {
    peer.onIceCandidate = (candidate) {
      if (!_isCurrentPeer(
        peer,
        generation,
      )) {
        return;
      }

      final value = candidate.candidate;

      if (value == null || value.trim().isEmpty) {
        return;
      }

      onIceCandidate(candidate);
    };

    peer.onConnectionState = (state) {
      if (!_isCurrentPeer(
        peer,
        generation,
      )) {
        return;
      }

      onConnectionState(state);
    };
  }

  Future<int> _prepareSetup() async {
    final closing = close();
    final generation = _generation;

    await closing;

    _validateGeneration(generation);

    return generation;
  }

  Future<void> _trackSetup(Future<void> setup) async {
    _setupFuture = setup;

    try {
      await setup;
    } finally {
      if (identical(_setupFuture, setup)) {
        _setupFuture = null;
      }
    }
  }

  Future<void> initializeReceiver({
    required String sessionId,
    required Map<String, dynamic> configuration,
    required void Function(RTCIceCandidate) onIceCandidate,
    required void Function(RTCPeerConnectionState)
    onConnectionState,
    void Function(MediaStream)? onRemoteAudio,
  }) async {
    if (sessionId.trim().isEmpty) {
      throw ArgumentError(
        'Invalid sessionId',
      );
    }

    final generation = await _prepareSetup();

    await _trackSetup(
      _setupReceiver(
        generation: generation,
        sessionId: sessionId,
        configuration: configuration,
        onIceCandidate: onIceCandidate,
        onConnectionState: onConnectionState,
        onRemoteAudio: onRemoteAudio,
      ),
    );
  }

  Future<void> _setupReceiver({
    required int generation,
    required String sessionId,
    required Map<String, dynamic> configuration,
    required void Function(RTCIceCandidate) onIceCandidate,
    required void Function(RTCPeerConnectionState)
    onConnectionState,
    void Function(MediaStream)? onRemoteAudio,
  }) async {
    final peer = await createPeerConnection({
      ...configuration,
      'sdpSemantics': 'unified-plan',
    });

    if (generation != _generation) {
      await _release(peer, []);

      if (_cleanupFailed) {
        _peerConnection = peer;
      }

      throw StateError(
        'WebRTC initialization cancelled',
      );
    }

    _peerConnection = peer;
    _sessionId = sessionId;
    _isSender = false;

    _remoteDescriptionSet = false;
    _pendingIceCandidates.clear();

    _attachPeerCallbacks(
      peer,
      generation,
      onIceCandidate,
      onConnectionState,
    );

    peer.onTrack = (event) async {
      if (!_isCurrentPeer(
        peer,
        generation,
      )) {
        return;
      }

      if (event.track.kind != 'audio') {
        event.track.enabled = false;
        return;
      }

      if (event.streams.isEmpty) {
        return;
      }

      final stream = event.streams.first;

      _remoteStream = stream;

      try {
        await setVolume(_volume);

        if (!_isCurrentPeer(
          peer,
          generation,
        )) {
          return;
        }

        onRemoteAudio?.call(stream);

        log(
          '[SURROUNDING AUDIO] Remote audio received',
        );
      } catch (_) {
        log(
          '[SURROUNDING AUDIO] Remote audio setup failed',
        );
      }
    };

    log(
      '[SURROUNDING AUDIO] Receiver initialized',
    );
  }

  Future<void> initializeSender({
    required String sessionId,
    required Map<String, dynamic> configuration,
    required Future<bool> Function(String trackId) onLocalTrack,
    required void Function(RTCIceCandidate) onIceCandidate,
    required void Function(RTCPeerConnectionState)
    onConnectionState,
  }) async {
    if (sessionId.trim().isEmpty) {
      throw ArgumentError(
        'Invalid sessionId',
      );
    }

    final generation = await _prepareSetup();

    await _trackSetup(
      _setupSender(
        generation: generation,
        sessionId: sessionId,
        configuration: configuration,
        onLocalTrack: onLocalTrack,
        onIceCandidate: onIceCandidate,
        onConnectionState: onConnectionState,
      ),
    );
  }

  Future<void> _setupSender({
    required int generation,
    required String sessionId,
    required Map<String, dynamic> configuration,
    required Future<bool> Function(String trackId) onLocalTrack,
    required void Function(RTCIceCandidate) onIceCandidate,
    required void Function(RTCPeerConnectionState)
    onConnectionState,
  }) async {
    MediaStream? stream;
    RTCPeerConnection? peer;

    try {
      _validateGeneration(generation);

      stream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': false,
      });

      _localStream = stream;

      _validateGeneration(generation);

      final tracks = stream.getAudioTracks();

      if (tracks.isEmpty) {
        throw StateError(
          'Microphone track is unavailable',
        );
      }

      final track = tracks.first;
      final trackId = track.id;

      if (trackId == null || !await onLocalTrack(trackId)) {
        throw StateError(
          'Microphone ownership failed',
        );
      }

      _validateGeneration(generation);

      peer = await createPeerConnection({
        ...configuration,
        'sdpSemantics': 'unified-plan',
      });

      _peerConnection = peer;

      _validateGeneration(generation);

      await peer.addTrack(track, stream);

      _validateGeneration(generation);

      _sessionId = sessionId;
      _isSender = true;
      _remoteDescriptionSet = false;
      _pendingIceCandidates.clear();

      _attachPeerCallbacks(
        peer,
        generation,
        onIceCandidate,
        onConnectionState,
      );

      log(
        '[SURROUNDING AUDIO] Sender initialized',
      );
    } catch (_) {
      await _release(peer, [
        if (stream != null) stream,
      ]);

      if (!_cleanupFailed) {
        if (identical(_localStream, stream)) {
          _localStream = null;
        }

        if (identical(_peerConnection, peer)) {
          _peerConnection = null;
        }

        _sessionId = null;
        _isSender = false;
        _remoteDescriptionSet = false;
        _pendingIceCandidates.clear();
      }

      rethrow;
    }
  }

  Future<RTCSessionDescription> createOffer({
    required String sessionId,
  }) async {
    final peer = _requirePeer(sessionId);
    final generation = _generation;

    if (!_isSender) {
      throw StateError(
        'Sender is not initialized',
      );
    }

    final offer = await peer.createOffer({
      'offerToReceiveAudio': false,
      'offerToReceiveVideo': false,
    });

    _validatePeer(peer, generation);

    final sdp = offer.sdp;

    if (sdp == null ||
        sdp.trim().isEmpty ||
        offer.type != 'offer') {
      throw StateError(
        'Unable to create SDP offer',
      );
    }

    await peer.setLocalDescription(offer);

    _validatePeer(peer, generation);

    return offer;
  }

  Future<void> setRemoteAnswer({
    required String sessionId,
    required String sdp,
  }) async {
    if (sdp.trim().isEmpty) {
      throw ArgumentError(
        'Invalid SDP answer',
      );
    }

    final peer = _requirePeer(sessionId);
    final generation = _generation;

    if (!_isSender) {
      throw StateError(
        'Sender is not initialized',
      );
    }

    await peer.setRemoteDescription(
      RTCSessionDescription(
        sdp,
        'answer',
      ),
    );

    _validatePeer(peer, generation);

    _remoteDescriptionSet = true;

    await _flushPendingIceCandidates(
      peer,
      generation,
    );
  }

  Future<void> setRemoteOffer({
    required String sessionId,
    required String sdp,
  }) async {
    if (sdp.trim().isEmpty) {
      throw ArgumentError(
        'Invalid SDP offer',
      );
    }

    final peer = _requirePeer(sessionId);
    final generation = _generation;

    if (_isSender) {
      throw StateError(
        'Remote offer is not supported for sender',
      );
    }

    await peer.setRemoteDescription(
      RTCSessionDescription(
        sdp,
        'offer',
      ),
    );

    _validatePeer(peer, generation);

    _remoteDescriptionSet = true;

    await _flushPendingIceCandidates(
      peer,
      generation,
    );
  }

  Future<RTCSessionDescription> createAnswer({
    required String sessionId,
  }) async {
    final peer = _requirePeer(sessionId);
    final generation = _generation;

    if (_isSender || !_remoteDescriptionSet) {
      throw StateError(
        'Remote offer is not available',
      );
    }

    final answer = await peer.createAnswer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': false,
    });

    _validatePeer(peer, generation);

    final sdp = answer.sdp;

    if (sdp == null ||
        sdp.trim().isEmpty ||
        answer.type != 'answer') {
      throw StateError(
        'Unable to create SDP answer',
      );
    }

    await peer.setLocalDescription(answer);

    _validatePeer(peer, generation);

    return answer;
  }

  Future<void> addRemoteIceCandidate({
    required String sessionId,
    required String candidate,
    required String? sdpMid,
    required int? sdpMLineIndex,
  }) async {
    if (candidate.trim().isEmpty) {
      return;
    }

    if (sdpMLineIndex != null &&
        sdpMLineIndex < 0) {
      throw ArgumentError(
        'Invalid ICE media line index',
      );
    }

    if ((sdpMid == null || sdpMid.isEmpty) &&
        sdpMLineIndex == null) {
      throw ArgumentError(
        'Invalid ICE media identifier',
      );
    }

    final peer = _requirePeer(sessionId);
    final generation = _generation;

    final iceCandidate = RTCIceCandidate(
      candidate,
      sdpMid,
      sdpMLineIndex,
    );

    if (!_remoteDescriptionSet) {
      if (_pendingIceCandidates.length >= 256) {
        throw StateError(
          'ICE candidate queue limit reached',
        );
      }

      _pendingIceCandidates.add(
        iceCandidate,
      );

      return;
    }

    if (!_isCurrentPeer(
      peer,
      generation,
    )) {
      return;
    }

    await peer.addCandidate(
      iceCandidate,
    );
  }

  Future<void> _flushPendingIceCandidates(
      RTCPeerConnection peer,
      int generation,
      ) async {
    final candidates =
    List<RTCIceCandidate>.from(
      _pendingIceCandidates,
    );

    _pendingIceCandidates.clear();

    for (final candidate in candidates) {
      if (!_isCurrentPeer(
        peer,
        generation,
      )) {
        return;
      }

      await peer.addCandidate(candidate);
    }
  }

  Future<void> setVolume(
      double volume,
      ) async {
    _volume =
        volume.clamp(0.0, 1.0).toDouble();

    final stream = _remoteStream;
    final generation = _generation;

    if (stream == null) {
      return;
    }

    for (final track in stream.getAudioTracks()) {
      if (generation != _generation ||
          !identical(_remoteStream, stream)) {
        return;
      }

      await Helper.setVolume(
        _volume,
        track,
      );
    }
  }

  Future<void> close() {
    _generation++;

    final pending = _closingFuture;

    if (pending != null) {
      return pending;
    }

    late final Future<void> operation;

    operation = _closeInternal().catchError(
          (Object error, StackTrace stackTrace) {
        _cleanupFailed = true;
        Error.throwWithStackTrace(error, stackTrace);
      },
    ).whenComplete(() {
      if (identical(_closingFuture, operation)) {
        _closingFuture = null;
      }
    });

    _closingFuture = operation;

    return operation;
  }

  Future<void> _closeInternal() async {
    final setup = _setupFuture;

    if (setup != null) {
      try {
        await setup;
      } catch (_) {}
    }

    final peer = _peerConnection;
    final local = _localStream;
    final remote = _remoteStream;

    _cleanupFailed = false;
    _remoteDescriptionSet = false;
    _pendingIceCandidates.clear();

    await _release(peer, [
      if (local != null) local,
      if (remote != null) remote,
    ]);

    if (_cleanupFailed) {
      throw StateError(
        'WebRTC cleanup could not be confirmed',
      );
    }

    _peerConnection = null;
    _localStream = null;
    _remoteStream = null;
    _sessionId = null;
    _isSender = false;

    log(
      '[SURROUNDING AUDIO] WebRTC connection closed',
    );
  }
  Future<void> _release(
      RTCPeerConnection? peer,
      List<MediaStream> streams,
      ) async {
    Future<void> attempt(
        Future<void> Function() action,
        ) async {
      try {
        await action();
      } catch (error) {
        _cleanupFailed = true;

        log(
          '[SURROUNDING AUDIO] Resource cleanup failed',
          error: error,
        );
      }
    }

    if (peer != null) {
      peer.onIceCandidate = null;
      peer.onConnectionState = null;
      peer.onTrack = null;
    }

    for (final stream in streams) {
      for (final track in stream.getTracks()) {
        await attempt(() async {
          track.enabled = false;
        });

        await attempt(() async {
          await track.stop();
        });
      }
    }

    if (peer != null) {
      await attempt(peer.close);
      await attempt(peer.dispose);
    }

    for (final stream in streams) {
      await attempt(stream.dispose);
    }
  }

  Future<void> dispose() async {
    await close();
  }
}