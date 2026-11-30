import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/user_role.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../courses/data/course.dart';
import '../../students/data/student.dart';
import '../../subjects/data/chapter.dart';
import '../data/chapter_video_access_repository.dart';

class _AccessPalette {
  static const navy = Color(0xFF173D36);
  static const teal = Color(0xFF009E87);
  static const dark = Color(0xFF007D69);
  static const aqua = Color(0xFF25C4A4);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const border = Color(0xFFCBE8DC);
  static const muted = Color(0xFF58786F);

  static BoxDecoration card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: border),
    boxShadow: [BoxShadow(
      color: dark.withValues(alpha: 0.06),
      blurRadius: 18,
      offset: const Offset(0, 6),
    )],
  );
}

class BulkChapterVideoAccessScreen extends ConsumerWidget {
  const BulkChapterVideoAccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);

    if (session.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if ((session.role != UserRole.academyAdmin &&
        session.role != UserRole.firmStaff) ||
        (session.firmUuid ?? '').isEmpty) {
      return const AdminStateMessage(
        icon: Icons.lock_outline,
        title: 'Video access unavailable',
        message:
        'Sign in as an academy admin or staff member linked to a firm.',
      );
    }

    return _AccessForm(
      key: ValueKey('${session.userUuid}_${session.firmUuid}'),
    );
  }
}

class _AccessForm extends ConsumerStatefulWidget {
  const _AccessForm({super.key});

  @override
  ConsumerState<_AccessForm> createState() => _AccessFormState();
}

class _AccessFormState extends ConsumerState<_AccessForm> {
  final studentSearch = TextEditingController();
  final chapterSearch = TextEditingController();

  List<Course> courses = [];
  List<Student> students = [];
  List<Chapter> chapters = [];

  final selectedStudents = <String>{};
  final selectedChapters = <String>{};

  String? courseUuid;
  String? courseError;
  String? studentError;
  String? chapterError;
  String? error;

  DateTime? startsAt;
  DateTime? endsAt;
  ChapterVideoAccessResult? result;

  int studentPage = 1;
  int chapterPage = 1;
  int chapterRevision = 0;

  bool loadingCourses = false;
  bool loadingStudents = false;
  bool loadingChapters = false;
  bool working = false;
  bool picking = false;

  bool get locked => working || picking;
  bool get editable => !locked && result == null;

  ChapterVideoAccessRepository get repo =>
      ref.read(chapterVideoAccessRepositoryProvider);

