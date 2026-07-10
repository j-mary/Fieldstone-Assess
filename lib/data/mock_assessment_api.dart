import 'dart:async';
import 'dart:convert';

class MockAssessmentApi {
  static final Set<String> _processedKeys = <String>{};

  Future<void> submit({
    required String idempotencyKey,
    required String payloadJson,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (_processedKeys.contains(idempotencyKey)) return;
    final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
    if (payload['attemptId'] == null) {
      throw const FormatException('Submission payload has no attempt id.');
    }
    _processedKeys.add(idempotencyKey);
  }
}
