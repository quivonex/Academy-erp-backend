import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../data/assignment.dart';
import '../data/assignment_question.dart';
import '../data/assignment_repository.dart';
import 'assignment_edit_screen.dart';

class AssignmentDetailScreen extends ConsumerStatefulWidget {
  const AssignmentDetailScreen({
    super.key,
    required this.assignmentUuid,
  });

  final String assignmentUuid;

  @override
  ConsumerState<AssignmentDetailScreen> createState() =>
      _AssignmentDetailScreenState();
}

class _Detail {
  const _Detail(this.assignment, this.questions);

  final Assignment assignment;
  final List<AssignmentQuestion> questions;

  int get totalCents => questions.fold(
    0,
        (sum, q) => sum + (q.marks * 100).round(),
  );

  bool get marksMatch =>
      totalCents == (assignment.maxMarks * 100).round();
}

class _AssignmentDetailScreenState
    extends ConsumerState<AssignmentDetailScreen> {
  late Future<_Detail> result;
  bool busy = false;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant AssignmentDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.assignmentUuid != widget.assignmentUuid) {
      revision++;
      busy = false;
      reload();
    }
  }

  Future<_Detail> fetch(String uuid) async {
    final repository = ref.read(assignmentRepositoryProvider);

    final values = await Future.wait<dynamic>([
      repository.detail(uuid),
      repository.questions(uuid),
    ]);

    return _Detail(
      values[0] as Assignment,
      values[1] as List<AssignmentQuestion>,
    );
  }

  void reload() => result = fetch(widget.assignmentUuid);

  void refresh() {
    if (!busy) setState(reload);
  }

  void back() {
    if (busy) return;

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/assignments');
    }
  }

  void notify(String message) {
    AppToast.info(message);
  }

  Future<void> editAssignment(_Detail data) async {
    if (busy) return;

    final ticket = revision;

    await run(
          () async {
        final updated = await showDialog<Assignment>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AssignmentEditScreen(
            assignment: data.assignment,
          ),
        );

        return mounted && ticket == revision && updated != null;
      },
      'Assignment updated successfully.',
    );
  }

  Future<void> deleteAssignment(_Detail data) async {
    if (busy) return;

    final ticket = revision;
    final uuid = data.assignment.uuid;
    final router = GoRouter.of(context);

    bool current() =>
        mounted && ticket == revision && widget.assignmentUuid == uuid;

    setState(() => busy = true);

    try {
      var resolved = false;

      void closeDialog(
          BuildContext dialogContext,
          bool value,
          ) {
        if (resolved) return;
        resolved = true;
        Navigator.of(dialogContext).pop(value);
      }

      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: Icon(
            Icons.delete_outline_rounded,
            size: 40,
            color: Theme.of(dialogContext).colorScheme.error,
          ),
          title: const Text('Delete assignment?'),
          content: Text(
            'Delete "${data.assignment.title}" '
                'and all its questions?\n\n'
                'This cannot be undone. Assignments with '
                'student submissions cannot be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                closeDialog(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () {
                closeDialog(dialogContext, true);
              },
              child: const Text('Delete Assignment'),
            ),
          ],
        ),
      );

      if (!current() || confirmed != true) return;

      await ref.read(assignmentRepositoryProvider).deleteAssignment(uuid);

      if (!current()) return;

      setState(() => busy = false);

      notify('Assignment deleted successfully.');
      router.go('/assignments');
    } on ApiException catch (error) {
      if (current()) {
        notify(error.message);
      }
    } catch (_) {
      if (current()) {
        notify(
          'Could not confirm deletion. '
              'Refresh the assignment list to check its status.',
        );
      }
    } finally {
      if (current()) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> run(
      Future<bool> Function() action,
      String message, {
        bool reloadAfter = true,
      }) async {
    if (busy) return;

    final ticket = revision;
    setState(() => busy = true);

    try {
      final changed = await action();

      if (!mounted || ticket != revision) return;

      if (changed) {
        if (reloadAfter) setState(reload);
        if (message.isNotEmpty) notify(message);
      }
    } on ApiException catch (e) {
      if (mounted && ticket == revision) {
        notify(e.message);
        setState(reload);
      }
    } catch (_) {
      if (mounted && ticket == revision) {
        notify('Could not complete this action. Please retry.');
        setState(reload);
      }
    } finally {
      if (mounted && ticket == revision) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> questionDialog(
      _Detail data, [
        AssignmentQuestion? question,
      ]) async {
    if (busy || data.assignment.isPublished) return;

    final lastSequence = data.questions.fold<int>(
      0,
          (value, q) => q.sequence > value ? q.sequence : value,
    );

    await run(
          () async {
        return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => _QuestionDialog(
            assignmentUuid: data.assignment.uuid,
            question: question,
            initialSequence: lastSequence < 2147483647
                ? lastSequence + 1
                : lastSequence,
          ),
        ) ==
            true;
      },
      question == null
          ? 'Question added successfully.'
          : 'Question updated successfully.',
    );
  }

  Future<void> deleteQuestion(
      _Detail data,
      AssignmentQuestion question,
      ) async {
    if (busy || data.assignment.isPublished) return;

    final ticket = revision;

    await run(
          () async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete Question?'),
            content: const Text(
              'This permanently removes the question. '
                  'This cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );

        if (!mounted || ticket != revision || confirmed != true) {
          return false;
        }

        await ref.read(assignmentRepositoryProvider).deleteQuestion(
          assignmentUuid: data.assignment.uuid,
          questionUuid: question.uuid,
        );

        return true;
      },
      'Question deleted successfully.',
    );
  }

  Future<void> togglePublish(_Detail data) async {
    if (busy) return;

    final a = data.assignment;

    if (!a.isPublished &&
        (!a.isActive || data.questions.isEmpty || !data.marksMatch)) {
      return;
    }

    final ticket = revision;

    await run(
          () async {
        if (a.isPublished) {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Unpublish assignment?'),
              content: const Text(
                'The assignment will return to draft. '
                    'Assignments with student submissions '
                    'cannot be unpublished.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Unpublish'),
                ),
              ],
            ),
          );

          if (!mounted || ticket != revision || confirmed != true) {
            return false;
          }
        }

        final repository = ref.read(assignmentRepositoryProvider);

        final updated = a.isPublished
            ? await repository.unpublish(a.uuid)
            : await repository.publish(a.uuid);

        if (mounted && ticket == revision) {
          setState(() {
            result = Future.value(
              _Detail(updated, data.questions),
            );
          });
        }

        return true;
      },
      a.isPublished
          ? 'Assignment unpublished successfully.'
          : 'Assignment published successfully.',
      reloadAfter: false,
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      colorScheme:
      ColorScheme.fromSeed(seedColor: _AssignmentDetailPalette.teal),
      textTheme: Theme.of(context).textTheme.apply(
        bodyColor: _AssignmentDetailPalette.navy,
        displayColor: _AssignmentDetailPalette.navy,
      ),
    ),
    child: PopScope(
      canPop: !busy,
      child: Container(
        color: _AssignmentDetailPalette.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 26),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: FutureBuilder<_Detail>(
                  future: result,
                  builder: (context, snapshot) {
                    final state = adminFutureState(
                      snapshot,
                      noun: 'assignment',
                      onRetry: refresh,
                    );

                    if (state != null) return state;

                    final data = snapshot.data!;
                    final a = data.assignment;

                    final canPublish = a.isPublished ||
                        (a.isActive &&
                            data.questions.isNotEmpty &&
                            data.marksMatch);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Compact Green Hero Card
                        Container(
                          clipBehavior: Clip.antiAlias,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _AssignmentDetailPalette.darkTeal,
                                _AssignmentDetailPalette.teal,
                                _AssignmentDetailPalette.aqua,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: _AssignmentDetailPalette.teal
                                    .withValues(alpha: 0.18),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                right: -70,
                                top: -85,
                                child: Container(
                                  width: 190,
                                  height: 190,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                          BorderRadius.circular(20),
                                        ),
                                        child: const Text(
                                          'ASSIGNMENT DETAILS',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.9,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Material(
                                        color:
                                        Colors.white.withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(9),
                                        child: InkWell(
                                          onTap: busy ? null : refresh,
                                          borderRadius:
                                          BorderRadius.circular(9),
                                          child: const Padding(
                                            padding: EdgeInsets.all(5),
                                            child: Icon(
                                              Icons.refresh_rounded,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                          BorderRadius.circular(13),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.32),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.assignment_outlined,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              a.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 18,
                                                height: 1.15,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              a.courseName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFFE1FAF8),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      ActiveBadge(
                                        active: a.isPublished,
                                        activeLabel: 'Published',
                                        inactiveLabel: 'Draft',
                                      ),
                                      ActiveBadge(active: a.isActive),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            AdminOutlineButton(
                              label: 'Edit Assignment',
                              icon: Icons.edit_outlined,
                              onPressed:
                              busy ? null : () => editAssignment(data),
                            ),
                            AdminOutlineButton(
                              label: 'Delete Assignment',
                              icon: Icons.delete_outline_rounded,
                              danger: true,
                              onPressed:
                              busy ? null : () => deleteAssignment(data),
                            ),
                            if (!a.isPublished)
                              GradientButton(
                                label: 'Add Question',
                                icon: Icons.add,
                                onPressed:
                                busy ? null : () => questionDialog(data),
                              ),
                            AdminOutlineButton(
                              label: a.isPublished ? 'Unpublish' : 'Publish',
                              icon: a.isPublished
                                  ? Icons.visibility_off_outlined
                                  : Icons.publish_outlined,
                              onPressed: busy || !canPublish
                                  ? null
                                  : () => togglePublish(data),
                            ),
                            AdminOutlineButton(
                              label: 'View Submissions',
                              icon: Icons.fact_check_outlined,
                              onPressed: busy
                                  ? null
                                  : () => run(
                                    () async {
                                  await context.push(
                                    '/assignments/${a.uuid}/submissions',
                                  );
                                  return true;
                                },
                                '',
                              ),
                            ),
                          ],
                        ),
                        if (busy) ...[
                          const SizedBox(height: 12),
                          const LinearProgressIndicator(
                            color: _AssignmentDetailPalette.teal,
                            backgroundColor: _AssignmentDetailPalette.mint,
                          ),
                        ],
                        const SizedBox(height: 14),
                        LayoutBuilder(builder: (context, constraints) {
                          const gap = 10.0;
                          final columns = constraints.maxWidth < 290
                              ? 1
                              : constraints.maxWidth < 520
                              ? 2
                              : 3;
                          final width =
                              (constraints.maxWidth - gap * (columns - 1)) /
                                  columns;
                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              _AssignmentSummaryCard(
                                label: 'Questions',
                                value: '${data.questions.length}',
                                caption: 'Assignment questions',
                                icon: Icons.quiz_outlined,
                                accent: const Color(0xFF009E87),
                                tint: const Color(0xFFDDF8EB),
                                width: width,
                              ),
                              _AssignmentSummaryCard(
                                label: 'Maximum marks',
                                value: _marks(a.maxMarks),
                                caption: 'Total allowed marks',
                                icon: Icons.workspace_premium_outlined,
                                accent: const Color(0xFF059669),
                                tint: const Color(0xFFDCFCE7),
                                width: width,
                              ),
                              _AssignmentSummaryCard(
                                label: 'Question marks',
                                value: _marks(data.totalCents / 100),
                                caption: data.marksMatch
                                    ? 'Marks matched'
                                    : 'Marks need review',
                                icon: Icons.fact_check_outlined,
                                accent: const Color(0xFF9333EA),
                                tint: const Color(0xFFF3E8FF),
                                width: width,
                              ),
                            ],
                          );
                        }),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: _AssignmentDetailPalette.card,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _AssignmentDetailPalette.mint,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.info_outline_rounded,
                                    color: _AssignmentDetailPalette.teal,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'Assignment Information',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: _AssignmentDetailPalette.navy,
                                    ),
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 8),
                              const Divider(
                                height: 1,
                                color: _AssignmentDetailPalette.border,
                              ),
                              const SizedBox(height: 4),
                              _InfoRow(
                                label: 'Course',
                                value: a.courseName,
                              ),
                              _InfoRow(
                                label: 'Subject',
                                value: a.subjectName,
                              ),
                              _InfoRow(
                                label: 'Chapter',
                                value: a.chapterTitle,
                              ),
                              _InfoRow(
                                label: 'Lesson',
                                value: a.lessonTitle,
                              ),
                              _InfoRow(
                                label: 'Maximum marks',
                                value: _marks(a.maxMarks),
                              ),
                              _InfoRow(
                                label: 'Question marks',
                                value: _marks(data.totalCents / 100),
                              ),
                              _InfoRow(
                                label: 'Due date',
                                value: _date(a.dueAt),
                              ),
                              _InfoRow(
                                label: 'Late Submissions',
                                value: a.allowLateSubmission
                                    ? 'Allowed'
                                    : 'Not allowed',
                              ),
                              _InfoRow(
                                label: 'Created by',
                                value: a.createdByName,
                              ),
                              _InfoRow(
                                label: 'Description',
                                value: a.description,
                              ),
                              _InfoRow(
                                label: 'Instructions',
                                value: a.instructions,
                                isLast: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (!a.isPublished && !a.isActive) ...[
                          const AdminErrorBanner(
                            message:
                            'Inactive assignments cannot be published.',
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (!a.isPublished && data.questions.isEmpty) ...[
                          const AdminErrorBanner(
                            message:
                            'Add at least one question before publishing.',
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (!data.marksMatch) ...[
                          AdminErrorBanner(
                            message:
                            'Question marks total ${_marks(data.totalCents / 100)}; '
                                'assignment maximum is ${_marks(a.maxMarks)}. '
                                'These must match before publishing.',
                          ),
                          const SizedBox(height: 8),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: _AssignmentDetailPalette.mint,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _AssignmentDetailPalette.border,
                            ),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.lightbulb_outline_rounded,
                                size: 18,
                                color: _AssignmentDetailPalette.darkTeal,
                              ),
                              SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  'Questions can be changed while the assignment is a draft. '
                                      'The server blocks changes after any student submission.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: _AssignmentDetailPalette.darkTeal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(children: [
                          const Icon(
                            Icons.quiz_outlined,
                            color: _AssignmentDetailPalette.teal,
                            size: 21,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Questions (${data.questions.length})',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: _AssignmentDetailPalette.navy,
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        if (data.questions.isEmpty)
                          AdminStateMessage(
                            icon: Icons.quiz_outlined,
                            title: 'No questions yet',
                            message:
                            'Add text, file or MCQ questions to this assignment.',
                            actionLabel: !a.isPublished && !busy
                                ? 'Add Question'
                                : null,
                            onAction: !a.isPublished && !busy
                                ? () => questionDialog(data)
                                : null,
                          ),
                        for (final q in data.questions) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: _AssignmentDetailPalette.card,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SelectableText(
                                  '${q.sequence}. ${q.questionText}',
                                  style: const TextStyle(
                                    color: _AssignmentDetailPalette.navy,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    SoftBadge(label: q.answerType),
                                    SoftBadge(
                                      label: '${_marks(q.marks)} marks',
                                    ),
                                    SoftBadge(
                                      label: q.isRequired
                                          ? 'Required'
                                          : 'Optional',
                                    ),
                                  ],
                                ),
                                if (q.answerType == 'MCQ') ...[
                                  const SizedBox(height: 10),
                                  SelectableText(
                                    'A. ${q.optionA}\n'
                                        'B. ${q.optionB}\n'
                                        'C. ${q.optionC}\n'
                                        'D. ${q.optionD}',
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Correct option: ${q.correctOption}',
                                  ),
                                ],
                                if (q.answerType == 'TEXT' &&
                                    q.answerText.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  SelectableText(
                                    'Expected answer: ${q.answerText}',
                                  ),
                                ],
                                if (!a.isPublished) ...[
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 8,
                                    children: [
                                      AdminOutlineButton(
                                        label: 'Edit',
                                        icon: Icons.edit_outlined,
                                        onPressed: busy
                                            ? null
                                            : () => questionDialog(data, q),
                                      ),
                                      AdminOutlineButton(
                                        label: 'Delete',
                                        icon: Icons.delete_outline,
                                        danger: true,
                                        onPressed: busy
                                            ? null
                                            : () => deleteQuestion(data, q),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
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
    ),
  );
}

class _QuestionDialog extends ConsumerStatefulWidget {
  const _QuestionDialog({
    required this.assignmentUuid,
    this.question,
    this.initialSequence = 1,
  });

  final String assignmentUuid;
  final AssignmentQuestion? question;
  final int initialSequence;

  @override
  ConsumerState<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends ConsumerState<_QuestionDialog> {
  final form = GlobalKey<FormState>();

  late final TextEditingController questionText;
  late final TextEditingController marks;
  late final TextEditingController sequence;
  late final TextEditingController answerText;
  late final List<TextEditingController> options;

  late String answerType;
  String? correctOption;
  late bool isRequired;

  bool saving = false;
  String? error;

  static const types = ['TEXT', 'FILE', 'MCQ'];
  static const keys = ['A', 'B', 'C', 'D'];

  @override
  void initState() {
    super.initState();

    final q = widget.question;

    questionText = TextEditingController(
      text: q?.questionText ?? '',
    );

    marks = TextEditingController(
      text: q == null ? '1.00' : q.marks.toStringAsFixed(2),
    );

    sequence = TextEditingController(
      text: '${q?.sequence ?? widget.initialSequence}',
    );

    answerText = TextEditingController(
      text: q?.answerText ?? '',
    );

    options = [
      q?.optionA,
      q?.optionB,
      q?.optionC,
      q?.optionD,
    ].map((text) => TextEditingController(text: text ?? '')).toList();

    answerType = q?.answerType.toUpperCase() ?? 'TEXT';

    final correct = q?.correctOption.trim().toUpperCase() ?? '';
    correctOption = correct.isEmpty ? null : correct;

    isRequired = q?.isRequired ?? true;
  }

  @override
  void dispose() {
    for (final c in [
      questionText,
      marks,
      sequence,
      answerText,
      ...options,
    ]) {
      c.dispose();
    }

    super.dispose();
  }

  String? marksError(String? value) {
    final text = value?.trim() ?? '';
    final number = double.tryParse(text);

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
        number == null ||
        !number.isFinite ||
        number < 0 ||
        number > 999999.99) {
      return 'Use 0–999999.99 with at most 2 decimal places.';
    }

    return null;
  }

  String? sequenceError(String? value) {
    final text = value?.trim() ?? '';
    final number = int.tryParse(text);

    if (!RegExp(r'^\d+$').hasMatch(text) ||
        number == null ||
        number < 0 ||
        number > 2147483647) {
      return 'Enter a whole number from 0 to 2147483647.';
    }

    return null;
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;

    setState(() {
      saving = true;
      error = null;
    });

    try {
      final repo = ref.read(assignmentRepositoryProvider);
      final q = widget.question;
      final mcq = answerType == 'MCQ';

      if (q == null) {
        await repo.createQuestion(
          assignmentUuid: widget.assignmentUuid,
          questionText: questionText.text.trim(),
          answerType: answerType,
          marks: double.parse(marks.text.trim()),
          sequence: int.parse(sequence.text.trim()),
          isRequired: isRequired,
          answerText: answerType == 'TEXT' ? answerText.text.trim() : '',
          optionA: mcq ? options[0].text.trim() : '',
          optionB: mcq ? options[1].text.trim() : '',
          optionC: mcq ? options[2].text.trim() : '',
          optionD: mcq ? options[3].text.trim() : '',
          correctOption: mcq ? correctOption! : '',
        );
      } else {
        await repo.updateQuestion(
          assignmentUuid: widget.assignmentUuid,
          questionUuid: q.uuid,
          questionText: questionText.text.trim(),
          answerType: answerType,
          marks: double.parse(marks.text.trim()),
          sequence: int.parse(sequence.text.trim()),
          isRequired: isRequired,
          answerText: answerType == 'TEXT' ? answerText.text.trim() : '',
          optionA: mcq ? options[0].text.trim() : '',
          optionB: mcq ? options[1].text.trim() : '',
          optionC: mcq ? options[2].text.trim() : '',
          optionD: mcq ? options[3].text.trim() : '',
          correctOption: mcq ? correctOption! : '',
        );
      }

      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not save question. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget textField(
      String label,
      TextEditingController controller, {
        bool required = false,
        int lines = 1,
      }) =>
      FieldLabel(
        label: label,
        required: required,
        child: TextFormField(
          controller: controller,
          enabled: !saving,
          minLines: lines,
          maxLines: lines + 2,
          decoration: adminFieldDecoration(context),
          validator: (v) =>
          required && (v == null || v.trim().isEmpty)
              ? '$label is required.'
              : null,
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AdminFormDialog(
      icon: Icons.quiz_outlined,
      title: widget.question == null ? 'Add question' : 'Edit question',
      subtitle: 'Choose the answer type, marks and sequence.',
      onClose: saving ? null : () => Navigator.of(context).pop(),
      body: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            textField(
              'Question',
              questionText,
              required: true,
              lines: 3,
            ),
            const SizedBox(height: 16),
            FieldLabel(
              label: 'Answer type',
              required: true,
              child: DropdownButtonFormField<String>(
                value: answerType,
                decoration: adminFieldDecoration(context),
                items: [
                  for (final type in types)
                    DropdownMenuItem(
                      value: type,
                      child: Text(type),
                    ),
                  if (!types.contains(answerType))
                    DropdownMenuItem(
                      value: answerType,
                      child: Text(answerType),
                    ),
                ],
                validator: (v) =>
                types.contains(v) ? null : 'Choose TEXT, FILE or MCQ.',
                onChanged: saving
                    ? null
                    : (v) {
                  if (v != null) {
                    setState(() {
                      answerType = v;
                      error = null;
                    });
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            FormRow(
              left: FieldLabel(
                label: 'Marks',
                required: true,
                child: TextFormField(
                  controller: marks,
                  enabled: !saving,
                  validator: marksError,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: adminFieldDecoration(
                    context,
                    hint: '1.00',
                  ),
                ),
              ),
              right: FieldLabel(
                label: 'Sequence',
                required: true,
                child: TextFormField(
                  controller: sequence,
                  enabled: !saving,
                  validator: sequenceError,
                  keyboardType: TextInputType.number,
                  decoration: adminFieldDecoration(
                    context,
                    hint: '1',
                  ),
                ),
              ),
            ),
            if (answerType == 'TEXT') ...[
              const SizedBox(height: 16),
              textField(
                'Expected answer',
                answerText,
                lines: 3,
              ),
            ],
            if (answerType == 'FILE') ...[
              const SizedBox(height: 16),
              const Text(
                'Students will upload a file as their answer.',
              ),
            ],
            if (answerType == 'MCQ') ...[
              for (var i = 0; i < options.length; i++) ...[
                const SizedBox(height: 16),
                textField(
                  'Option ${keys[i]}',
                  options[i],
                  required: true,
                ),
              ],
              const SizedBox(height: 16),
              FieldLabel(
                label: 'Correct option',
                required: true,
                child: DropdownButtonFormField<String>(
                  value: correctOption,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'Choose A, B, C or D',
                  ),
                  items: [
                    for (final key in keys)
                      DropdownMenuItem(
                        value: key,
                        child: Text(key),
                      ),
                    if (correctOption != null &&
                        !keys.contains(correctOption))
                      DropdownMenuItem(
                        value: correctOption,
                        child: Text(correctOption!),
                      ),
                  ],
                  validator: (v) =>
                  keys.contains(v) ? null : 'Choose A, B, C or D.',
                  onChanged: saving
                      ? null
                      : (v) {
                    setState(() => correctOption = v);
                  },
                ),
              ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Required question'),
              value: isRequired,
              onChanged: saving ? null : (v) => setState(() => isRequired = v),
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
          onPressed: saving ? null : () => Navigator.of(context).pop(),
        ),
        GradientButton(
          label: 'Save Question',
          icon: Icons.check,
          loading: saving,
          onPressed: saving ? null : save,
        ),
      ],
    ),
  );
}

// Side-by-side label & value row (eka samore ek)
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    this.value,
    this.isLast = false,
  });

  final String label;
  final String? value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final displayValue =
    value?.trim().isNotEmpty == true ? value!.trim() : '—';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
          bottom: BorderSide(color: _AssignmentDetailPalette.border),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _AssignmentDetailPalette.muted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: SelectableText(
              displayValue,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: _AssignmentDetailPalette.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignmentDetailPalette {
  static const navy = Color(0xFF173D36);
  static const teal = Color(0xFF009E87);
  static const darkTeal = Color(0xFF007D69);
  static const aqua = Color(0xFF25C4A4);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const border = Color(0xFFCDEBDF);
  static const muted = Color(0xFF58786F);

  static BoxDecoration get card => BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Colors.white, Color(0xFFF4FBF7)],
    ),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: darkTeal.withValues(alpha: 0.055),
        blurRadius: 16,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

class _AssignmentSummaryCard extends StatelessWidget {
  const _AssignmentSummaryCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.width,
  });
  final String label, value, caption;
  final IconData icon;
  final Color accent, tint;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Container(
      height: 152,
      clipBehavior: Clip.antiAlias,
      decoration: _AssignmentDetailPalette.card,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, color: accent, size: 18),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: _AssignmentDetailPalette.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Row(children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.2,
                        color: _AssignmentDetailPalette.muted,
                      ),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
        Container(height: 5, color: accent),
      ]),
    ),
  );
}

String _marks(double value) => value.toStringAsFixed(2);

String _two(int n) => n.toString().padLeft(2, '0');

String _date(DateTime? value) {
  if (value == null) return 'No deadline';
  final d = value.toLocal();
  final period = d.hour >= 12 ? 'PM' : 'AM';
  final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${_two(d.day)}/${_two(d.month)}/${d.year} '
      '${_two(hour12)}:${_two(d.minute)} $period';
}
