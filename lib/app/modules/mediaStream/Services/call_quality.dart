/// Which side of the call is experiencing poor network quality.
enum CallPoorSide { none, local, remote, both, unknown }

/// One quality sample of the media link (from `getStats`).
class CallQualitySample {
  const CallQualitySample({
    this.rttMs,
    this.lossPercent,
    this.jitterMs,
    this.outboundLossPercent,
    this.outboundJitterMs,
  });

  final double? rttMs;
  final double? lossPercent;
  final double? jitterMs;
  final double? outboundLossPercent;
  final double? outboundJitterMs;

  bool get isEmpty =>
      rttMs == null &&
      lossPercent == null &&
      jitterMs == null &&
      outboundLossPercent == null &&
      outboundJitterMs == null;

  @override
  String toString() =>
      'rtt=${rttMs?.toStringAsFixed(0)}ms loss=${lossPercent?.toStringAsFixed(1)}% '
      'outLoss=${outboundLossPercent?.toStringAsFixed(1)}% '
      'jitter=${jitterMs?.toStringAsFixed(0)}ms';
}

/// Turns raw WebRTC stats into [CallQualitySample]s. Packet loss is computed
/// from the change since the previous call (the counters are cumulative).
class CallStatsReader {
  int _lastLost = 0;
  int _lastReceived = 0;
  int _lastOutLost = 0;
  int _lastOutSent = 0;

  /// [reports]: `type` + `values` of each `StatsReport`.
  CallQualitySample read(Iterable<MapEntry<String, Map<dynamic, dynamic>>> reports) {
    double? rtt;
    double? jitter;
    double? outJitter;
    int lost = 0;
    int received = 0;
    int outLost = 0;
    int outSent = 0;
    double? fractionLost;
    bool sawInbound = false;
    bool sawRemoteInbound = false;

    for (final MapEntry<String, Map<dynamic, dynamic>> r in reports) {
      final Map<dynamic, dynamic> v = r.value;
      if (r.key == 'candidate-pair') {
        final bool active = v['nominated'] == true ||
            v['nominated'] == 'true' ||
            v['state'] == 'succeeded';
        final double? t = _num(v['currentRoundTripTime']);
        if (active && t != null) rtt = t * 1000;
      } else if (r.key == 'inbound-rtp' &&
          (v['kind'] == 'audio' || v['mediaType'] == 'audio')) {
        sawInbound = true;
        lost += _num(v['packetsLost'])?.toInt() ?? 0;
        received += _num(v['packetsReceived'])?.toInt() ?? 0;
        final double? j = _num(v['jitter']);
        if (j != null) jitter = j * 1000;
      } else if (r.key == 'outbound-rtp' &&
          (v['kind'] == 'audio' || v['mediaType'] == 'audio')) {
        outSent += _num(v['packetsSent'])?.toInt() ?? 0;
      } else if (r.key == 'remote-inbound-rtp' &&
          (v['kind'] == null || v['kind'] == 'audio' || v['mediaType'] == 'audio')) {
        sawRemoteInbound = true;
        final double? t = _num(v['roundTripTime']);
        if (rtt == null && t != null) rtt = t * 1000;
        outLost += _num(v['packetsLost'])?.toInt() ?? 0;
        final double? fl = _num(v['fractionLost']);
        if (fl != null) fractionLost = fl * 100;
        final double? oj = _num(v['jitter']);
        if (oj != null) outJitter = oj * 1000;
      }
    }

    double? loss;
    if (sawInbound) {
      final int dLost = lost - _lastLost;
      final int dRecv = received - _lastReceived;
      _lastLost = lost;
      _lastReceived = received;
      final int total = dLost + dRecv;
      if (total > 0 && dLost >= 0) loss = dLost * 100 / total;
    }

    double? outLoss;
    if (sawRemoteInbound) {
      final int dOutLost = outLost - _lastOutLost;
      final int dOutSent = outSent - _lastOutSent;
      _lastOutLost = outLost;
      _lastOutSent = outSent;
      if (dOutSent > 0 && dOutLost >= 0) {
        outLoss = (dOutLost * 100 / dOutSent).clamp(0, 100).toDouble();
      } else if (fractionLost != null) {
        outLoss = fractionLost.clamp(0, 100).toDouble();
      }
    }
    return CallQualitySample(
      rttMs: rtt,
      lossPercent: loss,
      jitterMs: jitter,
      outboundLossPercent: outLoss,
      outboundJitterMs: outJitter,
    );
  }

