import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';

import '../../courses/data/course_repository.dart';
import '../../subjects/data/subject_repository.dart';
import '../../subjects/data/chapter_repository.dart';
import '../../subjects/data/lesson_repository.dart';

import '../data/assignment.dart';
import '../data/assignment_repository.dart';

class AssignmentsListScreen extends ConsumerStatefulWidget {
  const AssignmentsListScreen({super.key});

  @override
  ConsumerState<AssignmentsListScreen> createState() =>
      _AssignmentsListScreenState();
}

class _AssignmentsListScreenState
    extends ConsumerState<AssignmentsListScreen> {
  final searchController = TextEditingController();
  late Future<AssignmentPage> result;
  String search = '';
  int page = 1;
  bool creating = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    result = ref.read(assignmentRepositoryProvider).list(
      search: search,
      page: page,
    );
  }

  void refresh() {
    setState(reload);
  }

  void applySearch() {
    setState(() {
      search = searchController.text.trim();
      page = 1;
      reload();
    });
  }

  void changePage(int value) {
    setState(() {
      page = value;
      reload();
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreate() async {
    if (creating) return;
    setState(() => creating = true);

    try {
      final created = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _CreateAssignmentDialog(),
      );

      if (created == true && mounted) {
        setState(() {
          searchController.clear();
          search = '';
          page = 1;
          reload();
        });

        AppToast.success('Assignment created as a draft.');
      }
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  Future<void> _openImport() async {
    await context.push('/assignments/import-pdf');
    if (mounted) refresh();
  }

  String _marks(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _AssignmentTheme.background,
      child: FutureBuilder<AssignmentPage>(
        future: result,
        builder: (context, snapshot) {
          final state = adminFutureState(
            snapshot,
            noun: 'assignments',
            onRetry: refresh,
          );
          final data = state == null ? snapshot.data : null;
          final rows = data?.results ?? const <Assignment>[];
          final now = DateTime.now();
          final published = rows.where((a) => a.isPublished).length;
          final accepting = rows.where((a) =>
          a.isActive &&
              a.isPublished &&
              (a.dueAt == null || a.dueAt!.isAfter(now) || a.allowLateSubmission)).length;
          final dueSoon = rows.where((a) {
            final due = a.dueAt;
            return a.isActive &&
                a.isPublished &&
                due != null &&
                !due.isBefore(now) &&
                !due.isAfter(now.add(const Duration(days: 7)));
          }).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 22),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. HERO CARD
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _AssignmentTheme.darkTeal,
                                _AssignmentTheme.primary,
                                _AssignmentTheme.aqua,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: _AssignmentTheme.primary
                                    .withValues(alpha: 0.17),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Assignments',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Create and manage student assignments',
                                          style: TextStyle(
                                              color: Color(0xFFE2FAF8),
                                              fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: refresh,
                                    tooltip: 'Refresh',
                                    icon: const Icon(Icons.refresh_rounded,
                                        color: Colors.white),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 11, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: Colors.white
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.20)),
                                    ),
                                    child: Text(
                                      '${data != null ? data.count.toString() : '…'} total',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12),
                                    ),
                                  ),
                                  const Spacer(),
                                  OutlinedButton.icon(
                                    onPressed: creating ? null : _openImport,
                                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                                    label: const Text('Import'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(color: Colors.white54),
                                      backgroundColor: Colors.white.withValues(alpha: 0.10),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.icon(
                                    onPressed: creating ? null : _openCreate,
                                    icon: const Icon(Icons.add_rounded, size: 17),
                                    label: const Text('Create'),
                                    style: FilledButton.styleFrom(
                                      foregroundColor: _AssignmentTheme.darkTeal,
                                      backgroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 2. KPI GRID
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final columns = width < 1000 ? 2 : 4;
                          const gap = 10.0;
                          final cardWidth = (width - gap * (columns - 1)) / columns - 0.1;

                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              SizedBox(
                                width: cardWidth,
                                child: _AssignmentStatCard(
                                  label: search.isEmpty ? 'Total Assignments' : 'Matching Assignments',
                                  value: data == null ? '…' : '${data.count}',
                                  caption: 'All academy records',
                                  icon: Icons.assignment_outlined,
                                  color: _AssignmentTheme.primary,
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _AssignmentStatCard(
                                  label: 'Published',
                                  value: data == null ? '…' : '$published',
                                  caption: data == null ? 'On this page' : '${rows.length - published} drafts on page',
                                  icon: Icons.public_rounded,
                                  color: const Color(0xFF059669),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _AssignmentStatCard(
                                  label: 'Accepting Submissions',
                                  value: data == null ? '…' : '$accepting',
                                  caption: 'On this page',
                                  icon: Icons.inbox_outlined,
                                  color: const Color(0xFF9333EA),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _AssignmentStatCard(
                                  label: 'Due in 7 Days',
                                  value: data == null ? '…' : '$dueSoon',
                                  caption: 'On this page',
                                  icon: Icons.alarm_rounded,
                                  color: const Color(0xFFD97706),
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 12),

                      // 3. SEARCH BAR
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: const Color(0xFFCFEADF)),
                          boxShadow: [
                            BoxShadow(
                                color: _AssignmentTheme.primary.withValues(alpha: .04),
                                blurRadius: 12,
                                offset: const Offset(0, 3))
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded, size: 20, color: _AssignmentTheme.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: searchController,
                                onSubmitted: (_) => applySearch(),
                                style: const TextStyle(fontSize: 13, color: _AssignmentTheme.navy),
                                decoration: const InputDecoration(
                                  hintText: 'Search assignments...',
                                  hintStyle: TextStyle(color: _AssignmentTheme.muted, fontSize: 12),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                            ListenableBuilder(
                              listenable: searchController,
                              builder: (context, _) => searchController.text.isEmpty
                                  ? const SizedBox.shrink()
                                  : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  searchController.clear();
                                  applySearch();
                                },
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.close_rounded, size: 17, color: _AssignmentTheme.muted),
                              ),
                            ),
                            const SizedBox(width: 4),
                            FilledButton(
                              onPressed: applySearch,
                              style: FilledButton.styleFrom(
                                backgroundColor: _AssignmentTheme.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                              ),
                              child: const Text('Search', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // 4. LIST HEADER
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Assignment Records',
                              style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800,
                                color: _AssignmentTheme.navy,
                              ),
                            ),
                          ),
                          if (data != null) _AssignmentCount('${data.count} records'),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 5. LIST
                      if (state != null)
                        state
                      else if (rows.isEmpty)
                        _AssignmentEmpty(
                          hasSearch: search.isNotEmpty,
                          onCreate: creating ? null : _openCreate,
                          onClear: () {
                            searchController.clear();
                            applySearch();
                          },
                        )
                      else ...[
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = constraints.maxWidth < 700 ? 1 : 2;
                              const gap = 12.0;
                              final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  for (final assignment in rows)
                                    SizedBox(
                                      width: width,
                                      child: _AssignmentRecord(
                                        title: assignment.title,
                                        description: assignment.description,
                                        course: assignment.courseName,
                                        marks: '${_marks(assignment.maxMarks)} marks',
                                        due: 'Due ${_formatDateTime(assignment.dueAt)}',
                                        published: assignment.isPublished,
                                        lateAllowed: assignment.allowLateSubmission,
                                        onTap: () async {
                                          await context.push('/assignments/${assignment.uuid}');
                                          if (mounted) refresh();
                                        },
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          AdminPager(
                            page: page,
                            pageSize: 20,
                            total: data!.count,
                            noun: 'assignments',
                            onPage: changePage,
                          ),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AssignmentTheme {
  static const primary = Color(0xFF009E87);
  static const aqua = Color(0xFF25C4A4);
  static const darkTeal = Color(0xFF007D69);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const navy = Color(0xFF173D36);
  static const muted = Color(0xFF58786F);
  static const border = Color(0xFFCFEADF);
}

class _AssignmentStatCard extends StatelessWidget {
  const _AssignmentStatCard({
    required this.label, required this.value, required this.caption,
    required this.icon, required this.color,
  });

  final String label, value, caption;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final key = label.toLowerCase();
    Color accent = const Color(0xFF009E87);
    Color tint = const Color(0xFFDDF8EB);
    if (key.startsWith('published')) {
      accent = const Color(0xFF059669);
      tint = const Color(0xFFDCFCE7);
    }
    if (key.startsWith('accepting')) {
      accent = const Color(0xFF9333EA);
      tint = const Color(0xFFF3E8FF);
    }
    if (key.startsWith('due')) {
      accent = const Color(0xFFD97706);
      tint = const Color(0xFFFFF3DB);
    }

    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 170;

      return Container(
        height: 145,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _AssignmentTheme.border),
          boxShadow: [
            BoxShadow(
              color: _AssignmentTheme.darkTeal.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 10 : 15,
                  10,
                  compact ? 10 : 15,
                  8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 40,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: compact ? 27 : 31,
                                fontWeight: FontWeight.w800,
                                height: 1,
                                letterSpacing: -0.8,
                                color: accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            width: compact ? 36 : 40,
                            height: compact ? 36 : 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: tint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              icon,
                              color: accent,
                              size: compact ? 20 : 23,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      height: 36,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _AssignmentTheme.navy,
                            fontSize: compact ? 13 : 14,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      constraints: const BoxConstraints(minHeight: 29),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: compact ? 10 : 11,
                                height: 1.15,
                                color: _AssignmentTheme.navy,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              height: 5,
              color: accent,
            ),
          ],
        ),
      );
    });
  }
}

class _AssignmentCount extends StatelessWidget {
  const _AssignmentCount(this.value);
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: _AssignmentTheme.mint,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(value, style: const TextStyle(
        color: _AssignmentTheme.darkTeal,
        fontSize: 11, fontWeight: FontWeight.w700)),
  );
}

class _AssignmentEmpty extends StatelessWidget {
  const _AssignmentEmpty({
    required this.hasSearch,
    required this.onCreate,
    required this.onClear,
  });
  final bool hasSearch;
  final VoidCallback? onCreate;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _AssignmentTheme.border),
    ),
    child: Column(
      children: [
        Container(
          width: 74, height: 74,
          decoration: const BoxDecoration(
              color: _AssignmentTheme.mint, shape: BoxShape.circle),
          child: const Icon(Icons.assignment_outlined,
              size: 33, color: _AssignmentTheme.primary),
        ),
        const SizedBox(height: 15),
        Text(hasSearch ? 'No matching assignments' : 'No assignments yet',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800,
                color: _AssignmentTheme.navy)),
        const SizedBox(height: 8),
        Text(hasSearch
            ? 'Try another search to find an assignment.'
            : 'Create an assignment or import one from a PDF.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, height: 1.5,
                color: _AssignmentTheme.muted)),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: hasSearch ? onClear : onCreate,
          icon: Icon(hasSearch ? Icons.refresh_rounded : Icons.add_rounded),
          label: Text(hasSearch ? 'Clear Search' : 'Create Assignment'),
          style: FilledButton.styleFrom(
            backgroundColor: _AssignmentTheme.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    ),
  );
}

class _AssignmentRecord extends StatelessWidget {
  const _AssignmentRecord({
    required this.title,
    required this.description,
    required this.course,
    required this.marks,
    required this.due,
    required this.published,
    required this.lateAllowed,
    required this.onTap,
  });
  final String title;
  final String description;
  final String course;
  final String marks;
  final String due;
  final bool published;
  final bool lateAllowed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _AssignmentTheme.border),
            boxShadow: [
              BoxShadow(
                color: _AssignmentTheme.darkTeal.withValues(alpha: 0.055),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TOP SECTION
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _AssignmentTheme.primary,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      published ? Icons.assignment_turned_in_outlined : Icons.assignment_outlined,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            height: 1.3,
                            color: _AssignmentTheme.navy,
                          ),
                        ),
                        if (description.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            description,
                            maxLines: 2,
                            softWrap: true,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              height: 1.3,
                              color: _AssignmentTheme.muted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2FBF6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            course,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _AssignmentTheme.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: published
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFF2FBF6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: published
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF58786F),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              published ? 'Published' : 'Draft',
                              style: textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: published
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF58786F),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // BOTTOM INFORMATION STRIP
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _AssignmentTheme.mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 7,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_outline_rounded,
                                  size: 14, color: _AssignmentTheme.muted),
                              const SizedBox(width: 5),
                              Text(
                                marks,
                                style: textTheme.labelMedium?.copyWith(
                                  fontSize: 11,
                                  color: _AssignmentTheme.navy,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.event_outlined,
                                  size: 14, color: _AssignmentTheme.muted),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  due,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelMedium?.copyWith(
                                    fontSize: 11,
                                    color: _AssignmentTheme.navy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (lateAllowed)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.history_rounded,
                                    size: 14, color: _AssignmentTheme.muted),
                                const SizedBox(width: 5),
                                Text(
                                  'Late allowed',
                                  style: textTheme.labelMedium?.copyWith(
                                    fontSize: 11,
                                    color: _AssignmentTheme.navy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: Color(0xFF7C999B),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Choice {
  const _Choice(this.uuid, this.label);

  final String uuid;
  final String label;
}

class _ChoicePage {
  const _ChoicePage(this.count, this.rows);

  final int count;
  final List<_Choice> rows;
}

class _CreateAssignmentDialog extends ConsumerStatefulWidget {
  const _CreateAssignmentDialog();

  @override
  ConsumerState<_CreateAssignmentDialog> createState() =>
      _CreateAssignmentDialogState();
}

class _CreateAssignmentDialogState
    extends ConsumerState<_CreateAssignmentDialog> {
  static const levels = [
    'course',
    'subject',
    'chapter',
    'lesson',
  ];

  static const labels = {
    'course': 'Course',
    'subject': 'Subject',
    'chapter': 'Chapter',
    'lesson': 'Lesson',
  };

  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final description = TextEditingController();
  final instructions = TextEditingController();
  final maxMarks = TextEditingController(text: '0');

  final choices = <String, List<_Choice>>{
    for (final k in levels) k: [],
  };

  final selected = <String, String?>{
    for (final k in levels) k: null,
  };

  final loading = <String, bool>{
    for (final k in levels) k: false,
  };

  final errors = <String, String?>{
    for (final k in levels) k: null,
  };

  final tickets = <String, int>{
    for (final k in levels) k: 0,
  };

  DateTime? dueAt;
  bool allowLateSubmission = false;
  bool saving = false;
  bool picking = false;
  String? error;

  bool get locked => saving || picking;
  bool get waiting => loading.values.any((v) => v);
  bool get lookupFailed => errors.values.any((v) => v != null);

  @override
  void initState() {
    super.initState();
    load('course');
  }

  @override
  void dispose() {
    for (final c in [
      title,
      description,
      instructions,
      maxMarks,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<_ChoicePage> fetchPage(
      String kind,
      String? parent,
      int page,
      ) async {
    switch (kind) {
      case 'course': {
        final data = await ref
            .read(courseRepositoryProvider)
            .list(page: page);

        return _ChoicePage(
          data.count,
          data.results
              .where((x) => x.isActive)
              .map(
                (x) => _Choice(
              x.uuid,
              '${x.name} (${x.code})',
            ),
          )
              .toList(),
        );
      }

      case 'subject': {
        final data = await ref
            .read(subjectRepositoryProvider)
            .list(courseUuid: parent!, page: page);

        return _ChoicePage(
          data.count,
          data.results
              .where((x) => x.isActive)
              .map((x) => _Choice(x.uuid, x.name))
              .toList(),
        );
      }

      case 'chapter': {
        final data = await ref
            .read(chapterRepositoryProvider)
            .list(subjectUuid: parent!, page: page);

        return _ChoicePage(
          data.count,
          data.results
              .where((x) => x.isActive)
              .map((x) => _Choice(x.uuid, x.title))
              .toList(),
        );
      }

      case 'lesson': {
        final data = await ref
            .read(lessonRepositoryProvider)
            .list(chapterUuid: parent!, page: page);

        return _ChoicePage(
          data.count,
          data.results
              .where((x) => x.isActive)
              .map((x) => _Choice(x.uuid, x.title))
              .toList(),
        );
      }

      default:
        throw StateError('Unknown mapping level');
    }
  }

  Future<void> load(String kind) async {
    if (locked || loading[kind]!) return;

    final index = levels.indexOf(kind);
    final parent =
    index == 0 ? null : selected[levels[index - 1]];

    if (index > 0 && parent == null) return;

    final ticket = tickets[kind]! + 1;

    setState(() {
      tickets[kind] = ticket;
      loading[kind] = true;
      errors[kind] = null;
    });

    try {
      final all = <String, _Choice>{};

      for (var page = 1; ; page++) {
        final data = await fetchPage(kind, parent, page);

        if (!mounted || tickets[kind] != ticket) return;

        for (final choice in data.rows) {
          all[choice.uuid] = choice;
        }

        if (page * 20 >= data.count) break;
      }

      if (!mounted || tickets[kind] != ticket) return;

      setState(() {
        choices[kind] = all.values.toList();
      });
    } on ApiException catch (e) {
      if (mounted && tickets[kind] == ticket) {
        setState(() => errors[kind] = e.message);
      }
    } catch (_) {
      if (mounted && tickets[kind] == ticket) {
        setState(() {
          errors[kind] =
          'Could not load ${labels[kind]!.toLowerCase()} '
              'options. Please retry.';
        });
      }
    } finally {
      if (mounted && tickets[kind] == ticket) {
        setState(() => loading[kind] = false);
      }
    }
  }

  void choose(String kind, String? value) {
    if (locked) return;

    final index = levels.indexOf(kind);

    setState(() {
      selected[kind] = value;
      error = null;

      for (var i = index + 1; i < levels.length; i++) {
        final child = levels[i];
        tickets[child] = tickets[child]! + 1;
        selected[child] = null;
        choices[child] = [];
        loading[child] = false;
        errors[child] = null;
      }
    });

    if (value != null && index + 1 < levels.length) {
      load(levels[index + 1]);
    }
  }

  String? marksError(String? value) {
    final text = value?.trim() ?? '';
    final number = double.tryParse(text);

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
        number == null ||
        !number.isFinite ||
        number < 0 ||
        number > 999999.99) {
      return 'Use 0–999999.99, with at most 2 decimal places.';
    }

    final whole = text
        .split('.')
        .first
        .replaceFirst(RegExp(r'^0+'), '');

    if (whole.length > 6) {
      return 'Use at most 6 digits before the decimal.';
    }

    return null;
  }

  Future<void> pickDue() async {
    if (locked) return;

    setState(() => picking = true);

    try {
      final initial = dueAt ?? DateTime.now();
      final day = DateTime(
        initial.year,
        initial.month,
        initial.day,
      );

      final date = await showDatePicker(
        context: context,
        initialDate: day,
        firstDate: day.isBefore(DateTime(2000))
            ? day
            : DateTime(2000),
        lastDate: day.isAfter(DateTime(2100, 12, 31))
            ? day
            : DateTime(2100, 12, 31),
      );

      if (!mounted || date == null) return;

      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
      );

      if (!mounted || time == null) return;

      setState(() {
        dueAt = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );
        error = null;
      });
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> save() async {
    if (locked ||
        waiting ||
        lookupFailed ||
        !form.currentState!.validate()) {
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await ref.read(assignmentRepositoryProvider).create(
        courseUuid: selected['course']!,
        subjectUuid: selected['subject'],
        chapterUuid: selected['chapter'],
        lessonUuid: selected['lesson'],
        title: title.text.trim(),
        description: description.text.trim(),
        instructions: instructions.text.trim(),
        maxMarks: double.parse(maxMarks.text.trim()),
        dueAt: dueAt,
        allowLateSubmission: allowLateSubmission,
      );

      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not create assignment. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget mappingField(String kind) {
    final index = levels.indexOf(kind);

    final enabled = !locked &&
        !loading[kind]! &&
        errors[kind] == null &&
        (index == 0 ||
            selected[levels[index - 1]] != null);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(
            label: labels[kind]!,
            required: index == 0,
            child: DropdownButtonFormField<String>(
              key: ValueKey(
                '${kind}_${selected[kind]}_${tickets[kind]}',
              ),
              value: selected[kind],
              isExpanded: true,
              decoration: adminFieldDecoration(
                context,
                hint: index == 0
                    ? 'Choose an active course'
                    : 'Optional mapping',
                helper: index > 0 &&
                    selected[levels[index - 1]] == null
                    ? 'Select ${levels[index - 1]} first'
                    : !loading[kind]! &&
                    errors[kind] == null &&
                    choices[kind]!.isEmpty
                    ? 'No active options available'
                    : null,
              ),
              items: [
                if (index > 0)
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('No mapping'),
                  ),
                for (final c in choices[kind]!)
                  DropdownMenuItem<String>(
                    value: c.uuid,
                    child: Text(
                      c.label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: enabled
                  ? (v) => choose(kind, v)
                  : null,
              validator: (v) => index == 0 && v == null
                  ? 'Please select a course.'
                  : null,
            ),
          ),
          if (loading[kind]!) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          if (errors[kind] != null) ...[
            const SizedBox(height: 8),
            AdminErrorBanner(message: errors[kind]!),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: locked
                    ? null
                    : () => load(kind),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !locked,
    child: Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: _AssignmentTheme.primary,
          secondary: _AssignmentTheme.aqua,
        ),
      ),
      child: AdminFormDialog(
        icon: Icons.assignment_outlined,
        title: 'Create assignment',
        subtitle:
        'Create a draft, then add questions and publish it.',
        onClose: locked
            ? null
            : () => Navigator.of(context).pop(),
        body: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final kind in levels) mappingField(kind),
              FieldLabel(
                label: 'Title',
                required: true,
                child: TextFormField(
                  controller: title,
                  enabled: !locked,
                  maxLength: 255,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'Assignment title',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Title is required.';
                    }
                    if (v.trim().length > 255) {
                      return 'Use at most 255 characters.';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),
              FieldLabel(
                label: 'Description',
                child: TextFormField(
                  controller: description,
                  enabled: !locked,
                  minLines: 2,
                  maxLines: 4,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'Optional description',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FieldLabel(
                label: 'Instructions',
                child: TextFormField(
                  controller: instructions,
                  enabled: !locked,
                  minLines: 3,
                  maxLines: 6,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'Instructions for students',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FieldLabel(
                label: 'Maximum marks',
                required: true,
                child: TextFormField(
                  controller: maxMarks,
                  enabled: !locked,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: adminFieldDecoration(
                    context,
                    hint: '0.00',
                  ),
                  validator: marksError,
                ),
              ),
              const SizedBox(height: 16),
              FieldLabel(
                label: 'Due date (local time)',
                child: InputDecorator(
                  decoration: adminFieldDecoration(context),
                  child: Wrap(
                    spacing: 8,
                    crossAxisAlignment:
                    WrapCrossAlignment.center,
                    children: [
                      Text(_formatDateTime(dueAt)),
                      IconButton(
                        tooltip: 'Choose due date',
                        onPressed: locked ? null : pickDue,
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                        ),
                      ),
                      if (dueAt != null)
                        IconButton(
                          tooltip: 'Clear due date',
                          onPressed: locked
                              ? null
                              : () => setState(
                                () => dueAt = null,
                          ),
                          icon: const Icon(Icons.close),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow late submission'),
                value: allowLateSubmission,
                onChanged: locked
                    ? null
                    : (v) => setState(
                      () => allowLateSubmission = v,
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
            onPressed: locked
                ? null
                : () => Navigator.of(context).pop(),
          ),
          GradientButton(
            label: 'Create Draft',
            icon: Icons.add,
            loading: saving,
            onPressed: locked || waiting || lookupFailed
                ? null
                : save,
          ),
        ],
      ),
    ),
  );
}

String _formatDateTime(DateTime? value) {
  if (value == null) return 'No deadline';

  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');

  return '${two(d.day)}/${two(d.month)}/${d.year} '
      '${two(d.hour)}:${two(d.minute)}';
}