import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/assignment_submission.dart';
import '../data/assignment_repository.dart';

class AssignmentSubmissionDetailScreen extends ConsumerStatefulWidget {
  const AssignmentSubmissionDetailScreen({
    super.key,
    required this.submissionUuid,
  });

  final String submissionUuid;

  @override
  ConsumerState<AssignmentSubmissionDetailScreen> createState() =>
      _AssignmentSubmissionDetailScreenState();
}

class _AssignmentSubmissionDetailScreenState
    extends ConsumerState<AssignmentSubmissionDetailScreen> {
  late Future<AssignmentSubmissionReview> result;
  bool grading = false;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(
      covariant AssignmentSubmissionDetailScreen oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.submissionUuid != widget.submissionUuid) {
      revision++;
      grading = false;
      reload();
    }
  }

  void reload() {
    result = ref
        .read(assignmentRepositoryProvider)
        .submissionDetail(widget.submissionUuid);
  }

  void refresh() {
    if (!grading) setState(reload);
  }

  void back() {
    if (grading) return;

    if (context.canPop()) {
      context.pop();
    } else {
      final uuid =
      GoRouterState.of(context).pathParameters['assignmentUuid'];

      context.go(
        uuid == null
            ? '/assignments'
            : '/assignments/$uuid/submissions',
      );
    }
  }

  Future<void> grade(
      AssignmentSubmissionReview submission,
      ) async {
    if (grading || !_canGrade(submission)) return;

    final ticket = revision;
    setState(() => grading = true);

    try {
      final updated = await showDialog<AssignmentSubmissionReview>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _GradeDialog(submission: submission),
      );

      if (!mounted || ticket != revision || updated == null) return;

      setState(() => result = Future.value(updated));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Submission graded successfully.'),
        ),
      );
    } finally {
      if (mounted && ticket == revision) {
        setState(() => grading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !grading,
    child: Container(
      color: const Color(0xFFF5FCF8),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: FutureBuilder<AssignmentSubmissionReview>(
                future: result,
                builder: (context, snapshot) {
                  final state = adminFutureState(snapshot, noun: 'submission', onRetry: refresh);
                  if (state != null) return state;
                  final s = snapshot.data!;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF008E79), Color(0xFF009E87), Color(0xFF32CBA9)]),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [BoxShadow(color: const Color(0xFF009E87).withValues(alpha: 0.10), blurRadius: 18, offset: const Offset(0, 6))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.fact_check_outlined, size: 17, color: Colors.white),
                              const SizedBox(width: 8),
                              const Expanded(child: Text('SUBMISSION REVIEW', style: TextStyle(color: Color(0xFFDEFFFB), fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w800))),
                              IconButton(onPressed: grading ? null : refresh, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded, color: Colors.white)),
                            ]),
                            const SizedBox(height: 9),
                            Text(s.studentName, softWrap: true, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                            const SizedBox(height: 5),
                            Text(s.assignmentTitle, softWrap: true, style: const TextStyle(fontSize: 13, color: Color(0xFFE4FFFD))),
                            const SizedBox(height: 12),
                            SoftBadge(label: s.status, foreground: const Color(0xFF007D69), background: Colors.white),
                            if (_canGrade(s)) ...[
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: grading ? null : () => grade(s),
                                icon: const Icon(Icons.fact_check_outlined, size: 18),
                                label: Text(s.status == 'GRADED' ? 'Update Grade' : 'Grade Submission'),
                                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF007D69), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(builder: (context, box) {
                        final columns = box.maxWidth >= 760 ? 3 : box.maxWidth >= 360 ? 2 : 1;
                        const gap = 9.0;
                        final tileWidth = (box.maxWidth - gap * (columns - 1)) / columns;
                        return Wrap(spacing: gap, runSpacing: gap, children: [
                          SizedBox(width: tileWidth, child: _SubmissionMetricCard(label: 'Answers', value: '${s.answers.length}', caption: 'Submitted', icon: Icons.quiz_outlined, accent: const Color(0xFF009E87), tint: const Color(0xFFDDF8EB))),
                          SizedBox(width: tileWidth, child: _SubmissionMetricCard(label: 'Max Marks', value: _marks(s.assignmentMaxMarks), caption: 'Available', icon: Icons.stars_outlined, accent: const Color(0xFF9333EA), tint: const Color(0xFFF3E8FF))),
                          SizedBox(width: tileWidth, child: _SubmissionMetricCard(label: 'Obtained', value: s.totalMarksObtained == null ? '—' : _marks(s.totalMarksObtained!), caption: s.totalMarksObtained == null ? 'Not graded' : 'Total score', icon: Icons.verified_outlined, accent: const Color(0xFF059669), tint: const Color(0xFFDCFCE7))),
                        ]);
                      }),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _submissionCardDecoration(),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Row(children: [
                            Icon(Icons.person_outline_rounded, color: Color(0xFF009E87), size: 21),
                            SizedBox(width: 8),
                            Expanded(child: Text('Submission Information', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF173D36)))),
                          ]),
                          const SizedBox(height: 11),
                          _InfoRow(label: 'Admission number', value: s.admissionNumber),
                          _InfoRow(label: 'Assignment', value: s.assignmentTitle),
                          _InfoRow(label: 'Maximum marks', value: _marks(s.assignmentMaxMarks)),
                          _InfoRow(label: 'Marks obtained', value: s.totalMarksObtained == null ? null : _marks(s.totalMarksObtained!)),
                          _InfoRow(label: 'Submitted at', value: _date(s.submittedAt)),
                          _InfoRow(label: 'Graded at', value: _date(s.gradedAt)),
                          _InfoRow(label: 'Graded by', value: s.gradedByName),
                          _InfoRow(label: 'Overall feedback', value: s.feedback),
                        ]),
                      ),
                      if (!['SUBMITTED', 'GRADED'].contains(s.status)) ...[
                        const SizedBox(height: 12),
                        const _SubmissionNotice(text: 'Only submitted or graded work can be graded.'),
                      ],
                      if (!s.answers.any(_manual)) ...[
                        const SizedBox(height: 12),
                        const _SubmissionNotice(text: 'No text or file answers require manual grading. MCQ marks are automatic.'),
                      ],
                      const SizedBox(height: 21),
                      Row(children: [
                        const Icon(Icons.library_books_outlined, color: Color(0xFF009E87), size: 22),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Student Answers (${s.answers.length})', style: const TextStyle(color: Color(0xFF173D36), fontSize: 18, fontWeight: FontWeight.w800))),
                      ]),
                      const SizedBox(height: 12),
                      if (s.answers.isEmpty)
                        const AdminStateMessage(icon: Icons.inbox_outlined, title: 'No answers', message: 'No answers are available for this submission.'),
                      for (final answer in s.answers) ...[
                        _AnswerCard(answer: answer),
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

BoxDecoration _submissionCardDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: const Color(0xFFDCEFE6)),
  boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: 0.055), blurRadius: 16, offset: const Offset(0, 5))],
);