  static double? _num(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }
}

/// "Poor connection" with hysteresis: two poor samples in a row to show it,
/// two good ones to hide it. After [suggestCameraOffAfter] poor samples in
/// a row on a video call, suggest turning the camera off once (IMO-like
/// voice on a weak network).
class CallQualityEvaluator {
  CallQualityEvaluator({
    this.maxRttMs = 500,
    this.maxLossPercent = 10,
    this.maxJitterMs = 80,
    this.samplesToFlip = 2,
    this.suggestCameraOffAfter = 4,
  });

  final double maxRttMs;
  final double maxLossPercent;
  final double maxJitterMs;
  final int samplesToFlip;
  final int suggestCameraOffAfter;

  bool _poor = false;
  int _poorRun = 0;
  int _goodRun = 0;
  bool _suggested = false;

  bool get isPoor => _poor;

  bool isPoorSample(CallQualitySample s) =>
      (s.rttMs ?? 0) > maxRttMs ||
      (s.lossPercent ?? 0) > maxLossPercent ||
      (s.jitterMs ?? 0) > maxJitterMs;

  /// Feeds one sample. Returns true when [isPoor] changed.
  bool add(CallQualitySample s) {
    if (s.isEmpty) return false;
    if (isPoorSample(s)) {
      _poorRun++;
      _goodRun = 0;
    } else {
      _goodRun++;
      _poorRun = 0;
    }
    if (!_poor && _poorRun >= samplesToFlip) {
      _poor = true;
      return true;
    }
    if (_poor && _goodRun >= samplesToFlip) {
      _poor = false;
      return true;
    }
    return false;
  }

  /// True once per call, when the link stayed poor long enough.
  bool takeCameraOffSuggestion({required bool videoOn}) {
    if (_suggested || !videoOn || _poorRun < suggestCameraOffAfter) {
      return false;
    }
    _suggested = true;
    return true;
  }

  /// Determines which side's network is poor using directional packet loss /
  /// jitter (`inbound-rtp` = remote->local, `remote-inbound-rtp` = local->remote)
  /// and optional peer-reported status.
  static CallPoorSide resolvePoorSide({
    required bool localPoor,
    bool remoteReportedPoor = false,
    CallQualitySample? sample,
  }) {
    if (!localPoor && !remoteReportedPoor) return CallPoorSide.none;

    final double inLoss = sample?.lossPercent ?? 0;
    final double outLoss = sample?.outboundLossPercent ?? 0;
    final double inJitter = sample?.jitterMs ?? 0;
    final double outJitter = sample?.outboundJitterMs ?? 0;

    final bool outBad = outLoss > 10 || outJitter > 80;
    final bool inBad = inLoss > 10 || inJitter > 80;

    if (outBad && inBad) return CallPoorSide.both;
    if (outBad && !inBad) return CallPoorSide.local;
    if (inBad && !outBad) return CallPoorSide.remote;

    if (outLoss >= inLoss + 3 && outLoss > 4) return CallPoorSide.local;
    if (inLoss >= outLoss + 3 && inLoss > 4) return CallPoorSide.remote;

    if (localPoor && !remoteReportedPoor) return CallPoorSide.local;
    if (!localPoor && remoteReportedPoor) return CallPoorSide.remote;
    if (localPoor && remoteReportedPoor) return CallPoorSide.both;
    return CallPoorSide.unknown;
  }

  static String formatPoorConnectionText({
    required CallPoorSide side,
    String remoteName = '',
  }) {
    final String cleanName = remoteName.trim();
    switch (side) {
      case CallPoorSide.local:
        return 'Your internet connection is poor';
      case CallPoorSide.remote:
        return cleanName.isNotEmpty
            ? "$cleanName's connection is poor"
            : "Other user's connection is poor";
      case CallPoorSide.both:
        return 'Both connections are poor';
      case CallPoorSide.unknown:
        return 'Poor connection';
      case CallPoorSide.none:
        return '';
    }
  }
}
