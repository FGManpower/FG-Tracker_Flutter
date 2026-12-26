class SurroundingAudioSession {
  final String sessionId;
  final int groupId;
  final int childId;
  final int? parentId;

  final String? sharingId;

  final String backendStatus;

  final DateTime? requestedAt;
  final DateTime? acceptedAt;
  final DateTime? startedAt;
  final DateTime? locallyApprovedAt;

  final bool locallyApproved;

  const SurroundingAudioSession({
    required this.sessionId,
    required this.groupId,
    required this.childId,
    this.parentId,
    this.sharingId,
    this.backendStatus = 'PENDING',
    this.requestedAt,
    this.acceptedAt,
    this.startedAt,
    this.locallyApprovedAt,
    this.locallyApproved = false,
  });

  // BACKEND SESSION STATUS

  bool get isPending =>
      backendStatus == 'PENDING';

  bool get isAccepted =>
      backendStatus == 'ACCEPTED';

  bool get isEnded =>
      backendStatus == 'ENDED';

  // SESSION VALIDATION

  bool get hasValidParticipants {
    final parent = parentId;

    return groupId > 0 &&
        childId > 0 &&
        parent != null &&
        parent > 0 &&
        parent != childId &&
        sessionId.trim().isNotEmpty;
  }

  // LOCAL CONSENT VALIDATION

  bool get hasLocalConsent =>
      locallyApproved &&
          locallyApprovedAt != null &&
          !isEnded;

  // APPROVAL TIMEOUT

  bool get isApprovalExpired {
    final requested = requestedAt;

    if (requested == null) return true;

    final elapsed =
    DateTime.now().difference(requested);

    return elapsed.isNegative ||
        elapsed >= const Duration(seconds: 60);
  }

  // ACCEPTED SESSION TIMEOUT

  bool get isSessionExpired {
    final accepted = acceptedAt;

    if (accepted == null) return true;

    final elapsed =
    DateTime.now().difference(accepted);

    return elapsed.isNegative ||
        elapsed >= const Duration(minutes: 30);
  }

  // ELAPSED AUDIO DURATION

  Duration get elapsedDuration {
    final start = startedAt;

    if (start == null) {
      return Duration.zero;
    }

    final duration =
    DateTime.now().difference(start);

    return duration.isNegative
        ? Duration.zero
        : duration;
  }

  // CREATE SESSION FROM BACKEND RESPONSE

  factory SurroundingAudioSession.fromJson(
      Map<String, dynamic> json,
      ) {
    final sessionId = json['sessionId'];
    final groupId = json['groupId'];
    final parentId = json['parentId'];
    final childId = json['childId'];
    final sharingId = json['sharingId'];
    final status = json['status'];

    if (sessionId is! String ||
        sessionId.trim().isEmpty) {
      throw const FormatException(
        'Invalid sessionId',
      );
    }

    if (groupId is! int || groupId <= 0) {
      throw const FormatException(
        'Invalid groupId',
      );
    }

    if (parentId is! int ||
        parentId <= 0 ||
        childId is! int ||
        childId <= 0 ||
        parentId == childId) {
      throw const FormatException(
        'Invalid session participants',
      );
    }

    if (status != 'PENDING' &&
        status != 'ACCEPTED' &&
        status != 'ENDED') {
      throw const FormatException(
        'Invalid session status',
      );
    }

    if (sharingId != null &&
        (sharingId is! String ||
            sharingId.trim().isEmpty)) {
      throw const FormatException(
        'Invalid sharingId',
      );
    }

    final now = DateTime.now();

    return SurroundingAudioSession(
      sessionId: sessionId,
      groupId: groupId,
      parentId: parentId,
      childId: childId,
      sharingId: sharingId as String?,
      backendStatus: status as String,
      requestedAt: now,
      acceptedAt:
      status == 'ACCEPTED' ? now : null,

      // Backend response must never grant
      // local microphone consent.
      locallyApproved: false,
      locallyApprovedAt: null,
      startedAt: null,
    );
  }

  // VERIFY SESSION IDENTITY

  bool matchesSession({
    required String sessionId,
    required int groupId,
    required int parentId,
    required int childId,
  }) {
    return this.sessionId == sessionId &&
        this.groupId == groupId &&
        this.parentId == parentId &&
        this.childId == childId;
  }

  // COPY SESSION

  SurroundingAudioSession copyWith({
    String? sessionId,
    int? groupId,
    int? childId,
    int? parentId,
    String? sharingId,
    String? backendStatus,
    DateTime? requestedAt,
    DateTime? acceptedAt,
    DateTime? startedAt,
    DateTime? locallyApprovedAt,
    bool? locallyApproved,
    bool clearLocalConsent = false,
    bool clearStartedAt = false,
  }) {
    final identityChanged =
        (sessionId != null &&
            sessionId != this.sessionId) ||
            (groupId != null &&
                groupId != this.groupId) ||
            (childId != null &&
                childId != this.childId) ||
            (parentId != null &&
                parentId != this.parentId) ||
            (sharingId != null &&
                sharingId != this.sharingId);

    final nextStatus =
        backendStatus ?? this.backendStatus;

    final resetConsent =
        clearLocalConsent ||
            identityChanged ||
            nextStatus == 'ENDED' ||
            locallyApproved == false;

    return SurroundingAudioSession(
      sessionId:
      sessionId ?? this.sessionId,

      groupId:
      groupId ?? this.groupId,

      childId:
      childId ?? this.childId,

      parentId:
      parentId ?? this.parentId,

      sharingId:
      sharingId ?? this.sharingId,

      backendStatus: nextStatus,

      requestedAt: identityChanged
          ? requestedAt
          : requestedAt ?? this.requestedAt,

      acceptedAt: identityChanged
          ? acceptedAt
          : acceptedAt ?? this.acceptedAt,

      startedAt: clearStartedAt ||
          identityChanged ||
          nextStatus == 'ENDED'
          ? null
          : startedAt ?? this.startedAt,

      locallyApprovedAt: resetConsent
          ? null
          : locallyApprovedAt ??
          this.locallyApprovedAt,

      locallyApproved: resetConsent
          ? false
          : locallyApproved ??
          this.locallyApproved,
    );
  }
}