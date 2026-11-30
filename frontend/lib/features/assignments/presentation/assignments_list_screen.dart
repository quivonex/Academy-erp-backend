import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';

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

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Assignment created as a draft.'),
          ),
        );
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
          a.isActive && a.isPublished &&
              (a.dueAt == null || a.dueAt!.isAfter(now) || a.allowLateSubmission)
          ).length;
          final dueSoon = rows.where((a) {
            final due = a.dueAt;
            return a.isActive && a.isPublished && due != null &&
                !due.isBefore(now) &&
                !due.isAfter(now.add(const Duration(days: 7)));
          }).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _AssignmentHero(
                        refreshing: false,
                        onRefresh: refresh,
                        onCreate: creating ? null : _openCreate,
                        onImport: creating ? null : _openImport,
                      ),
                      const SizedBox(height: 18),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 850 ? 4 : 2;
                          const gap = 12.0;
                          final itemWidth =
                              (constraints.maxWidth - gap * (columns - 1)) / columns;
                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              SizedBox(
                                width: itemWidth,
                                child: _AssignmentStatCard(
                                  label: search.isEmpty ? 'Total Assignments' : 'Matching Assignments',
                                  value: data == null ? '…' : '${data.count}',
                                  caption: 'All academy records',
                                  icon: Icons.assignment_outlined,
                                  color: _AssignmentTheme.primary,
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _AssignmentStatCard(
                                  label: 'Published',
                                  value: data == null ? '…' : '$published',
                                  caption: data == null ? 'On this page' : '${rows.length - published} drafts on page',
                                  icon: Icons.public_rounded,
                                  color: const Color(0xFF078866),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _AssignmentStatCard(
                                  label: 'Accepting Submissions',
                                  value: data == null ? '…' : '$accepting',
                                  caption: 'On this page',
                                  icon: Icons.inbox_outlined,
                                  color: _AssignmentTheme.darkTeal,
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _AssignmentStatCard(
                                  label: 'Due in 7 Days',
                                  value: data == null ? '…' : '$dueSoon',
                                  caption: 'On this page',
                                  icon: Icons.alarm_rounded,
                                  color: const Color(0xFFB97919),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      _AssignmentSearch(
                        controller: searchController,
                        onSearch: applySearch,
                        onClear: () {
                          searchController.clear();
                          applySearch();
                        },
                      ),
                      const SizedBox(height: 20),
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
                              _AssignmentCount('${data!.count} records'),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (final assignment in rows) ...[
                            _AssignmentRecord(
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
                            const SizedBox(height: 12),
                          ],
                        ],
                      if (state == null && data != null)
                        AdminPager(
                          page: page,
                          pageSize: 20,
                          total: data.count,
                          noun: 'assignments',
                          onPage: changePage,
                        ),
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
  static const background = Color(0xFFF5FCF8);
  static const navy = Color(0xFF173D36);
  static const muted = Color(0xFF58786F);
  static const border = Color(0xFFDCEFE6);

  static BoxDecoration whiteCard({double radius = 18}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: darkTeal.withOpacity(0.04),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

class _AssignmentHero extends StatelessWidget {
  const _AssignmentHero({
    required this.refreshing,
    required this.onRefresh,
    required this.onCreate,
    required this.onImport,
  });
  final bool refreshing;
  final VoidCallback onRefresh;
  final VoidCallback? onCreate;
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _AssignmentTheme.primary,
            _AssignmentTheme.aqua,
            Color(0xFF69D7BD),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -80,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: const Text('EVALUATION HUB',
                        style: TextStyle(color: Colors.white,
                            fontSize: 10, letterSpacing: 1.1,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Refresh assignments',
                      onPressed: refreshing ? null : onRefresh,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.16),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                const Text('Assignments',
                  style: TextStyle(fontSize: 23, color: Colors.white,
                      fontWeight: FontWeight.w800, letterSpacing: -0.5),
                ),
                const SizedBox(height: 6),
                const Text('Create, manage and track student assignments.',
                  style: TextStyle(color: Color(0xFFE0FFFC),
                      fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onImport,
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                        label: const Text('Import PDF'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0x99FFFFFF)),
                          backgroundColor: Colors.white.withOpacity(0.10),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onCreate,
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: const Text('Create'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _AssignmentTheme.darkTeal,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
    // Keep number, title and status aligned across every statistics card.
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
      final compact = constraints.maxWidth < 165;
      final inset = compact ? 10.0 : 14.0;

      return Container(
        height: 170, width: double.infinity, clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFDCEFE6)),
          boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: .045),
              blurRadius: 15, offset: const Offset(0, 4))],
        ),
        child: Column(children: [
          Expanded(child: Padding(
            padding: EdgeInsets.fromLTRB(inset, 10, inset, 7),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(height: 40, child: Row(children: [
                Expanded(child: Align(alignment: Alignment.centerLeft,
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                    child: Text(value, maxLines: 1, style: TextStyle(
                      fontSize: compact ? 29 : 34, fontWeight: FontWeight.w800,
                      letterSpacing: -0.6, height: 1, color: accent,
                    )),
                  ),
                )),
                const SizedBox(width: 5),
                Container(width: compact ? 36 : 40, height: compact ? 36 : 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, size: compact ? 20 : 23, color: accent)),
              ])),
              const SizedBox(height: 6),
              SizedBox(height: 35, child: Align(alignment: Alignment.topLeft,
                child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: compact ? 12 : 14, height: 1.18,
                        fontWeight: FontWeight.w800, color: const Color(0xFF173D36))),
              )),
              const SizedBox(height: 5),
              Expanded(child: Container(
                width: double.infinity, alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: tint.withValues(alpha: .60), borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  Container(width: 6, height: 6,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(caption, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: compact ? 10 : 11, height: 1.15,
                          fontWeight: FontWeight.w600, color: const Color(0xFF173D36)))),
                ]),
              )),
            ]),
          )),
          Container(height: 5, color: accent),
        ]),
      );
    });
  }
}