class _SubmissionMetricCard extends StatelessWidget {
  const _SubmissionMetricCard({required this.label, required this.value, required this.caption, required this.icon, required this.accent, required this.tint});
  final String label, value, caption;
  final IconData icon;
  final Color accent, tint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final compact = constraints.maxWidth < 135;
    return Container(
      height: 154,
      clipBehavior: Clip.antiAlias,
      decoration: _submissionCardDecoration(),
      child: Column(children: [
        Expanded(child: Padding(
          padding: EdgeInsets.fromLTRB(compact ? 9 : 13, 10, compact ? 9 : 13, 7),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: accent, fontSize: compact ? 23 : 30, height: 1.1, fontWeight: FontWeight.w800))),
              Container(width: compact ? 29 : 35, height: compact ? 29 : 35, decoration: BoxDecoration(color: tint.withValues(alpha: .60), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: accent, size: compact ? 16 : 20)),
            ]),
            const SizedBox(height: 5),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: const Color(0xFF173D36), fontSize: compact ? 11 : 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
              decoration: BoxDecoration(color: tint.withValues(alpha: .55), borderRadius: BorderRadius.circular(9)),
              child: Row(children: [
                Container(width: 5, height: 5, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Expanded(child: Text(caption, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: const Color(0xFF173D36), fontSize: compact ? 9 : 10, fontWeight: FontWeight.w600))),
              ]),
            ),
          ]),
        )),
        Container(height: 5, color: accent),
      ]),
    );
  });
}

