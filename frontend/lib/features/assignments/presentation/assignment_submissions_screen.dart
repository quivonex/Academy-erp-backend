import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/assignment_submission.dart';
import '../data/assignment_repository.dart';

class AssignmentSubmissionsScreen extends ConsumerStatefulWidget {
  const AssignmentSubmissionsScreen({
    super.key,
    required this.assignmentUuid,
  });

  final String assignmentUuid;

  @override
  ConsumerState<AssignmentSubmissionsScreen> createState() =>
      _AssignmentSubmissionsScreenState();
}

class _AssignmentSubmissionsScreenState
    extends ConsumerState<AssignmentSubmissionsScreen> {
  late Future<AssignmentSubmissionPage> result;
  String? statusFilter;
  int page = 1;
  int revision = 0;
  bool opening = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant AssignmentSubmissionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.assignmentUuid != widget.assignmentUuid) {
      revision++;
      opening = false;
      statusFilter = null;
      page = 1;
      reload();
    }
  }

  void reload() {
    result = ref.read(assignmentRepositoryProvider).submissions(
      assignmentUuid: widget.assignmentUuid,
      status: statusFilter,
      page: page,
    );
  }

  void refresh() {
    if (!opening) setState(reload);
  }

  void filter(String? value) {
    if (opening || value == statusFilter) return;

    setState(() {
      statusFilter = value;
      page = 1;
      reload();
    });
  }

  void changePage(int value) {
    if (opening || value < 1 || value == page) return;

    setState(() {
      page = value;
      reload();
    });
  }

  void back() {
    if (opening) return;

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/assignments/${widget.assignmentUuid}');
    }
  }

  Future<void> openSubmission(AssignmentSubmission submission,) async {
    if (opening || submission.uuid.isEmpty) return;

    final ticket = revision;
    final assignmentUuid = widget.assignmentUuid;

    setState(() => opening = true);

    try {
      await context.push(
        '/assignments/$assignmentUuid/submissions/${submission.uuid}',
      );

      if (mounted && ticket == revision) {
        setState(reload);
      }
    } catch (_) {
      if (mounted && ticket == revision) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open submission. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted && ticket == revision) {
        setState(() => opening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ColoredBox(
      color: const Color(0xFFF5FCF8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF008E79), Color(0xFF009E87), Color(0xFF32CBA9)],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: const Color(0xFF009E87).withValues(alpha: .10), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('EVALUATION HUB  •  SUBMISSION REVIEW',
                    style: TextStyle(color: Color(0xFFDDF8EB), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .8))),
                IconButton(
                  tooltip: 'Refresh submissions', onPressed: opening ? null : refresh,
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .16)),
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
                ),
              ]),
              const SizedBox(height: 8),
              const Text('Student Submissions',
                  softWrap: true, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22, height: 1.2)),
              const SizedBox(height: 6),
              Text('Review submitted work and open a submission to grade it.',
                  style: TextStyle(color: Colors.white.withValues(alpha: .9), fontSize: 12, height: 1.4)),
            ]),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              CountFilterPill(
                label: 'All',
                selected: statusFilter == null,
                onTap: () => filter(null),
              ),
              CountFilterPill(
                label: 'Submitted',
                selected: statusFilter == 'SUBMITTED',
                onTap: () => filter('SUBMITTED'),
              ),
              CountFilterPill(
                label: 'Graded',
                selected: statusFilter == 'GRADED',
                onTap: () => filter('GRADED'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: FutureBuilder<AssignmentSubmissionPage>(
              future: result,
              builder: (context, snapshot) {
                final state = adminFutureState(
                  snapshot,
                  noun: 'submissions',
                  onRetry: refresh,
                );

                final data = state == null ? snapshot.data : null;
                final rows =
                    data?.results ?? const <AssignmentSubmission>[];

                final submitted = rows
                    .where((s) => s.status == 'SUBMITTED')
                    .length;

                final graded =
                    rows
                        .where((s) => s.status == 'GRADED')
                        .length;

                return ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    LayoutBuilder(builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 780 ? 3 : constraints.maxWidth >= 340 ? 2 : 1;
                      const gap = 12.0;
                      final cardWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
                      return Wrap(spacing: gap, runSpacing: gap, children: [
                        SizedBox(width: cardWidth, child: _SubmissionStatCard(
                          label: statusFilter == null ? 'Total submissions' : 'Matching submissions',
                          value: data == null ? '…' : '${data.count}',
                          caption: statusFilter == null ? 'Submitted and graded' : 'Current status filter',
                          icon: Icons.assignment_turned_in_outlined,
                          accent: const Color(0xFF009E87), tint: const Color(0xFFDDF8EB),
                        )),
                        SizedBox(width: cardWidth, child: _SubmissionStatCard(
                          label: 'Submitted', value: data == null ? '…' : '$submitted',
                          caption: 'On this page', icon: Icons.pending_actions_outlined,
                          accent: const Color(0xFF9333EA), tint: const Color(0xFFF3E8FF),
                        )),
                        SizedBox(width: cardWidth, child: _SubmissionStatCard(
                          label: 'Graded', value: data == null ? '…' : '$graded',
                          caption: 'On this page', icon: Icons.fact_check_outlined,
                          accent: const Color(0xFF059669), tint: const Color(0xFFDCFCE7),
                        )),
                      ]);
                    }),
                    const SizedBox(height: 18),
                    if (state != null)
                      state
                    else
                      if (rows.isEmpty)
                        AdminStateMessage(
                          icon: Icons.inbox_outlined,
                          title: 'No submissions found',
                          message: page > 1
                              ? 'No records on this page. Use the pager '
                              'to go back or refresh the list.'
                              : statusFilter == null
                              ? 'Student work will appear here '
                              'after submission.'
                              : 'No work matches this status filter.',
                          actionLabel:
                          statusFilter != null && !opening
                              ? 'Show all'
                              : null,
                          onAction: statusFilter != null && !opening
                              ? () => filter(null)
                              : null,
                        )
                      else
                        for (final submission in rows)
                          AdminListRow(
                            title: submission.studentName,
                            icon: Icons.person_outline,
                            subtitle: submission.admissionNumber.isEmpty
                                ? 'Admission number unavailable'
                                : 'Admission: ${submission.admissionNumber}',
                            meta: [
                              MetaChip(
                                icon: Icons.event_outlined,
                                label:
                                'Submitted: ${_date(submission.submittedAt)}',
                              ),
                              if (submission.gradedAt != null)
                                MetaChip(
                                  icon: Icons.task_alt,
                                  label:
                                  'Graded: ${_date(submission.gradedAt)}',
                                ),
                              if (submission.totalMarksObtained != null)
                                MetaChip(
                                  icon: Icons.star_outline,
                                  label:
                                  '${submission.totalMarksObtained!
                                      .toStringAsFixed(2)} marks',
                                ),
                            ],
                            trailing: [
                              SoftBadge(
                                label: _statusLabel(submission.status),
                                background: submission.status == 'GRADED'
                                    ? colors.successBg
                                    : colors.warningBg,
                                foreground: submission.status == 'GRADED'
                                    ? colors.success
                                    : colors.warning,
                              ),
                            ],
                            onTap: opening || submission.uuid.isEmpty
                                ? null
                                : () => openSubmission(submission),
                          ),
                    if (state == null && data != null)
                      AdminPager(
                        page: page,
                        pageSize: 20,
                        total: data.count,
                        noun: 'submissions',
                        onPage: changePage,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String value) {
    switch (value) {
      case 'SUBMITTED':
        return 'Submitted';
      case 'GRADED':
        return 'Graded';
      default:
        return value.isEmpty ? 'Unknown' : value;
    }
  }

  String _date(DateTime? value) {
    if (value == null) return '—';

    final d = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');

    return '${two(d.day)}/${two(d.month)}/${d.year} '
        '${two(d.hour)}:${two(d.minute)}';
  }
}
// Scoped KPI design; other shared widgets remain unchanged.
class _SubmissionStatCard extends StatelessWidget {
  const _SubmissionStatCard({required this.label, required this.value, required this.caption,
    required this.icon, required this.accent, required this.tint});

  final String label, value, caption;
  final IconData icon;
  final Color accent, tint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final compact = constraints.maxWidth < 170;
    return Container(
      height: 164, clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCEFE6)),
        boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: .045), blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Padding(
          padding: EdgeInsets.fromLTRB(compact ? 10 : 14, 11, compact ? 10 : 14, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: accent, fontSize: compact ? 28 : 34, height: 1,
                      fontWeight: FontWeight.w800, letterSpacing: -.6))),
              const SizedBox(width: 5),
              Container(width: compact ? 36 : 40, height: compact ? 36 : 40,
                  decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: accent, size: compact ? 20 : 22)),
            ]),
            const SizedBox(height: 7),
            SizedBox(height: 35, child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: const Color(0xFF173D36), fontSize: compact ? 12 : 14,
                    fontWeight: FontWeight.w800, height: 1.2))),
            const SizedBox(height: 4),
            Container(width: double.infinity, constraints: const BoxConstraints(minHeight: 29),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(color: tint.withValues(alpha: .60), borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  Container(width: 6, height: 6, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(caption, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: const Color(0xFF173D36), fontSize: compact ? 10 : 11,
                          fontWeight: FontWeight.w600, height: 1.15))),
                ])),
          ]),
        )),
        Container(height: 5, color: accent),
      ]),
    );
  });
}
