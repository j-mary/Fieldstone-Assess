import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../domain/models.dart';
import '../app_controller.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({
    required this.controller,
    required this.assessment,
    required this.attemptId,
    super.key,
  });

  final AppController controller;
  final Assessment assessment;
  final String attemptId;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  final Map<int, int> _answers = {};
  late int _secondsLeft;
  Timer? _timer;
  int _current = 0;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _secondsLeft = widget.assessment.durationMinutes * 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        _timer?.cancel();
        setState(() => _secondsLeft = 0);
        _submit(timedOut: true);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _submit({bool timedOut = false}) async {
    if (_submitting) return;
    if (!timedOut) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Submit this exam?'),
          content: Text(
            '${_answers.length} of ${widget.assessment.questions.length} questions are answered. Your submission will be saved safely on this tablet.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep working'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Submit exam'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    setState(() => _submitting = true);
    _timer?.cancel();
    final result = await widget.controller.submitAttempt(
      attemptId: widget.attemptId,
      assessment: widget.assessment,
      answers: _answers,
      latePenalty: timedOut ? 2 : 0,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.task_alt_rounded,
          size: 54,
          color: AppTheme.mint,
        ),
        title: const Text('Submission saved'),
        content: Text(
          'Score: ${result.score}/${result.totalPoints}\n\nThis result is queued locally and will sync automatically on Wi-Fi.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Back to exams'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.assessment.questions;
    final question = questions[_current];
    final minutes = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final seconds = (_secondsLeft % 60).toString().padLeft(2, '0');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Leave the exam?'),
            content: const Text(
              'Your current answers are saved as a draft on this device.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Stay'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Save and leave'),
              ),
            ],
          ),
        );
        if (leave == true) {
          await widget.controller.saveDraft(widget.attemptId, _answers);
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF2F4F8),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          toolbarHeight: 76,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Row(
            children: [
              IconButton(
                onPressed: () async {
                  await widget.controller.saveDraft(widget.attemptId, _answers);
                  if (context.mounted) Navigator.maybePop(context);
                },
                icon: const Icon(Icons.close_rounded),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.assessment.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'Answers save automatically',
                    style: TextStyle(fontSize: 11, color: Color(0xFF7C8597)),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _secondsLeft < 300
                      ? Colors.red.withValues(alpha: .09)
                      : AppTheme.blue.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      color: _secondsLeft < 300 ? Colors.red : AppTheme.blue,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$minutes:$seconds',
                      style: TextStyle(
                        color: _secondsLeft < 300 ? Colors.red : AppTheme.ink,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: const Text('Submit exam'),
              ),
              const SizedBox(width: 20),
            ],
          ),
        ),
        body: Row(
          children: [
            Container(
              width: 238,
              color: Colors.white,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'QUESTIONS',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF8A93A5),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 9,
                            mainAxisSpacing: 9,
                          ),
                      itemCount: questions.length,
                      itemBuilder: (context, index) {
                        final answered = _answers.containsKey(
                          questions[index].id,
                        );
                        final selected = index == _current;
                        return Material(
                          color: selected
                              ? AppTheme.blue
                              : answered
                              ? AppTheme.mint.withValues(alpha: .15)
                              : const Color(0xFFF1F3F7),
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _current = index),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: selected ? Colors.white : AppTheme.ink,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Text(
                    '${_answers.length}/${questions.length} answered',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: _answers.length / questions.length,
                    borderRadius: BorderRadius.circular(10),
                    minHeight: 7,
                    color: AppTheme.mint,
                    backgroundColor: const Color(0xFFE6E9EF),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(42),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(36),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'QUESTION ${_current + 1} OF ${questions.length}',
                              style: const TextStyle(
                                color: AppTheme.blue,
                                fontSize: 11,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              question.prompt,
                              style: const TextStyle(
                                color: AppTheme.ink,
                                fontSize: 25,
                                height: 1.35,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 30),
                            ...List.generate(
                              question.options.length,
                              (index) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _OptionTile(
                                  letter: String.fromCharCode(65 + index),
                                  label: question.options[index],
                                  selected: _answers[question.id] == index,
                                  onTap: () {
                                    setState(
                                      () => _answers[question.id] = index,
                                    );
                                    widget.controller.saveDraft(
                                      widget.attemptId,
                                      _answers,
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _current == 0
                                      ? null
                                      : () => setState(() => _current--),
                                  icon: const Icon(Icons.arrow_back_rounded),
                                  label: const Text('Previous'),
                                ),
                                const Spacer(),
                                FilledButton.icon(
                                  onPressed: _current == questions.length - 1
                                      ? () => _submit()
                                      : () => setState(() => _current++),
                                  iconAlignment: IconAlignment.end,
                                  icon: Icon(
                                    _current == questions.length - 1
                                        ? Icons.check_rounded
                                        : Icons.arrow_forward_rounded,
                                  ),
                                  label: Text(
                                    _current == questions.length - 1
                                        ? 'Review & submit'
                                        : 'Next question',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String letter;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? AppTheme.blue.withValues(alpha: .07)
        : const Color(0xFFF7F8FA),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? AppTheme.blue : const Color(0xFFE5E8EE),
        width: selected ? 2 : 1,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected ? AppTheme.blue : Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  letter,
                  style: TextStyle(
                    color: selected ? Colors.white : AppTheme.ink,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: AppTheme.blue),
          ],
        ),
      ),
    ),
  );
}