class _AssignmentSearch extends StatelessWidget {
  const _AssignmentSearch({
    required this.controller,
    required this.onSearch,
    required this.onClear,
  });
  final TextEditingController controller;
  final VoidCallback onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
    decoration: _AssignmentTheme.whiteCard(radius: 15),
    child: Row(
      children: [
        const Icon(Icons.search_rounded, color: _AssignmentTheme.primary, size: 19),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            onSubmitted: (_) => onSearch(),
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 13, color: _AssignmentTheme.navy),
            decoration: const InputDecoration(
              hintText: 'Search assignments...',
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
            tooltip: 'Clear search',
            onPressed: onClear,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ),
        const SizedBox(width: 3),
        FilledButton(
          onPressed: onSearch,
          style: FilledButton.styleFrom(
            backgroundColor: _AssignmentTheme.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Search', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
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
    decoration: _AssignmentTheme.whiteCard(radius: 20),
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
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: _AssignmentTheme.whiteCard(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: _AssignmentTheme.mint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(published
                      ? Icons.assignment_turned_in_outlined
                      : Icons.assignment_outlined,
                      color: _AssignmentTheme.primary, size: 21),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(title,
                    softWrap: true,
                    style: const TextStyle(fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _AssignmentTheme.navy,
                        height: 1.3),
                  ),
                ),
              ],
            ),
            if (description.trim().isNotEmpty) ...[
              const SizedBox(height: 9),
              Text(description,
                softWrap: true,
                style: const TextStyle(fontSize: 12.5,
                    height: 1.4, color: _AssignmentTheme.muted),
              ),
            ],
            const SizedBox(height: 13),
            Wrap(
              spacing: 7, runSpacing: 7,
              children: [
                _AssignmentMeta(Icons.menu_book_outlined, course),
                _AssignmentMeta(Icons.star_outline_rounded, marks),
                _AssignmentMeta(Icons.event_outlined, due),
                if (lateAllowed)
                  const _AssignmentMeta(Icons.history_rounded, 'Late allowed'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: published ? const Color(0xFFDCFCE7) : _AssignmentTheme.mint,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(published ? 'Published' : 'Draft',
                    style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: published ? const Color(0xFF087B57) : _AssignmentTheme.darkTeal,
                    ),
                  ),
                ),
                const Spacer(),
                const Text('View Details', style: TextStyle(
                    color: _AssignmentTheme.primary,
                    fontWeight: FontWeight.w700, fontSize: 12)),
                const SizedBox(width: 3),
                const Icon(Icons.chevron_right_rounded,
                    color: _AssignmentTheme.primary, size: 20),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _AssignmentMeta extends StatelessWidget {
  const _AssignmentMeta(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFF7FCF9),
      border: Border.all(color: _AssignmentTheme.border),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: _AssignmentTheme.primary),
        const SizedBox(width: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 210),
          child: Text(label,
            softWrap: true,
            style: const TextStyle(fontSize: 11,
                color: _AssignmentTheme.navy,
                fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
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
