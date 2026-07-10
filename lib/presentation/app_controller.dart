import 'package:flutter/foundation.dart';

import '../core/background_sync.dart';
import '../data/assessment_repository.dart';
import '../data/sync_service.dart';
import '../domain/models.dart';

class AppController extends ChangeNotifier {
  AppController({AssessmentRepository? repository, SyncService? syncService})
    : _repository = repository ?? AssessmentRepository(),
      _syncService = syncService ?? SyncService();

  final AssessmentRepository _repository;
  final SyncService _syncService;

  AppUser? user;
  List<Assessment> assessments = const [];
  List<AttemptSummary> attempts = const [];
  List<SyncQueueItem> queue = const [];
  bool isLoading = false;
  bool isSyncing = false;
  String? error;

  Future<bool> signIn(String pin) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      user = await _repository.authenticate(pin);
      if (user == null) {
        error = 'That PIN is not recognized. Try one of the demo accounts.';
        return false;
      }
      assessments = await _repository.getAssessments();
      await refresh();
      return true;
    } catch (_) {
      error = 'We could not open the offline database. Please try again.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    final activeUser = user;
    if (activeUser == null) return;
    attempts = await _repository.getAttempts(activeUser.id, activeUser.role);
    queue = await _repository.getQueue();
    notifyListeners();
  }

  Future<String> startAttempt(Assessment assessment) {
    return _repository.startAttempt(assessment, user!);
  }

  Future<void> saveDraft(String attemptId, Map<int, int> answers) {
    return _repository.saveDraft(attemptId, answers);
  }

  Future<SubmissionResult> submitAttempt({
    required String attemptId,
    required Assessment assessment,
    required Map<int, int> answers,
    int latePenalty = 0,
  }) async {
    final result = await _repository.submitAttempt(
      attemptId: attemptId,
      assessment: assessment,
      user: user!,
      answers: answers,
      latePenalty: latePenalty,
    );
    await scheduleSubmissionSync();
    await refresh();
    return result;
  }

  Future<SyncReport> syncNow() async {
    isSyncing = true;
    notifyListeners();
    try {
      return await _syncService.syncPending();
    } finally {
      isSyncing = false;
      await refresh();
    }
  }

  void signOut() {
    user = null;
    assessments = const [];
    attempts = const [];
    queue = const [];
    error = null;
    notifyListeners();
  }
}
