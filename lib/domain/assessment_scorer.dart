import 'models.dart';

abstract final class AssessmentScorer {
  static SubmissionResult score(
    List<Question> questions,
    Map<int, int> answers, {
    int latePenalty = 0,
  }) {
    final total = questions.fold<int>(
      0,
      (sum, question) => sum + question.points,
    );
    final earned = questions.fold<int>(0, (sum, question) {
      return sum +
          (answers[question.id] == question.correctOption
              ? question.points
              : 0);
    });
    return SubmissionResult(
      score: (earned - latePenalty).clamp(0, total),
      totalPoints: total,
    );
  }
}
