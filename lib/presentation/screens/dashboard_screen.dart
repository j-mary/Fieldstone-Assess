import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../domain/models.dart';
import '../app_controller.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    required this.controller,
    required this.onViewAssessments,
    super.key,
  });

  final AppController controller;
  final VoidCallback onViewAssessments;

  @override
  Widget build(BuildContext context) {
    final user = controller.user!;
    final pending = controller.queue
        .where((item) => item.status != 'synced')
        .length;
    final average = controller.attempts.isEmpty
        ? 0
        : controller.attempts
                  .map((attempt) => attempt.score / attempt.totalPoints * 100)
                  .reduce((a, b) => a + b) /
              controller.attempts.length;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(38, 32, 38, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            title: 'Good day, ${user.name.split(' ').first}',
            subtitle: user.role == UserRole.student
                ? 'Ready for your next assessment, online or offline.'
                : 'Here is what is happening across this tablet.',
            trailing: const StatusPill(
              label: 'Offline ready',
              icon: Icons.cloud_done_outlined,
            ),
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  height: 218,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.blue, Color(0xFF667FE5)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              user.role == UserRole.student
                                  ? 'Your next challenge awaits.'
                                  : 'Assessments stay on track.',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${controller.assessments.where((item) => item.status == 'Ready offline').length} assessments are downloaded and available without internet.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .75),
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 20),
                            FilledButton.tonal(
                              onPressed: onViewAssessments,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(150, 45),
                                backgroundColor: Colors.white,
                                foregroundColor: AppTheme.blue,
                              ),
                              child: Text(
                                user.role == UserRole.student
                                    ? 'View my exams'
                                    : 'Open assessments',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 22),
                      Icon(
                        Icons.auto_stories_rounded,
                        color: Colors.white.withValues(alpha: .22),
                        size: 112,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: _SyncSnapshot(
                  pending: pending,
                  total: controller.queue.length,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.assignment_turned_in_outlined,
                  color: AppTheme.blue,
                  value: '${controller.attempts.length}',
                  label: user.role == UserRole.student
                      ? 'Completed exams'
                      : 'Submissions',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _MetricCard(
                  icon: Icons.trending_up_rounded,
                  color: AppTheme.mint,
                  value: '${average.round()}%',
                  label: 'Average score',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _MetricCard(
                  icon: Icons.storage_rounded,
                  color: const Color(0xFFF0A44A),
                  value: '${controller.assessments.length}',
                  label: 'Saved offline',
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Text(
                'Recent results',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              TextButton(
                onPressed: onViewAssessments,
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: controller.attempts.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(
                      child: Text(
                        'No submitted exams yet. Your results will appear here.',
                      ),
                    ),
                  )
                : Column(
                    children: controller.attempts
                        .take(4)
                        .map((attempt) => _AttemptRow(attempt: attempt))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SyncSnapshot extends StatelessWidget {
  const _SyncSnapshot({required this.pending, required this.total});
  final int pending;
  final int total;

  @override
  Widget build(BuildContext context) => Card(
    child: SizedBox(
      height: 218,
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.sync_rounded, color: AppTheme.blue),
                SizedBox(width: 9),
                Text(
                  'Sync snapshot',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              '$pending',
              style: Theme.of(
                context,
              ).textTheme.displaySmall?.copyWith(fontSize: 42),
            ),
            Text(
              pending == 1
                  ? 'item waiting for Wi-Fi'
                  : 'items waiting for Wi-Fi',
            ),
            const Spacer(),
            LinearProgressIndicator(
              value: total == 0 ? 1 : (total - pending) / total,
              minHeight: 7,
              borderRadius: BorderRadius.circular(10),
              backgroundColor: const Color(0xFFE7EAF0),
              color: AppTheme.mint,
            ),
          ],
        ),
      ),
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(21),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 23,
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: Color(0xFF778197), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow({required this.attempt});
  final AttemptSummary attempt;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.blue.withValues(alpha: .09),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.description_outlined, color: AppTheme.blue),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                attempt.assessmentTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              Text(
                _date(attempt.submittedAt),
                style: const TextStyle(fontSize: 12, color: Color(0xFF828B9D)),
              ),
            ],
          ),
        ),
        StatusPill(
          label: attempt.syncStatus == 'synced' ? 'Synced' : 'Queued',
          color: attempt.syncStatus == 'synced'
              ? AppTheme.mint
              : const Color(0xFFF0A44A),
          icon: attempt.syncStatus == 'synced'
              ? Icons.check_rounded
              : Icons.schedule_rounded,
        ),
        const SizedBox(width: 22),
        Text(
          '${attempt.score}/${attempt.totalPoints}',
          style: const TextStyle(
            color: AppTheme.ink,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  String _date(DateTime date) => '${date.day}/${date.month}/${date.year}';
}