class _SubmissionNotice extends StatelessWidget {
  const _SubmissionNotice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFDDF8EB), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFDCEFE6))),
    child: Row(children: [
      const Icon(Icons.info_outline_rounded, color: Color(0xFF007D69), size: 20),
      const SizedBox(width: 9),
      Expanded(child: Text(text, style: const TextStyle(color: Color(0xFF173D36), fontSize: 12, height: 1.4))),
    ]),
  );
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.answer});
  final SubmissionAnswer answer;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: _submissionCardDecoration(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SelectableText(answer.questionText, style: const TextStyle(color: Color(0xFF173D36), fontSize: 15, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Wrap(spacing: 7, runSpacing: 7, children: [
        SoftBadge(label: answer.answerType, foreground: const Color(0xFF009E87), background: const Color(0xFFDDF8EB)),
        SoftBadge(label: 'Maximum ${_marks(answer.maxMarks)} marks', foreground: const Color(0xFF007D69)),
      ]),
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFF8FCFA), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFDCEFE6))),
        child: _StudentAnswer(answer: answer),
      ),
      const SizedBox(height: 10),
      _InfoRow(label: 'Marks obtained', value: answer.marksObtained == null ? 'Not graded' : '${_marks(answer.marksObtained!)} / ${_marks(answer.maxMarks)}'),
      if (answer.feedback.isNotEmpty) _InfoRow(label: 'Feedback', value: answer.feedback),
    ]),
  );
}

class _StudentAnswer extends StatelessWidget {
  const _StudentAnswer({required this.answer});
  final SubmissionAnswer answer;

  @override
  Widget build(BuildContext context) {
    switch (answer.answerType) {
      case 'TEXT':
        return SelectableText(answer.textAnswer.trim().isEmpty ? 'No text answer provided.' : answer.textAnswer);
      case 'FILE':
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Submitted file', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF173D36))),
          const SizedBox(height: 5),
          SelectableText(answer.fileKey.isEmpty ? 'No file submitted.' : answer.fileKey),
        ]);
      case 'MCQ':
        return Text(answer.selectedOption.isEmpty ? 'No option selected.' : 'Selected option: ${answer.selectedOption}');
      default:
        return const Text('Answer type is not supported by this screen.');
    }
  }
}

class _GradeInput {
  _GradeInput(this.answer)
      : marks = TextEditingController(
    text: answer.marksObtained?.toStringAsFixed(2) ?? '',
  ),
        feedback = TextEditingController(
          text: answer.feedback,
        );

  final SubmissionAnswer answer;
  final TextEditingController marks;
  final TextEditingController feedback;

  void dispose() {
    marks.dispose();
    feedback.dispose();
  }
}

class _GradeDialog extends ConsumerStatefulWidget {
  const _GradeDialog({required this.submission});

  final AssignmentSubmissionReview submission;

  @override
  ConsumerState<_GradeDialog> createState() => _GradeDialogState();
}

class _GradeDialogState extends ConsumerState<_GradeDialog> {
  final form = GlobalKey<FormState>();

  late final TextEditingController overallFeedback;
  late final List<_GradeInput> inputs;

  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();

    overallFeedback = TextEditingController(
      text: widget.submission.feedback,
    );

