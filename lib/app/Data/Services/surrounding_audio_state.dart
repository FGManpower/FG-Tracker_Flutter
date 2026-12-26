enum SurroundingAudioState {
  idle,
  checkingAvailability,
  unavailable,
  requesting,
  waitingForApproval,
  connecting,
  listening,
  stopping,
  ended,
  rejected,
  disconnected,
  error,
}

extension SurroundingAudioStateExtension
on SurroundingAudioState {

  bool get isListening =>
      this == SurroundingAudioState.listening;

  bool get isLoading =>
      this == SurroundingAudioState.checkingAvailability ||
          this == SurroundingAudioState.requesting ||
          this == SurroundingAudioState.connecting ||
          this == SurroundingAudioState.stopping;

  String get message {
    switch (this) {
      case SurroundingAudioState.idle:
        return 'Ready';

      case SurroundingAudioState.checkingAvailability:
        return 'Checking availability...';

      case SurroundingAudioState.unavailable:
        return 'Child device is unavailable';

      case SurroundingAudioState.requesting:
        return 'Sending request...';

      case SurroundingAudioState.waitingForApproval:
        return 'Waiting for child approval';

      case SurroundingAudioState.connecting:
        return 'Connecting audio...';

      case SurroundingAudioState.listening:
        return 'Live audio session active';

      case SurroundingAudioState.stopping:
        return 'Stopping session...';

      case SurroundingAudioState.ended:
        return 'Session ended';

      case SurroundingAudioState.rejected:
        return 'Request declined';

      case SurroundingAudioState.disconnected:
        return 'Connection lost';

      case SurroundingAudioState.error:
        return 'Something went wrong';
    }
  }
}