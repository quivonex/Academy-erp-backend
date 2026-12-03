import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../../course_categories/data/course_category.dart';
import '../../course_categories/data/course_category_repository.dart';
import '../../subjects/data/chapter.dart';
import '../../subjects/data/chapter_repository.dart';
import '../../subjects/data/lesson.dart';
import '../../subjects/data/lesson_repository.dart';
import '../../subjects/data/subject.dart';
import '../../subjects/data/subject_repository.dart';
import '../data/course.dart';
import '../data/course_repository.dart';
import '../../materials/presentation/materials_list_screen.dart';

class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen({super.key, required this.courseUuid});
  final String courseUuid;

  @override
  ConsumerState<CourseDetailScreen> createState() =>
      _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen> {
  late Future<Course> result;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant CourseDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.courseUuid != widget.courseUuid) reload();
  }

  void reload() {
    result = ref.read(courseRepositoryProvider).detail(widget.courseUuid);
  }

  void goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/courses');
    }
  }

  void showMessage(String message) {
    AppToast.info(message);
  }

  Future<void> toggleStatus(Course course) async {
    if (busy) return;
    final repository = ref.read(courseRepositoryProvider);
    final uuid = course.uuid;
    setState(() => busy = true);
    try {
      final updated = await repository.setPublished(uuid, !course.isPublished);
      if (!mounted || widget.courseUuid != uuid) return;
      setState(() => result = Future<Course>.value(updated));
      showMessage(updated.isPublished
          ? 'Course published successfully.'
          : 'Course unpublished successfully.');
    } on ApiException catch (e) {
      if (mounted && widget.courseUuid == uuid) showMessage(e.message);
    } catch (_) {
      if (mounted && widget.courseUuid == uuid) {
        showMessage('Could not change publication status. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> previewCourse(Course course) async {
    final publish = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Course preview'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(course.name, style: Theme.of(dialogContext).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text('Course fee: ₹${course.price}'),
              if (course.categoryName != null) Text('Category: ${course.categoryName}'),
              const SizedBox(height: 12),
              Text(course.description.isEmpty ? 'No description added.' : course.description),
              const SizedBox(height: 12),
              const Text('Publishing lists this active course in Explore. The Firm Admin verifies UPI payments and enrolls students separately.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Close'),
          ),
          if (!course.isPublished)
            FilledButton(
              onPressed: course.isActive ? () => Navigator.pop(dialogContext, true) : null,
              child: const Text('Publish to Explore'),
            ),
        ],
      ),
    );
    if (mounted && publish == true) await toggleStatus(course);
  }

  Future<void> editCourse(Course course) async {
    if (busy) return;
    final repository = ref.read(courseRepositoryProvider);
    final uuid = course.uuid;
    setState(() => busy = true);
    try {
      final updated = await showDialog<Course>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _EditCourseDialog(
          course: course,
          repository: repository,
        ),
      );
      if (!mounted || updated == null || widget.courseUuid != uuid) return;
      setState(() => result = Future<Course>.value(updated));
      showMessage('Course updated successfully.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    color: _CourseUi.background,
    child: FutureBuilder<Course>(
      future: result,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(color: _CourseUi.primary),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          final error = snapshot.error;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AdminStateMessage(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load course',
                message: error is ApiException
                    ? error.message
                    : 'Please try again.',
                actionLabel: 'Retry',
                onAction: () => setState(reload),
                isError: true,
              ),
            ],
          );
        }

        final course = snapshot.data!;
        final name = course.name.trim().isEmpty ? course.code : course.name;
        final initials = _courseInitials(name);

        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Compact Green Hero Card
                    Container(
                      clipBehavior: Clip.antiAlias,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_CourseUi.deep, _CourseUi.primary, _CourseUi.aqua],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: _CourseUi.primary.withValues(alpha: 0.18),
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
                                  const Expanded(
                                    child: Text(
                                      'COURSE OVERVIEW',
                                      style: TextStyle(
                                        color: Color(0xFFDCFFFB),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ),
                                  Material(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(9),
                                    child: InkWell(
                                      onTap: busy ? null : () => setState(reload),
                                      borderRadius: BorderRadius.circular(9),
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
                              const SizedBox(height: 7),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.32),
                                      ),
                                    ),
                                    child: Text(
                                      initials,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            height: 1.15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 5,
                                          children: [
                                            _CourseHeroBadge(label: course.code, icon: Icons.tag_rounded),
                                            _CourseHeroBadge(
                                              label: course.isActive ? 'Active' : 'Inactive',
                                              icon: Icons.circle,
                                              iconSize: 9,
                                            ),
                                            _CourseHeroBadge(
                                              label: course.isPublished ? 'Published' : 'Draft',
                                              icon: Icons.public_rounded,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if ((course.categoryName ?? '').trim().isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.category_outlined, size: 14, color: Colors.white),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        course.categoryName!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _CourseOverviewSummary(
                      fee: '₹${course.price}',
                      delivery: course.deliveryMode,
                      access: course.accessDurationDays == null
                          ? 'Not set'
                          : '${course.accessDurationDays} days',
                    ),
                    const SizedBox(height: 14),
                    const _CourseSectionHeading(
                      icon: Icons.info_outline_rounded,
                      title: 'Course Information',
                      subtitle: 'Course settings and visibility',
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: _CourseUi.cardDecoration,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _InfoRow(
                            icon: Icons.tag_rounded,
                            label: 'Code',
                            value: course.code,
                          ),
                          _InfoRow(
                            icon: Icons.category_outlined,
                            label: 'Category',
                            value: course.categoryName ?? '',
                          ),
                          _InfoRow(
                            icon: Icons.currency_rupee_rounded,
                            label: 'Price',
                            value: '₹${course.price}',
                          ),
                          _InfoRow(
                            icon: Icons.devices_other_outlined,
                            label: 'Delivery mode',
                            value: course.deliveryMode,
                          ),
                          _InfoRow(
                            icon: Icons.schedule_rounded,
                            label: 'Duration',
                            value: course.durationMonths == null
                                ? '—'
                                : '${course.durationMonths} months',
                          ),
                          _InfoRow(
                            icon: Icons.timer_outlined,
                            label: 'Student access',
                            value: course.accessDurationDays == null
                                ? '—'
                                : '${course.accessDurationDays} days',
                          ),
                          _InfoRow(
                            icon: Icons.check_circle_outline_rounded,
                            label: 'Active',
                            value: course.isActive ? 'Yes' : 'No',
                          ),
                          _InfoRow(
                            icon: Icons.public_rounded,
                            label: 'Published',
                            value: course.isPublished ? 'Yes' : 'No',
                          ),
                          _InfoRow(
                            icon: Icons.explore_outlined,
                            label: 'Shown in Explore',
                            value: course.isActive &&
                                course.isPublished &&
                                course.isPurchasableOnline
                                ? 'Yes'
                                : 'No',
                          ),
                          _InfoRow(
                            icon: Icons.workspace_premium_outlined,
                            label: 'Certificate enabled',
                            value: course.isCertificateEnabled ? 'Yes' : 'No',
                          ),
                          if (course.isCertificateEnabled)
                            _InfoRow(
                              icon: Icons.ondemand_video_outlined,
                              label: 'Required video watch',
                              value:
                              '${course.certificateRequiredWatchPercentage.toStringAsFixed(0)}%',
                            ),
                          _InfoRow(
                            icon: Icons.star_outline_rounded,
                            label: 'Featured',
                            value: course.isFeatured ? 'Yes' : 'No',
                          ),
                          if (course.isFeatured)
                            _InfoRow(
                              icon: Icons.format_list_numbered_rounded,
                              label: 'Featured order',
                              value: course.featuredOrder.toString(),
                            ),
                          _InfoRow(
                            icon: Icons.description_outlined,
                            label: 'Description',
                            value: course.description,
                            isLast: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final narrow = constraints.maxWidth < 560;
                        final cardWidth = narrow
                            ? (constraints.maxWidth - 10) / 2
                            : (constraints.maxWidth - 20) / 3;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            SizedBox(
                              width: cardWidth,
                              child: _CourseQuickAction(
                                label: 'Edit course',
                                icon: Icons.edit_outlined,
                                primary: true,
                                onTap: busy ? null : () => editCourse(course),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _CourseQuickAction(
                                label: 'Preview course',
                                icon: Icons.visibility_outlined,
                                onTap: busy ? null : () => previewCourse(course),
                              ),
                            ),
                            SizedBox(
                              width: narrow ? constraints.maxWidth : cardWidth,
                              child: _CourseQuickAction(
                                label: course.isPublished
                                    ? 'Unpublish course'
                                    : 'Publish course',
                                icon: course.isPublished
                                    ? Icons.public_off_outlined
                                    : Icons.public_rounded,
                                danger: course.isPublished,
                                onTap: busy
                                    ? null
                                    : () => course.isPublished
                                    ? toggleStatus(course)
                                    : previewCourse(course),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    if (!course.isPublished)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: _CourseNotice(
                          icon: Icons.edit_note_outlined,
                          message:
                          'Draft: add subjects, chapters and lessons below. Add materials from the Materials section, then preview and publish when ready.',
                        ),
                      ),
                    _CourseCurriculumSection(course: course),
                    if (busy) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(
                        color: _CourseUi.primary,
                        backgroundColor: _CourseUi.mint,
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

String _courseInitials(String input) {
  final parts = input
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'C';
  if (parts.length == 1) {
    return parts.first.substring(0, parts.first.length.clamp(1, 2)).toUpperCase();
  }
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

// Side-by-side label & value row (eka samore ek)
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final displayValue = value.trim().isEmpty ? '—' : value.trim();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: _CourseUi.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: _CourseUi.mint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: _CourseUi.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                color: _CourseUi.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: SelectableText(
              displayValue,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: _CourseUi.navy,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseCurriculumSection extends ConsumerStatefulWidget {
  const _CourseCurriculumSection({required this.course});
  final Course course;

  @override
  ConsumerState<_CourseCurriculumSection> createState() =>
      _CourseCurriculumSectionState();
}

class _CourseCurriculumSectionState
    extends ConsumerState<_CourseCurriculumSection> {
  late Future<SubjectPage> subjectsFuture;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  void _loadSubjects() {
    subjectsFuture = ref
        .read(subjectRepositoryProvider)
        .list(courseUuid: widget.course.uuid);
  }

  Future<void> _addSubject() async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _AddSubjectDialog(courseUuid: widget.course.uuid),
    );
    if (added == true && mounted) {
      setState(_loadSubjects);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'CURRICULUM  •  Subjects, Chapters & Lessons',
          style: TextStyle(
            fontSize: 10,
            color: _CourseUi.muted,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Subjects & Curriculum',
          style: TextStyle(
            color: _CourseUi.navy,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final buttonWidth = (constraints.maxWidth - 10) / 2;
            return Row(
              children: [
                SizedBox(
                  width: buttonWidth,
                  child: _CourseQuickAction(
                    label: 'Add Subject',
                    icon: Icons.add_rounded,
                    primary: true,
                    onTap: _addSubject,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: buttonWidth,
                  child: _CourseQuickAction(
                    label: 'Add Video',
                    icon: Icons.video_call_outlined,
                    onTap: () async {
                      final created = await showCourseVideoUpload(
                        context,
                        courseUuid: widget.course.uuid,
                        courseName: widget.course.name,
                      );
                      if (created == true && mounted) {
                        AppToast.success('Video uploaded successfully.');
                      }
                    },
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        FutureBuilder<SubjectPage>(
          future: subjectsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator(
                color: _CourseUi.primary,
                backgroundColor: _CourseUi.mint,
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return AdminStateMessage(
                icon: Icons.error_outline_rounded,
                title: 'Could not load subjects',
                message: 'Please try again.',
                actionLabel: 'Retry',
                onAction: () => setState(_loadSubjects),
                isError: true,
              );
            }

            final subjects = snapshot.data!.results;
            if (subjects.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
                decoration: _CourseUi.cardDecoration,
                child: Column(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: _CourseUi.mint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.menu_book_outlined,
                        size: 25,
                        color: _CourseUi.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'No subjects in this course yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _CourseUi.navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Start organizing this course by adding its first subject.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _CourseUi.muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 158, maxWidth: 210),
                      child: _CourseQuickAction(
                        label: 'Add Subject',
                        icon: Icons.add_rounded,
                        primary: true,
                        onTap: _addSubject,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                for (final subject in subjects)
                  _SubjectCard(
                    subject: subject,
                    onReload: () => setState(_loadSubjects),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CourseQuickAction extends StatelessWidget {
  const _CourseQuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool primary;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final background =
    primary ? null : (danger ? const Color(0xFFFFECEC) : Colors.white);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Ink(
          height: 44,
          decoration: BoxDecoration(
            color: background,
            gradient: primary
                ? const LinearGradient(
              colors: [_CourseUi.deep, _CourseUi.primary, _CourseUi.aqua],
            )
                : null,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: primary
                  ? _CourseUi.primary
                  : (danger ? const Color(0xFFFFB1B1) : _CourseUi.border),
            ),
            boxShadow: primary
                ? [
              BoxShadow(
                color: _CourseUi.primary.withValues(alpha: 0.17),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: primary
                      ? Colors.white
                      : (danger ? const Color(0xFFD62828) : _CourseUi.navy),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      color: primary
                          ? Colors.white
                          : (danger ? const Color(0xFFD62828) : _CourseUi.navy),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectCard extends ConsumerStatefulWidget {
  const _SubjectCard({required this.subject, required this.onReload});
  final Subject subject;
  final VoidCallback onReload;

  @override
  ConsumerState<_SubjectCard> createState() => _SubjectCardState();
}

class _SubjectCardState extends ConsumerState<_SubjectCard> {
  late Future<ChapterPage> chaptersFuture;

  @override
  void initState() {
    super.initState();
    _loadChapters();
  }

  void _loadChapters() {
    chaptersFuture = ref
        .read(chapterRepositoryProvider)
        .list(subjectUuid: widget.subject.uuid);
  }

  Future<void> _addChapter() async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _AddChapterDialog(subjectUuid: widget.subject.uuid),
    );
    if (added == true && mounted) {
      setState(_loadChapters);
    }
  }

  Future<void> _editSubject() async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _AddSubjectDialog(
        courseUuid: '',
        subject: widget.subject,
      ),
    );
    if (updated == true && mounted) {
      widget.onReload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: _CourseUi.cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AdminIconTile(
                  icon: Icons.menu_book_rounded,
                  size: 40,
                  background: _CourseUi.mint,
                  foreground: _CourseUi.primary,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.subject.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: _CourseUi.navy,
                        ),
                      ),
                      if (widget.subject.code.isNotEmpty)
                        Text(
                          'Code: ${widget.subject.code}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: _CourseUi.muted,
                          ),
                        ),
                      if ((widget.subject.teacherName ?? '').isNotEmpty)
                        Text(
                          'Teacher: ${widget.subject.teacherName}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: _CourseUi.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 6,
              children: [
                TextButton.icon(
                  onPressed: _editSubject,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _CourseUi.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  onPressed: _addChapter,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Chapter'),
                ),
              ],
            ),
            if (widget.subject.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                widget.subject.description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _CourseUi.muted,
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1, color: _CourseUi.border),
            const SizedBox(height: 12),
            FutureBuilder<ChapterPage>(
              future: chaptersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator(
                    color: _CourseUi.primary,
                    backgroundColor: _CourseUi.mint,
                  );
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return const Text('Could not load chapters.');
                }
                final chapters = snapshot.data!.results;
                if (chapters.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'No chapters yet in this subject.',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: _CourseUi.muted,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final chapter in chapters)
                      _ChapterTile(
                        chapter: chapter,
                        onReload: () => setState(_loadChapters),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ChapterTile extends ConsumerStatefulWidget {
  const _ChapterTile({required this.chapter, required this.onReload});
  final Chapter chapter;
  final VoidCallback onReload;

  @override
  ConsumerState<_ChapterTile> createState() => _ChapterTileState();
}

class _ChapterTileState extends ConsumerState<_ChapterTile> {
  late Future<LessonPage> lessonsFuture;
  bool expanded = false;

  @override
  void initState() {
    super.initState();
    _loadLessons();
  }

  void _loadLessons() {
    lessonsFuture = ref
        .read(lessonRepositoryProvider)
        .list(chapterUuid: widget.chapter.uuid);
  }

  Future<void> _addLesson() async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _AddLessonDialog(chapterUuid: widget.chapter.uuid),
    );
    if (added == true && mounted) {
      setState(() {
        expanded = true;
        _loadLessons();
      });
    }
  }

  Future<void> _editChapter() async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _AddChapterDialog(
        subjectUuid: '',
        chapter: widget.chapter,
      ),
    );
    if (updated == true && mounted) {
      widget.onReload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FCF8),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _CourseUi.border),
      ),
      child: ExpansionTile(
        initiallyExpanded: expanded,
        leading: CircleAvatar(
          radius: 14,
          backgroundColor: _CourseUi.mint,
          child: Text(
            '${widget.chapter.sequence}',
            style: const TextStyle(
              fontSize: 12,
              color: _CourseUi.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          widget.chapter.title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: _CourseUi.navy,
          ),
        ),
        subtitle: widget.chapter.description.isNotEmpty
            ? Text(
          widget.chapter.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 18),
              onPressed: _editChapter,
              tooltip: 'Edit Chapter',
            ),
            IconButton(
              icon: const Icon(Icons.add_rounded, size: 18),
              onPressed: _addLesson,
              tooltip: 'Add Lesson',
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: FutureBuilder<LessonPage>(
              future: lessonsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator(
                    color: _CourseUi.primary,
                    backgroundColor: _CourseUi.mint,
                  );
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return const Text('Could not load lessons.');
                }
                final lessons = snapshot.data!.results;
                if (lessons.isEmpty) {
                  return const Text(
                    'No lessons yet in this chapter.',
                    style: TextStyle(fontStyle: FontStyle.italic),
                  );
                }
                return Column(
                  children: [
                    for (final lesson in lessons)
                      _LessonRow(
                        lesson: lesson,
                        onReload: () => setState(_loadLessons),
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
}

class _LessonRow extends ConsumerWidget {
  const _LessonRow({required this.lesson, required this.onReload});
  final Lesson lesson;
  final VoidCallback onReload;

  Future<void> _editLesson(BuildContext context, WidgetRef ref) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _AddLessonDialog(
        chapterUuid: '',
        lesson: lesson,
      ),
    );
    if (updated == true) {
      onReload();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(
            Icons.play_circle_outline_rounded,
            size: 19,
            color: _CourseUi.primary,
          ),
          const SizedBox(width: 8),
          Text(
            '${lesson.sequence}.',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(lesson.title)),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 16),
            onPressed: () => _editLesson(context, ref),
            tooltip: 'Edit Lesson',
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Dialogs for Curriculum ───────────────────────────

class _AddSubjectDialog extends ConsumerStatefulWidget {
  const _AddSubjectDialog({required this.courseUuid, this.subject});
  final String courseUuid;
  final Subject? subject;

  @override
  ConsumerState<_AddSubjectDialog> createState() => _AddSubjectDialogState();
}

class _AddSubjectDialogState extends ConsumerState<_AddSubjectDialog> {
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.subject?.name ?? '');
  late final code = TextEditingController(text: widget.subject?.code ?? '');
  late final desc =
  TextEditingController(text: widget.subject?.description ?? '');
  bool saving = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    code.dispose();
    desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving || !(formKey.currentState?.validate() ?? false)) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final repo = ref.read(subjectRepositoryProvider);
      if (widget.subject == null) {
        await repo.create(
          courseUuid: widget.courseUuid,
          name: name.text,
          code: code.text,
          description: desc.text,
        );
      } else {
        await repo.update(
          uuid: widget.subject!.uuid,
          name: name.text,
          code: code.text,
          description: desc.text,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not save subject.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.subject != null;
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _CourseUi.border),
      ),
      title: Text(
        isEdit ? 'Edit Subject' : 'Add Subject',
        style: const TextStyle(color: _CourseUi.navy, fontWeight: FontWeight.w800),
      ),
      content: Form(
        key: formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Subject Name *'),
                validator: (v) =>
                v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: code,
                decoration: const InputDecoration(labelText: 'Subject Code'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: desc,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                AdminErrorBanner(message: error!),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: saving
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : Text(isEdit ? 'Save Changes' : 'Add Subject'),
        ),
      ],
    );
  }
}

class _AddChapterDialog extends ConsumerStatefulWidget {
  const _AddChapterDialog({required this.subjectUuid, this.chapter});
  final String subjectUuid;
  final Chapter? chapter;

  @override
  ConsumerState<_AddChapterDialog> createState() => _AddChapterDialogState();
}

class _AddChapterDialogState extends ConsumerState<_AddChapterDialog> {
  final formKey = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.chapter?.title ?? '');
  late final desc =
  TextEditingController(text: widget.chapter?.description ?? '');
  late final sequence = TextEditingController(
      text: widget.chapter?.sequence.toString() ?? '1');
  bool saving = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    desc.dispose();
    sequence.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving || !(formKey.currentState?.validate() ?? false)) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final repo = ref.read(chapterRepositoryProvider);
      final seq = int.tryParse(sequence.text.trim()) ?? 1;
      if (widget.chapter == null) {
        await repo.create(
          subjectUuid: widget.subjectUuid,
          title: title.text,
          description: desc.text,
          sequence: seq,
        );
      } else {
        await repo.update(
          uuid: widget.chapter!.uuid,
          title: title.text,
          description: desc.text,
          sequence: seq,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not save chapter.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.chapter != null;
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _CourseUi.border),
      ),
      title: Text(
        isEdit ? 'Edit Chapter' : 'Add Chapter',
        style: const TextStyle(color: _CourseUi.navy, fontWeight: FontWeight.w800),
      ),
      content: Form(
        key: formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Chapter Title *'),
                validator: (v) =>
                v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: sequence,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Sequence Number'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: desc,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                AdminErrorBanner(message: error!),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: saving
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : Text(isEdit ? 'Save Changes' : 'Add Chapter'),
        ),
      ],
    );
  }
}

class _AddLessonDialog extends ConsumerStatefulWidget {
  const _AddLessonDialog({required this.chapterUuid, this.lesson});
  final String chapterUuid;
  final Lesson? lesson;

  @override
  ConsumerState<_AddLessonDialog> createState() => _AddLessonDialogState();
}

class _AddLessonDialogState extends ConsumerState<_AddLessonDialog> {
  final formKey = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.lesson?.title ?? '');
  late final desc =
  TextEditingController(text: widget.lesson?.description ?? '');
  late final sequence = TextEditingController(
      text: widget.lesson?.sequence.toString() ?? '1');
  bool saving = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    desc.dispose();
    sequence.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving || !(formKey.currentState?.validate() ?? false)) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final repo = ref.read(lessonRepositoryProvider);
      final seq = int.tryParse(sequence.text.trim()) ?? 1;
      if (widget.lesson == null) {
        await repo.create(
          chapterUuid: widget.chapterUuid,
          title: title.text,
          description: desc.text,
          sequence: seq,
        );
      } else {
        await repo.update(
          uuid: widget.lesson!.uuid,
          title: title.text,
          description: desc.text,
          sequence: seq,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not save lesson.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.lesson != null;
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _CourseUi.border),
      ),
      title: Text(
        isEdit ? 'Edit Lesson' : 'Add Lesson',
        style: const TextStyle(color: _CourseUi.navy, fontWeight: FontWeight.w800),
      ),
      content: Form(
        key: formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Lesson Title *'),
                validator: (v) =>
                v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: sequence,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Sequence Number'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: desc,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                AdminErrorBanner(message: error!),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: saving
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : Text(isEdit ? 'Save Changes' : 'Add Lesson'),
        ),
      ],
    );
  }
}

class _EditCourseDialog extends ConsumerStatefulWidget {
  const _EditCourseDialog({required this.course, required this.repository});
  final Course course;
  final CourseRepository repository;

  @override
  ConsumerState<_EditCourseDialog> createState() => _EditCourseDialogState();
}

class _EditCourseDialogState extends ConsumerState<_EditCourseDialog> {
  final key = GlobalKey<FormState>();

  late final name = TextEditingController(text: widget.course.name);
  late final code = TextEditingController(text: widget.course.code);
  late final description = TextEditingController(text: widget.course.description);
  late final price = TextEditingController(text: widget.course.price);
  late final durationMonths =
  TextEditingController(text: widget.course.durationMonths?.toString() ?? '');
  late final accessDays = TextEditingController(
      text: widget.course.accessDurationDays?.toString() ?? '');
  late final featuredOrder =
  TextEditingController(text: widget.course.featuredOrder.toString());
  late final certificateWatchPercentage = TextEditingController(
    text: widget.course.certificateRequiredWatchPercentage
        .toString()
        .replaceAll(RegExp(r'\.0$'), ''),
  );

  late String mode = widget.course.deliveryMode;

  List<AdminCourseCategory> categories = [];
  AdminCourseCategory? selectedCategory;
  bool categoryChanged = false;
  bool choosingCategory = false;

  late bool isActive = widget.course.isActive;
  late bool isFeatured = widget.course.isFeatured;
  late bool isCertificateEnabled = widget.course.isCertificateEnabled;

  bool loadingCategories = false;
  bool saving = false;
  String? error;
  String? categoryError;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    if (loadingCategories || saving) return;
    final repository = ref.read(courseCategoryRepositoryProvider);
    setState(() {
      loadingCategories = true;
      categoryError = null;
    });
    try {
      final all = <AdminCourseCategory>[];
      var nextPage = 1;
      var received = 0;
      while (true) {
        final response = await repository.list(page: nextPage);
        if (!mounted) return;
        all.addAll(response.results);
        received += response.results.length;
        if (response.results.isEmpty || received >= response.count) break;
        nextPage++;
      }
      if (!mounted) return;
      setState(() {
        final unique = {for (final item in all) item.uuid: item};
        categories = unique.values.where((item) => item.isActive).toList();
        if (selectedCategory == null && widget.course.categoryName != null) {
          try {
            selectedCategory = categories.firstWhere(
                  (c) => c.name == widget.course.categoryName,
            );
          } catch (_) {}
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => categoryError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => categoryError = 'Could not load course categories.');
      }
    } finally {
      if (mounted) setState(() => loadingCategories = false);
    }
  }

  Future<void> _addNewCategory() async {
    final newCat = await showDialog<AdminCourseCategory>(
      context: context,
      builder: (_) => const _CreateCategoryQuickDialog(),
    );
    if (newCat != null && mounted) {
      await loadCategories();
      setState(() {
        selectedCategory = categories.firstWhere(
              (c) => c.uuid == newCat.uuid,
          orElse: () => newCat,
        );
        categoryChanged = true;
      });
    }
  }

  String? validateInteger(String? value, {bool optional = false}) {
    final text = (value ?? '').trim();
    if (optional && text.isEmpty) return null;
    final number = int.tryParse(text);
    return number == null || number < 0 || number > 2147483647
        ? 'Enter a whole number from 0 to 2147483647'
        : null;
  }

  String? validatePrice(String? value) {
    final text = (value ?? '').trim();
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
      return 'Enter a non-negative price with up to 2 decimal places';
    }
    final whole = text.split('.').first.replaceFirst(RegExp(r'^0+'), '');
    return whole.length > 8 ? 'Maximum price is 99999999.99' : null;
  }

  String? validateCertificateWatchPercentage(String? value) {
    final percentage = double.tryParse((value ?? '').trim());
    if (percentage == null || percentage < 1 || percentage > 100) {
      return 'Enter a percentage from 1 to 100';
    }
    return null;
  }

  @override
  void dispose() {
    name.dispose();
    code.dispose();
    description.dispose();
    price.dispose();
    durationMonths.dispose();
    accessDays.dispose();
    featuredOrder.dispose();
    certificateWatchPercentage.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || loadingCategories) return;
    if (!(key.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() {
      saving = true;
      error = null;
    });

    try {
      final updated = await widget.repository.update(
        uuid: widget.course.uuid,
        name: name.text,
        code: code.text,
        description: description.text,
        price: price.text.trim(),
        deliveryMode: mode,
        categoryUuid: selectedCategory?.uuid,
        updateCategory: true,
        durationMonths: durationMonths.text.trim().isEmpty
            ? null
            : int.parse(durationMonths.text.trim()),
        accessDurationDays: accessDays.text.trim().isEmpty
            ? null
            : int.parse(accessDays.text.trim()),
        isActive: isActive,
        isPublished: widget.course.isPublished,
        isPurchasableOnline: widget.course.isPurchasableOnline,
        isFeatured: isFeatured,
        isCertificateEnabled: isCertificateEnabled,
        certificateRequiredWatchPercentage:
        certificateWatchPercentage.text.trim(),
        featuredOrder: isFeatured
            ? int.parse(featuredOrder.text.trim())
            : widget.course.featuredOrder,
      );

      if (!mounted) return;
      setState(() => saving = false);
      Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not update course. Please try again.');
      }
    } finally {
      if (mounted && saving) setState(() => saving = false);
    }
  }

  Widget categoryField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey(
                    'cat_edit_${categories.length}_${selectedCategory?.uuid}'),
                value: categories.any((c) => c.uuid == selectedCategory?.uuid)
                    ? selectedCategory?.uuid
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Course Category',
                ),
                items: categories
                    .map(
                      (category) => DropdownMenuItem<String>(
                    value: category.uuid,
                    child: Text(
                      category.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                    .toList(),
                onChanged: saving || loadingCategories
                    ? null
                    : (value) {
                  setState(() {
                    selectedCategory = value == null
                        ? null
                        : categories.firstWhere((c) => c.uuid == value);
                    categoryChanged = true;
                  });
                },
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: saving || loadingCategories ? null : _addNewCategory,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('New'),
            ),
          ],
        ),
        if (loadingCategories) const LinearProgressIndicator(),
        if (categoryError != null) ...[
          const SizedBox(height: 8),
          AdminErrorBanner(message: categoryError!),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: saving ? null : loadCategories,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry categories'),
            ),
          ),
        ],
        if (selectedCategory != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: saving || loadingCategories
                  ? null
                  : () => setState(() {
                selectedCategory = null;
                categoryChanged = true;
              }),
              child: const Text('Clear category'),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AdminFormDialog(
      icon: Icons.edit_outlined,
      title: 'Edit course',
      subtitle: 'Update this course’s information.',
      onClose: saving ? null : () => Navigator.of(context).pop(),
      body: IgnorePointer(
        ignoring: saving,
        child: Form(
          key: key,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                enabled: !saving,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Course name'),
                validator: requiredField,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: code,
                enabled: !saving,
                maxLength: 50,
                decoration: const InputDecoration(labelText: 'Course code'),
                validator: requiredField,
              ),
              const SizedBox(height: 10),
              categoryField(),
              const SizedBox(height: 10),
              TextFormField(
                controller: description,
                enabled: !saving,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: durationMonths,
                enabled: !saving,
                validator: (value) => validateInteger(value, optional: true),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration (Months)',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: accessDays,
                enabled: !saving,
                validator: (value) => validateInteger(value, optional: true),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Student Access Duration (Days)',
                  hintText: 'Example: 180',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: price,
                enabled: !saving,
                decoration: const InputDecoration(labelText: 'Price (₹)'),
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                validator: validatePrice,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: mode,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Delivery mode'),
                items: const [
                  DropdownMenuItem(value: 'ONLINE', child: Text('Online')),
                  DropdownMenuItem(value: 'OFFLINE', child: Text('Offline')),
                  DropdownMenuItem(value: 'HYBRID', child: Text('Hybrid')),
                ],
                onChanged: saving
                    ? null
                    : (value) => setState(() => mode = value ?? mode),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: isActive,
                onChanged: saving
                    ? null
                    : (value) {
                  setState(() {
                    isActive = value;
                  });
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable Course Certificate'),
                subtitle: const Text(
                  'Set the minimum video-watch progress required for certificate eligibility.',
                ),
                value: isCertificateEnabled,
                onChanged: saving
                    ? null
                    : (value) {
                  setState(() {
                    isCertificateEnabled = value;
                  });
                },
              ),
              if (isCertificateEnabled) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: certificateWatchPercentage,
                  enabled: !saving,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  validator: validateCertificateWatchPercentage,
                  decoration: const InputDecoration(
                    labelText: 'Required video watch percentage',
                    hintText: 'Example: 85',
                    suffixText: '%',
                  ),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Featured Course'),
                value: isFeatured,
                onChanged: saving
                    ? null
                    : (value) {
                  setState(() {
                    isFeatured = value;
                  });
                },
              ),
              if (isFeatured) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: featuredOrder,
                  enabled: !saving,
                  validator: validateInteger,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Featured Order',
                    hintText: '0 = first priority',
                  ),
                ),
              ],
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        GradientButton(
          label: 'Save changes',
          icon: Icons.check_rounded,
          loading: saving,
          onPressed: saving || loadingCategories ? null : save,
        ),
      ],
    ),
  );
}

class _CreateCategoryQuickDialog extends ConsumerStatefulWidget {
  const _CreateCategoryQuickDialog();

  @override
  ConsumerState<_CreateCategoryQuickDialog> createState() =>
      __CreateCategoryQuickDialogState();
}

class __CreateCategoryQuickDialogState
    extends ConsumerState<_CreateCategoryQuickDialog> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final descController = TextEditingController();
  bool saving = false;
  String? error;

  @override
  void dispose() {
    nameController.dispose();
    descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving || !(formKey.currentState?.validate() ?? false)) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final created = await ref.read(courseCategoryRepositoryProvider).create(
        name: nameController.text,
        description: descController.text,
      );
      if (mounted) Navigator.of(context).pop(created);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not create category.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _CourseUi.border),
      ),
      title: const Text(
        'Add Course Category',
        style: TextStyle(color: _CourseUi.navy, fontWeight: FontWeight.w800),
      ),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Category Name *'),
              validator: (v) =>
              v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              AdminErrorBanner(message: error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: saving
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Text('Save Category'),
        ),
      ],
    );
  }
}

