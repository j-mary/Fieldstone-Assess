import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../domain/models.dart';
import '../app_controller.dart';
import '../widgets/common.dart';
import 'exam_screen.dart';

class AssessmentsScreen extends StatelessWidget {
  const AssessmentsScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final isStudent = controller.user!.role == UserRole.student;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(38, 32, 38, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            title: isStudent ? 'My exams' : 'Assessments',
            subtitle: isStudent
                ? 'Downloaded to this tablet and ready when you are.'
                : 'Review available exams and their offline status.',
            trailing: StatusPill(
              label: '${controller.assessments.length} on device',
              icon: Icons.tablet_android_rounded,
              color: AppTheme.blue,
            ),
          ),
          const SizedBox(height: 30),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.55,
              crossAxisSpacing: 18,
              mainAxisSpacing: 18,
            ),
            itemCount: controller.assessments.length,
            itemBuilder: (context, index) {
              final assessment = controller.assessments[index];
              return _AssessmentCard(
                assessment: assessment,
                isStudent: isStudent,
                onStart: assessment.status == 'Ready offline' && isStudent
                    ? () async {
                        final attemptId = await controller.startAttempt(
                          assessment,
                        );
                        if (!context.mounted) return;
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ExamScreen(
                              controller: controller,
                              assessment: assessment,
                              attemptId: attemptId,
                            ),
                          ),
                        );
                      }
                    : null,
              );
            },
          ),
          if (!isStudent) ...[
            const SizedBox(height: 28),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppTheme.mint.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF159B7B),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Teacher preview mode',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Exam authoring is expected from the backend. This prototype focuses on reliable tablet delivery and collection.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AssessmentCard extends StatelessWidget {
  const _AssessmentCard({
    required this.assessment,
    required this.isStudent,
    this.onStart,
  });
  final Assessment assessment;
  final bool isStudent;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final colors = <Color>[
      AppTheme.blue,
      const Color(0xFF9A62D6),
      const Color(0xFFF09A58),
    ];
    final color = colors[(assessment.id - 1) % colors.length];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .11),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(Icons.menu_book_rounded, color: color),
                ),
                const Spacer(),
                StatusPill(
                  label: assessment.status,
                  color: assessment.status == 'Ready offline'
                      ? AppTheme.mint
                      : const Color(0xFF8791A6),
                  icon: assessment.status == 'Ready offline'
                      ? Icons.download_done_rounded
                      : Icons.lock_clock_outlined,
                ),
              ],
            ),
            const SizedBox(height: 17),
            Text(
              assessment.subject.toUpperCase(),
              style: TextStyle(
                color: color,
                fontSize: 11,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              assessment.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Spacer(),
            Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 17,
                  color: Color(0xFF7B8496),
                ),
                const SizedBox(width: 6),
                Text('${assessment.durationMinutes} min'),
                const SizedBox(width: 18),
                const Icon(
                  Icons.help_outline_rounded,
                  size: 17,
                  color: Color(0xFF7B8496),
                ),
                const SizedBox(width: 6),
                Text('${assessment.questions.length} questions'),
                const Spacer(),
                if (isStudent)
                  FilledButton(
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(104, 42),
                    ),
                    child: Text(onStart == null ? 'Locked' : 'Begin'),
                  )
                else
                  TextButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Preview'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
