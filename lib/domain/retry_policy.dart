abstract final class RetryPolicy {
  static const _maximumDelay = Duration(hours: 6);

  static Duration delayForAttempt(int retryCount) {
    final exponent = retryCount.clamp(0, 16);
    final delay = Duration(minutes: 1 << exponent);
    return delay > _maximumDelay ? _maximumDelay : delay;
  }
}