String? requiredField(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;

class _CourseUi {
  static const deep = Color(0xFF007D69);
  static const primary = Color(0xFF009E87);
  static const aqua = Color(0xFF25C4A4);
  static const mint = Color(0xFFDDF8EB);
  static const navy = Color(0xFF173D36);
  static const muted = Color(0xFF58786F);
  static const background = Color(0xFFF0FAF5);
  static const border = Color(0xFFCEE9DE);

  static BoxDecoration cardDecoration = BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Colors.white, Color(0xFFF3FCF7)],
    ),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: deep.withValues(alpha: 0.05),
        blurRadius: 16,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

class _CourseHeroBadge extends StatelessWidget {
  const _CourseHeroBadge({
    required this.label,
    required this.icon,
    this.iconSize = 13,
  });
  final String label;
  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: iconSize, color: Colors.white),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
      ],
    ),
  );
}

class _CourseOverviewSummary extends StatelessWidget {
  const _CourseOverviewSummary({
    required this.fee,
    required this.delivery,
    required this.access,
  });
  final String fee;
  final String delivery;
  final String access;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
    decoration: _CourseUi.cardDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _CourseUi.mint,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                size: 18,
                color: _CourseUi.primary,
              ),
            ),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Course Overview',
                style: TextStyle(
                  color: _CourseUi.navy,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, color: _CourseUi.border),
        const SizedBox(height: 11),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _CourseOverviewValue(
                label: 'Fee',
                value: fee,
                color: _CourseUi.primary,
              ),
            ),
            Container(height: 35, width: 1, color: _CourseUi.border),
            Expanded(
              child: _CourseOverviewValue(
                label: 'Delivery',
                value: delivery,
                color: const Color(0xFF8066BA),
              ),
            ),
            Container(height: 35, width: 1, color: _CourseUi.border),
            Expanded(
              child: _CourseOverviewValue(
                label: 'Access',
                value: access,
                color: const Color(0xFF16825B),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _CourseOverviewValue extends StatelessWidget {
  const _CourseOverviewValue({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3),
    child: Column(
      children: [
        SizedBox(
          height: 22,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _CourseUi.muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _CourseSectionHeading extends StatelessWidget {
  const _CourseSectionHeading({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: _CourseUi.primary, size: 21),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _CourseUi.navy,
                fontSize: 17,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(color: _CourseUi.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ],
  );
}

class _CourseNotice extends StatelessWidget {
  const _CourseNotice({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _CourseUi.mint,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _CourseUi.border),
    ),
    child: Row(
      children: [
        Icon(icon, color: _CourseUi.deep, size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: _CourseUi.deep,
              fontSize: 12.5,
              height: 1.38,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