    inputs = widget.submission.answers
        .where(_manual)
        .map(_GradeInput.new)
        .toList();
  }

  @override
  void dispose() {
    overallFeedback.dispose();

    for (final input in inputs) {
      input.dispose();
    }

    super.dispose();
  }

  String? validateMarks(
      String? value,
      SubmissionAnswer answer,
      ) {
    final cents = _parseCents(value?.trim() ?? '');

    if (cents == null) {
      return 'Enter 0–999999.99 with at most 2 decimal places.';
    }

    if (cents > (answer.maxMarks * 100).round()) {
      return 'Maximum allowed: ${_marks(answer.maxMarks)}.';
    }

    return null;
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    if (!_canGrade(widget.submission)) return;

    final ids = inputs.map((i) => i.answer.uuid).toList();

    if (ids.any((id) => id.isEmpty) ||
        ids.toSet().length != ids.length) {
      setState(() {
        error = 'Could not prepare answers for grading. '
            'Reload the submission and try again.';
      });
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      final updated =
      await ref.read(assignmentRepositoryProvider).gradeSubmission(
        submissionUuid: widget.submission.uuid,
        feedback: overallFeedback.text.trim(),
        answers: inputs
            .map(
              (input) => <String, dynamic>{
            'answer_uuid': input.answer.uuid,
            'marks_obtained': _decimal(
              _parseCents(input.marks.text.trim())!,
            ),
            'feedback': input.feedback.text.trim(),
          },
        )
            .toList(),
      );

      if (mounted) Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not save grade. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AdminFormDialog(
      icon: Icons.fact_check_outlined,
      title: widget.submission.status == 'GRADED'
          ? 'Update grade'
          : 'Grade submission',
      subtitle: widget.submission.studentName,
      maxWidth: 700,
      onClose: saving
          ? null
          : () => Navigator.of(context).pop(),
      body: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.submission.assignmentTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter marks for every text and file answer. '
                  'MCQ marks remain automatic.',
            ),
            const SizedBox(height: 16),
            for (final input in inputs) ...[
              AdminCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SelectableText(
                      input.answer.questionText,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${input.answer.answerType} • '
                          'Maximum ${_marks(input.answer.maxMarks)} marks',
                    ),
                    const SizedBox(height: 12),
                    _StudentAnswer(answer: input.answer),
                    const SizedBox(height: 16),
                    FieldLabel(
                      label: 'Marks obtained',
                      required: true,
                      child: TextFormField(
                        controller: input.marks,
                        enabled: !saving,
                        keyboardType:
                        const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: adminFieldDecoration(
                          context,
                          hint: '0.00',
                        ),
                        validator: (v) =>
                            validateMarks(v, input.answer),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FieldLabel(
                      label: 'Answer feedback',
                      child: TextFormField(
                        controller: input.feedback,
                        enabled: !saving,
                        minLines: 2,
                        maxLines: 4,
                        decoration: adminFieldDecoration(
                          context,
                          hint: 'Optional feedback',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            FieldLabel(
              label: 'Overall feedback',
              child: TextFormField(
                controller: overallFeedback,
                enabled: !saving,
                minLines: 3,
                maxLines: 5,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Optional overall feedback',
                ),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              AdminErrorBanner(message: error!),
            ],
          ],
        ),
      ),
      actions: [
        AdminOutlineButton(
          label: 'Cancel',
          onPressed: saving
              ? null
              : () => Navigator.of(context).pop(),
        ),
        GradientButton(
          label: 'Save Grade',
          icon: Icons.check,
          loading: saving,
          onPressed: saving ? null : save,
        ),
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, this.value});
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 400;
      final labelText = Text(label, style: const TextStyle(color: Color(0xFF58786F), fontSize: 12, fontWeight: FontWeight.w600));
      final valueText = SelectableText(value?.trim().isNotEmpty == true ? value! : '—', style: const TextStyle(color: Color(0xFF173D36), fontSize: 12.5, fontWeight: FontWeight.w700));
      if (narrow) return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [labelText, const SizedBox(height: 3), valueText]);
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 2, child: labelText),
        const SizedBox(width: 12),
        Expanded(flex: 3, child: valueText),
      ]);
    }),
  );
}

bool _manual(SubmissionAnswer answer) =>
    ['TEXT', 'FILE'].contains(answer.answerType);

bool _canGrade(AssignmentSubmissionReview submission) =>
    ['SUBMITTED', 'GRADED'].contains(submission.status) &&
        submission.answers.any(_manual);

int? _parseCents(String text) {
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) return null;

  final parts = text.split('.');
  final whole = int.tryParse(parts[0]);

  if (whole == null || whole < 0 || whole > 999999) return null;

  final fraction = parts.length == 1
      ? 0
      : int.parse(parts[1].padRight(2, '0'));

  return whole * 100 + fraction;
}

String _decimal(int cents) =>
    '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

String _marks(double value) => value.toStringAsFixed(2);

String _date(DateTime? value) {
  if (value == null) return '—';

  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');

  return '${two(d.day)}/${two(d.month)}/${d.year} '
      '${two(d.hour)}:${two(d.minute)}';
}
