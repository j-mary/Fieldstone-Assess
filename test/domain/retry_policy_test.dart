import 'package:assessment_sync_demo/domain/retry_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses exponential delays', () {
    expect(RetryPolicy.delayForAttempt(0), const Duration(minutes: 1));
    expect(RetryPolicy.delayForAttempt(1), const Duration(minutes: 2));
    expect(RetryPolicy.delayForAttempt(4), const Duration(minutes: 16));
  });

  test('caps very large delays', () {
    expect(RetryPolicy.delayForAttempt(100), const Duration(hours: 6));
  });
}
