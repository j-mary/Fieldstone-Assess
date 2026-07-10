import 'package:assessment_sync_demo/domain/assessment_scorer.dart';
import 'package:assessment_sync_demo/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const questions = [
    Question(
      id: 1,
      prompt: 'First',
      options: ['A', 'B'],
      correctOption: 0,
      points: 10,
    ),
    Question(
      id: 2,
      prompt: 'Second',
      options: ['A', 'B'],
      correctOption: 1,
      points: 15,
    ),
  ];

  test('awards points only for correct answers', () {
    final result = AssessmentScorer.score(questions, {1: 0, 2: 0});

    expect(result.score, 10);
    expect(result.totalPoints, 25);
  });

  test('deducts a penalty without producing a negative score', () {
    final result = AssessmentScorer.score(questions, {1: 0}, latePenalty: 20);

    expect(result.score, 0);
    expect(result.totalPoints, 25);
  });
}