  Course? get course {
    for (final item in courses) {
      if (item.uuid == courseUuid) return item;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    loadCourses();
    loadStudents();
  }

  @override
  void dispose() {
    studentSearch.dispose();
    chapterSearch.dispose();
    super.dispose();
  }

  Future<void> loadCourses() async {
    if (!editable || loadingCourses) return;

    setState(() {
      loadingCourses = true;
      courseError = null;
    });

    try {
      final items = await repo.courses();
      if (!mounted) return;

      setState(() {
        courses = items;

        if (courseUuid != null &&
            !items.any((c) => c.uuid == courseUuid)) {
          chapterRevision++;
          courseUuid = null;
          chapters = [];
          loadingChapters = false;
          chapterError = null;
          selectedStudents.clear();
          selectedChapters.clear();
          chapterPage = 1;
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => courseError = e.message);
    } catch (_) {
      if (mounted) {
        setState(
              () => courseError = 'Could not load courses. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => loadingCourses = false);
    }
  }

  Future<void> loadStudents() async {
    if (!editable || loadingStudents) return;

    setState(() {
      loadingStudents = true;
      studentError = null;
    });

    try {
      final items = await repo.students();
      if (!mounted) return;

      setState(() {
        students = items;
        studentPage = 1;
        selectedStudents.removeWhere(
              (uuid) => !items.any((s) => s.uuid == uuid),
        );
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => studentError = e.message);
    } catch (_) {
      if (mounted) {
        setState(
              () => studentError = 'Could not load students. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => loadingStudents = false);
    }
  }

  void changeCourse(String? value) {
    if (!editable || value == courseUuid) return;

    setState(() {
      chapterRevision++;
      courseUuid = value;
      chapters = [];
      selectedStudents.clear();
      selectedChapters.clear();
      chapterPage = studentPage = 1;
      chapterSearch.clear();
      studentSearch.clear();
      chapterError = error = null;
      loadingChapters = false;
    });

    if (value != null) loadChapters();
  }

  Future<void> loadChapters() async {
    if (!editable || courseUuid == null || loadingChapters) return;

    final uuid = courseUuid!;
    final ticket = ++chapterRevision;

    bool current() =>
        mounted && ticket == chapterRevision && courseUuid == uuid;

    setState(() {
      loadingChapters = true;
      chapterError = null;
    });

    try {
      final items = await repo.chapters(
        uuid,
        stillCurrent: current,
      );

      if (!current()) return;

      setState(() {
        chapters = items;
        chapterPage = 1;
        selectedChapters.removeWhere(
              (id) => !items.any((c) => c.uuid == id),
        );
      });
    } on ApiException catch (e) {
      if (current()) setState(() => chapterError = e.message);
    } catch (_) {
      if (current()) {
        setState(
              () => chapterError =
          'Could not load this course’s chapters. Please retry.',
        );
      }
    } finally {
      if (current()) setState(() => loadingChapters = false);
    }
  }

  Future<void> pickDate(bool start) async {
    if (!editable) return;
    setState(() => picking = true);

    try {
      final initial =
          (start ? startsAt : endsAt) ?? DateTime.now();
      final day = DateTime(initial.year, initial.month, initial.day);

      final picked = await showDatePicker(
        context: context,
        initialDate: day,
        firstDate: day.isBefore(DateTime(2000))
            ? day
            : DateTime(2000),
        lastDate: day.isAfter(DateTime(2100, 12, 31))
            ? day
            : DateTime(2100, 12, 31),
      );

      if (!mounted || picked == null) return;

      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
      );

      if (!mounted || time == null) return;

      final value = DateTime(
        picked.year,
        picked.month,
        picked.day,
        time.hour,
        time.minute,
      );

      setState(() {
        if (start) {
          startsAt = value;
        } else {
          endsAt = value;
        }
        error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(
              () => error = 'Could not open the date picker. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  String? validateSelection() {
    if (course == null || !course!.isActive) {
      return 'Select an active course.';
    }

    if (loadingCourses ||
        loadingStudents ||
        loadingChapters ||
        courseError != null ||
        studentError != null ||
        chapterError != null) {
      return 'Load the selection lists before granting access.';
    }

    if (selectedStudents.isEmpty || selectedStudents.length > 500) {
      return 'Select between 1 and 500 students.';
    }

    if (selectedChapters.isEmpty || selectedChapters.length > 100) {
      return 'Select between 1 and 100 chapters.';
    }

    final start = startsAt ?? DateTime.now();
    if (endsAt != null && !endsAt!.isAfter(start)) {
      return 'Access end must be after access start.';
    }

    return null;
  }

  Future<void> grant() async {
    if (!editable) return;

    final message = validateSelection();
    if (message != null) {
      setState(() => error = message);
      return;
    }

    final selectedCourse = course!;
    final studentIds = Set<String>.from(selectedStudents);
    final chapterIds = Set<String>.from(selectedChapters);
    final start = startsAt;
    final end = endsAt;

    setState(() {
      working = true;
      error = null;
    });

    try {
      var dialogResolved = false;

      void resolve(BuildContext dialogContext, bool value) {
        if (dialogResolved) return;
        dialogResolved = true;
        Navigator.pop(dialogContext, value);
      }

      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Review video access'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${selectedCourse.name} (${selectedCourse.code})',
                ),
                const SizedBox(height: 10),
                Text(
                  '${studentIds.length} students × '
                      '${chapterIds.length} chapters',
                ),
                Text(
                  '${studentIds.length * chapterIds.length} '
                      'permissions will be created or renewed.',
                ),
                Text('Start: ${start == null ? 'Now' : _date(start)}'),
                Text(
                  'End: ${end == null ? defaultEnd(selectedCourse) : _date(end)}',
                ),
                const SizedBox(height: 10),
                const Text(
                  'Existing permissions receive the new access dates.',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => resolve(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => resolve(dialogContext, true),
              child: const Text('Grant access'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      if (end != null && !end.isAfter(start ?? DateTime.now())) {
        setState(
              () => error =
          'The end time has passed. Choose a later end time.',
        );
        return;
      }

      final receipt = await repo.grant(
        courseUuid: selectedCourse.uuid,
        studentUuids: studentIds,
        chapterUuids: chapterIds,
        startsAt: start,
        endsAt: end,
      );

      if (!mounted) return;

      setState(() => result = receipt);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chapter video access granted successfully.'),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
              () => error =
          'Could not confirm the grant result. '
              'Please check before submitting again.',
        );
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  String defaultEnd(Course value) {
    final days = value.accessDurationDays;
    return days != null && days > 0
        ? '$days days after start (course default)'
        : 'No expiry (course default)';
  }

  void toggle(
      Set<String> selected,
      String id,
      bool value,
      int limit,
      ) {
    if (!editable) return;

    if (value && !selected.contains(id) && selected.length >= limit) {
      setState(() => error = 'You can select at most $limit items.');
      return;
    }

    setState(() {
      if (value) {
        selected.add(id);
      } else {
        selected.remove(id);
      }
      error = null;
    });
  }

  Widget selector({
    required String title,
    required List<_Choice> items,
    required Set<String> selected,
    required TextEditingController search,
    required int page,
    required int limit,
    required bool loading,
    required String? loadError,
    required VoidCallback retry,
    required ValueChanged<int> onPage,
    required VoidCallback onSearch,
  }) {
    final text = search.text.trim().toLowerCase();

    final filtered = items
        .where(
          (i) => '${i.title} ${i.subtitle}'.toLowerCase().contains(text),
    )
        .toList();

    final visible = filtered.skip((page - 1) * 20).take(20).toList();
    final enabled =
        editable && courseUuid != null && !loading && loadError == null;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: _AccessPalette.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AccessSectionTitle(
            icon: title == 'Students' ? Icons.groups_outlined : Icons.video_collection_outlined,
            title: title,
            subtitle: '${selected.length} of $limit selected',
          ),
          const SizedBox(height: 10),
          TextField(
            controller: search,
            enabled: enabled,
            decoration: adminFieldDecoration(
              context,
              hint: 'Search $title',
              icon: Icons.search,
            ),
            onChanged: (_) => onSearch(),
          ),
          const SizedBox(height: 8),
          if (loading)
            const LinearProgressIndicator()
          else if (loadError != null) ...[
            AdminErrorBanner(message: loadError),
            TextButton(
              onPressed: editable ? retry : null,
              child: const Text('Retry'),
            ),
          ] else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.done_all_rounded, size: 17),
                  onPressed: enabled && visible.isNotEmpty
                      ? () {
                    final combined = {
                      ...selected,
                      ...visible.map((i) => i.uuid),
                    };

                    if (combined.length > limit) {
                      setState(
                            () => error =
                        'Selection exceeds the limit of $limit.',
                      );
                      return;
                    }

                    setState(() {
                      selected.addAll(
                        visible.map((i) => i.uuid),
                      );
                      error = null;
                    });
                  }
                      : null,
                  label: const Text('Select this page'),
                  style: OutlinedButton.styleFrom(foregroundColor: _AccessPalette.dark, side: const BorderSide(color: _AccessPalette.border), backgroundColor: _AccessPalette.mint, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11))),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.clear_all_rounded, size: 17),
                  onPressed: enabled && selected.isNotEmpty
                      ? () => setState(selected.clear)
                      : null,
                  label: const Text('Clear selection'),
                  style: OutlinedButton.styleFrom(foregroundColor: _AccessPalette.muted, side: const BorderSide(color: _AccessPalette.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11))),
                ),
              ],
            ),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  courseUuid == null
                      ? 'Select a course first.'
                      : 'No matching active items.',
                ),
              ),
            const SizedBox(height: 8),
            for (final item in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected.contains(item.uuid) ? _AccessPalette.mint : const Color(0xFFF8FCFC),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: selected.contains(item.uuid) ? _AccessPalette.aqua : _AccessPalette.border),
                  ),
                  child: CheckboxListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                    activeColor: _AccessPalette.teal,
                    checkColor: Colors.white,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: selected.contains(item.uuid),
                    title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _AccessPalette.navy, fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _AccessPalette.muted, fontSize: 12)),
                    onChanged: enabled ? (v) => toggle(selected, item.uuid, v == true, limit) : null,
                  ),
                ),
              ),
            IgnorePointer(
              ignoring: !enabled,
              child: AdminPager(
                page: page,
                pageSize: 20,
                total: filtered.length,
                noun: title,
                onPage: (value) {
                  if (enabled) onPage(value);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget dateField(String label, DateTime? value, bool start) => FieldLabel(
    label: label,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFC),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _AccessPalette.border),
      ),
      child: Row(children: [
        Container(width: 35, height: 35, alignment: Alignment.center,
            decoration: BoxDecoration(color: _AccessPalette.mint, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.event_outlined, color: _AccessPalette.teal, size: 19)),
        const SizedBox(width: 10),
        Expanded(child: Text(value == null ? (start ? 'Start now' : 'Use course default') : _date(value),
            style: TextStyle(color: value == null ? _AccessPalette.muted : _AccessPalette.navy,
                fontSize: 12, fontWeight: FontWeight.w600))),
        if (value != null)
          IconButton(
            tooltip: 'Clear $label',
            visualDensity: VisualDensity.compact,
            onPressed: editable ? () => setState(() {
              if (start) { startsAt = null; } else { endsAt = null; }
              error = null;
            }) : null,
            icon: const Icon(Icons.close_rounded, size: 18, color: _AccessPalette.muted),
          ),
        IconButton(
          tooltip: 'Choose $label',
          visualDensity: VisualDensity.compact,
          onPressed: editable ? () => pickDate(start) : null,
          icon: const Icon(Icons.calendar_month_outlined, size: 20, color: _AccessPalette.teal),
        ),
      ]),
    ),
  );

  Widget receipt(ChapterVideoAccessResult value) => Container(
    padding: const EdgeInsets.all(20),
    decoration: _AccessPalette.card(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Container(width: 44, height: 44, alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(13)),
              child: const Icon(Icons.verified_rounded, color: Color(0xFF059669), size: 25)),
          const SizedBox(width: 12),
          Expanded(child: Text('Access granted — ${value.courseName}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(color: _AccessPalette.navy, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 10),
        Wrap(
          spacing: 20,
          runSpacing: 8,
          children: [
            Text('Students: ${value.studentsCount}'),
            Text('Chapters: ${value.chaptersCount}'),
            Text('Created: ${value.createdCount}'),
            Text('Renewed: ${value.renewedCount}'),
          ],
        ),
        const SizedBox(height: 10),
        Text('Start: ${_date(value.startsAt)}'),
        Text(
          'End: ${value.endsAt == null ? 'No expiry' : _date(value.endsAt)}',
        ),
        ExpansionTile(
          title: const Text('Students'),
          children: [
            for (final student in value.students)
              ListTile(title: Text(student)),
          ],
        ),
        ExpansionTile(
          title: const Text('Chapters'),
          children: [
            for (final chapter in value.chapters)
              ListTile(title: Text(chapter)),
          ],
        ),
        const SizedBox(height: 10),
        Center(
          child: GradientButton(
            label: 'New grant',
            onPressed: locked
                ? null
                : () => setState(() {
              result = null;
              error = null;
              selectedStudents.clear();
              selectedChapters.clear();
              startsAt = endsAt = null;
              studentPage = chapterPage = 1;
              studentSearch.clear();
              chapterSearch.clear();
            }),
          ),
        ),
      ],
    ),
  );

  void back() {
    if (locked) return;

    if (context.canPop()) {
      context.pop(result != null);
    } else {
      context.go('/enrollments');
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final themed = base.copyWith(
      scaffoldBackgroundColor: _AccessPalette.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _AccessPalette.teal,
        primary: _AccessPalette.teal,
        secondary: _AccessPalette.aqua,
        surface: Colors.white,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
        states.contains(WidgetState.selected) ? _AccessPalette.teal : Colors.white),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: const BorderSide(color: _AccessPalette.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
    );
    return Theme(
      data: themed,
      child: PopScope(
        canPop: !locked,
        child: Container(
          color: _AccessPalette.background,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 22),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _AccessHero(
                        selectedStudents: selectedStudents.length,
                        selectedChapters: selectedChapters.length,
                      ),
                      const SizedBox(height: 10),
                      if (result != null)
                        receipt(result!)
                      else ...[
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: _AccessPalette.card(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const _AccessSectionTitle(
                                icon: Icons.tune_rounded,
                                title: 'Access Configuration',
                                subtitle: 'Choose a course and access window',
                              ),
                              const SizedBox(height: 10),
                              FieldLabel(
                                label: 'Course',
                                required: true,
                                child: DropdownButtonFormField<String>(
                                  key: ValueKey('${courseUuid}_${courses.length}'),
                                  value: courseUuid,
                                  isExpanded: true,
                                  decoration: adminFieldDecoration(context,
                                      hint: 'Select an active course'),
                                  items: [
                                    for (final item in courses)
                                      DropdownMenuItem(
                                        value: item.uuid,
                                        child: Text('${item.name} (${item.code})',
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                  ],
                                  onChanged: editable && !loadingCourses &&
                                      courseError == null ? changeCourse : null,
                                ),
                              ),
                              if (loadingCourses) ...[
                                const SizedBox(height: 10),
                                const LinearProgressIndicator(),
                              ],
                              if (courseError != null) ...[
                                const SizedBox(height: 10),
                                AdminErrorBanner(message: courseError!),
                                TextButton(
                                  onPressed: editable ? loadCourses : null,
                                  child: const Text('Retry courses'),
                                ),
                              ],
                              if (!loadingCourses && courseError == null && courses.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.only(top: 10),
                                  child: Text('No active courses available.'),
                                ),
                              const SizedBox(height: 10),
                              const _AccessNote(
                                icon: Icons.info_outline_rounded,
                                text: 'Changing the course resets selected students and chapters.',
                              ),
                              const SizedBox(height: 10),
                              FormRow(
                                left: dateField('Access start', startsAt, true),
                                right: dateField('Access end', endsAt, false),
                              ),
                              const SizedBox(height: 10),
                              if (course != null)
                                Text('Default end: ${defaultEnd(course!)}',
                                    style: const TextStyle(
                                      color: _AccessPalette.dark,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    )),
                              const SizedBox(height: 7),
                              const Text(
                                'Dates use local time. Clearing the end date restores the course default duration.',
                                style: TextStyle(
                                    color: _AccessPalette.muted, fontSize: 12, height: 1.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        FormRow(
                          left: selector(
                            title: 'Students',
                            items: [
                              for (final s in students)
                                _Choice(s.uuid, s.fullName, s.admissionNumber),
                            ],
                            selected: selectedStudents,
                            search: studentSearch,
                            page: studentPage,
                            limit: 500,
                            loading: loadingStudents,
                            loadError: studentError,
                            retry: loadStudents,
                            onPage: (v) {
                              if (editable) setState(() => studentPage = v);
                            },
                            onSearch: () => setState(() => studentPage = 1),
                          ),
                          right: selector(
                            title: 'Chapters',
                            items: [
                              for (final c in chapters)
                                _Choice(c.uuid, c.title, c.subjectName),
                            ],
                            selected: selectedChapters,
                            search: chapterSearch,
                            page: chapterPage,
                            limit: 100,
                            loading: loadingChapters,
                            loadError: chapterError,
                            retry: loadChapters,
                            onPage: (v) {
                              if (editable) setState(() => chapterPage = v);
                            },
                            onSearch: () => setState(() => chapterPage = 1),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: _AccessPalette.card(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const _AccessSectionTitle(
                                icon: Icons.fact_check_outlined,
                                title: 'Review Selection',
                                subtitle: 'Confirm before granting video access',
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: _AccessPalette.mint,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Wrap(
                                  spacing: 7, runSpacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    const Icon(Icons.fact_check_outlined, size: 19, color: _AccessPalette.teal),
                                    Text('${selectedStudents.length} students',
                                        style: const TextStyle(fontWeight: FontWeight.w700,
                                            color: _AccessPalette.navy)),
                                    const Text('×', style: TextStyle(color: _AccessPalette.muted)),
                                    Text('${selectedChapters.length} chapters',
                                        style: const TextStyle(fontWeight: FontWeight.w700,
                                            color: _AccessPalette.navy)),
                                    const Text('=', style: TextStyle(color: _AccessPalette.muted)),
                                    Text('${selectedStudents.length * selectedChapters.length} permissions',
                                        style: const TextStyle(fontWeight: FontWeight.w800,
                                            color: _AccessPalette.dark)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 360),
                                  child: SizedBox(width: double.infinity, child: FilledButton.icon(
                                    onPressed: editable && !loadingCourses &&
                                        !loadingStudents && !loadingChapters &&
                                        courseError == null && studentError == null &&
                                        chapterError == null && course != null &&
                                        selectedStudents.isNotEmpty && selectedChapters.isNotEmpty
                                        ? grant : null,
                                    icon: working
                                        ? const SizedBox(width: 17, height: 17,
                                        child: CircularProgressIndicator(strokeWidth: 2,
                                            color: Colors.white))
                                        : const Icon(Icons.video_library_outlined, size: 19),
                                    label: const Text('Review & grant access'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _AccessPalette.teal,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 48),
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(13)),
                                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                  )),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 10),
                        AdminErrorBanner(message: error!),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

class _AccessHero extends StatelessWidget {
  const _AccessHero({required this.selectedStudents, required this.selectedChapters});
  final int selectedStudents;
  final int selectedChapters;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [_AccessPalette.dark, _AccessPalette.teal, _AccessPalette.aqua],
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(
        color: _AccessPalette.teal.withValues(alpha: 0.17),
        blurRadius: 22, offset: const Offset(0, 9),
      )],
    ),
    child: Stack(
      children: [
        Positioned(right: -56, top: -82, child: Container(
          width: 185, height: 185,
          decoration: BoxDecoration(shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08)),
        )),
        Positioned(right: -22, bottom: -55, child: Icon(
          Icons.video_library_outlined, size: 175,
          color: Colors.white.withValues(alpha: 0.10),
        )),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(30)),
              child: const Text('ACADEMY MANAGEMENT',
                  style: TextStyle(color: Colors.white, fontSize: 10,
                      letterSpacing: 0.8, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 24),
            const Text('Chapter Video Access',
                style: TextStyle(color: Colors.white,
                    fontSize: 25, fontWeight: FontWeight.w800, height: 1.16)),
            const SizedBox(height: 9),
            Text('Grant selected chapter videos to multiple students.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.87),
                    fontSize: 13, height: 1.5)),
            const SizedBox(height: 18),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _AccessHeroChip(icon: Icons.groups_outlined,
                  text: '$selectedStudents students'),
              _AccessHeroChip(icon: Icons.video_collection_outlined,
                  text: '$selectedChapters chapters'),
            ]),
          ]),
        ),
      ],
    ),
  );
}

class _AccessHeroChip extends StatelessWidget {
  const _AccessHeroChip({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.white.withValues(alpha: 0.13)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: Colors.white, size: 15),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(color: Colors.white,
          fontSize: 11, fontWeight: FontWeight.w700)),
    ]),
  );
}

class _AccessSectionTitle extends StatelessWidget {
  const _AccessSectionTitle({required this.icon, required this.title,
    required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 40, height: 40,
        decoration: BoxDecoration(color: _AccessPalette.mint,
            borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: _AccessPalette.teal, size: 21)),
    const SizedBox(width: 11),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: _AccessPalette.navy,
          fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(color: _AccessPalette.muted,
          fontSize: 11, height: 1.35)),
    ])),
  ]);
}

class _AccessNote extends StatelessWidget {
  const _AccessNote({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: _AccessPalette.mint,
        borderRadius: BorderRadius.circular(12)),
    child: Row(children: [
      Icon(icon, color: _AccessPalette.dark, size: 18),
      const SizedBox(width: 9),
      Expanded(child: Text(text, style: const TextStyle(
          color: _AccessPalette.dark, fontSize: 12, height: 1.4))),
    ]),
  );
}

class _Choice {
  const _Choice(this.uuid, this.title, this.subtitle);

  final String uuid;
  final String title;
  final String subtitle;
}

String _date(DateTime? value) {
  if (value == null) return 'Not set';

  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');

  return '${two(d.day)}/${two(d.month)}/${d.year} '
      '${two(d.hour)}:${two(d.minute)}';
}
