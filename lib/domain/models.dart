enum UserRole { admin, teacher, student }

extension UserRoleLabel on UserRole {
  String get label => name[0].toUpperCase() + name.substring(1);
}

class AppUser {
  const AppUser({required this.id, required this.name, required this.role});

  final int id;
  final String name;
  final UserRole role;
}

class Question {
  const Question({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctOption,
    required this.points,
  });

  final int id;
  final String prompt;
  final List<String> options;
  final int correctOption;
  final int points;
}

class Assessment {
  const Assessment({
    required this.id,
    required this.title,
    required this.subject,
    required this.durationMinutes,
    required this.questions,
    required this.status,
  });

  final int id;
  final String title;
  final String subject;
  final int durationMinutes;
  final List<Question> questions;
  final String status;

  int get totalPoints =>
      questions.fold(0, (sum, question) => sum + question.points);
}

class AttemptSummary {
  const AttemptSummary({
    required this.id,
    required this.assessmentTitle,
    required this.score,
    required this.totalPoints,
    required this.submittedAt,
    required this.syncStatus,
  });

  final String id;
  final String assessmentTitle;
  final int score;
  final int totalPoints;
  final DateTime submittedAt;
  final String syncStatus;
}

class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.attemptId,
    required this.status,
    required this.retryCount,
    required this.createdAt,
    this.lastError,
    this.nextRetryAt,
  });

  final int id;
  final String attemptId;
  final String status;
  final int retryCount;
  final DateTime createdAt;
  final String? lastError;
  final DateTime? nextRetryAt;
}

class SubmissionResult {
  const SubmissionResult({required this.score, required this.totalPoints});

  final int score;
  final int totalPoints;
}
