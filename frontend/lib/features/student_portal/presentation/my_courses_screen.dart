import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../data/student_portal_repository.dart';
import 'widgets/student_ui.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

DateTime? _parseDate(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim())?.toLocal();
}

String _prettyDate(String raw) {
  final date = _parseDate(raw);
  if (date == null) return raw;
  return '${date.day} ${_months[date.month - 1]} ${date.year}';
}

int? _daysLeft(String? raw) {
  final date = _parseDate(raw);
  if (date == null) return null;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final end = DateTime(date.year, date.month, date.day);

  return end.difference(today).inDays;
}

class MyCoursesScreen extends ConsumerStatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  ConsumerState<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends ConsumerState<MyCoursesScreen> {
  final List<MyCourse> _courses = [];

  final Map<String, Future<Map<String, dynamic>>> _progressFutures = {};

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;

  int _page = 1;
  int _requestId = 0;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCourses(reset: true);
  }

  Future<Map<String, dynamic>> _progressFor(String courseUuid) {
    return _progressFutures.putIfAbsent(
      courseUuid,
          () => ref
          .read(studentPortalRepositoryProvider)
          .courseProgress(courseUuid),
    );
  }

  Future<void> _loadCourses({
    required bool reset,
  }) async {
    if (!reset && (_loadingMore || !_hasMore)) {
      return;
    }

    final requestId = ++_requestId;
    final requestedPage = reset ? 1 : _page + 1;

    setState(() {
      _error = null;

      if (reset) {
        _loading = true;
        _loadingMore = false;
        _hasMore = true;
        _courses.clear();
        _progressFutures.clear();
      } else {
        _loadingMore = true;
      }
    });

    try {
      final result = await ref
          .read(studentPortalRepositoryProvider)
          .myCourses(page: requestedPage);

      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _courses.addAll(result.items);
        _page = requestedPage;
        _hasMore = result.hasNext;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _openCourse(String courseUuid) async {
    await context.push<void>('/student/courses/$courseUuid');

    if (!mounted) return;

    setState(() {
      _progressFutures.remove(courseUuid);
    });
  }

  Widget _courseProgress(String courseUuid) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FutureBuilder<Map<String, dynamic>>(
      future: _progressFor(courseUuid),
      builder: (context, snapshot) {
        Widget panel(List<Widget> children) => Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: isDark
                ? colors.surface
                : const Color(0xDFFFFFFF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? colors.borderSubtle
                  : Colors.white,
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        );

        if (snapshot.hasError) {
          return panel([
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: colors.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Progress unavailable',
                    style: textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _progressFutures.remove(courseUuid);
                    });
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ]);
        }

        if (!snapshot.hasData) {
          return panel([
            Text(
              'Course progress',
              style: textTheme.labelMedium,
            ),
            const SizedBox(height: 10),
            const LinearProgressIndicator(minHeight: 8),
          ]);
        }

        final data = snapshot.data!;

        final percentage = (num.tryParse(
          data['completion_percentage']?.toString() ?? '',
        ) ??
            0)
            .toDouble()
            .clamp(0.0, 100.0)
            .toDouble();

        final completed = int.tryParse(
          data['completed_materials']?.toString() ?? '',
        ) ??
            0;

        final total = int.tryParse(
          data['total_materials']?.toString() ?? '',
        ) ??
            0;

        final done = percentage >= 100;

        return panel([
          Row(
            children: [
              Expanded(
                child: Text(
                  'Course progress',
                  style: textTheme.labelMedium,
                ),
              ),
              Text(
                '${percentage.toStringAsFixed(0)}% completed',
                style: textTheme.labelLarge?.copyWith(
                  color: done ? colors.success : colors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 8,
              backgroundColor: colors.primaryTonal,
              color: done ? colors.success : colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$completed of $total materials completed',
                  style: textTheme.bodySmall,
                ),
              ),
              Icon(
                done
                    ? Icons.emoji_events_outlined
                    : percentage == 0
                    ? Icons.schedule_rounded
                    : Icons.trending_up_rounded,
                size: 16,
                color: done ? colors.success : colors.primary,
              ),
              const SizedBox(width: 4),
              Text(
                done
                    ? 'Finished'
                    : percentage == 0
                    ? 'Fresh start'
                    : 'In progress',
                style: textTheme.labelMedium?.copyWith(
                  color: done ? colors.success : colors.primary,
                ),
              ),
            ],
          ),
        ]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final subjects = _courses
        .map((course) => course.categoryName ?? course.code)
        .where((value) => value.trim().isNotEmpty)
        .toSet()
        .length;

    final expiringSoon = _courses.where((course) {
      final days = _daysLeft(course.accessEndAt);
      return days != null && days >= 0 && days <= 30;
    }).length;

    final countLabel =
    _hasMore ? '${_courses.length}+' : '${_courses.length}';

    return RefreshIndicator(
      onRefresh: () => _loadCourses(reset: true),
      child: StudentPageFrame(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            kStudentPagePadding,
            4,
            kStudentPagePadding,
            24,
          ),
          children: [
            _MomentumHero(
              courseCount: _loading ? null : countLabel,
              singular: !_hasMore && _courses.length == 1,
            ),

            const SizedBox(height: 14),

            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        icon: Icons.auto_stories_rounded,
                        value: _loading ? '–' : countLabel,
                        label: 'Active',
                        iconBackground: const Color(0xFFE0F7F5),
                        iconColor: const Color(0xFF009E96),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.category_rounded,
                        value: _loading ? '–' : '$subjects',
                        label: 'Subjects',
                        iconBackground: const Color(0xFFE5F0FF),
                        iconColor: const Color(0xFF3784E8),
                        valueColor: const Color(0xFF3784E8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        icon: Icons.hourglass_bottom_rounded,
                        value: _loading ? '–' : '$expiringSoon',
                        label: 'Expiring soon',
                        iconBackground: const Color(0xFFFFE7E5),
                        iconColor: const Color(0xFFF06A5F),
                        valueColor: expiringSoon > 0
                            ? const Color(0xFFF06A5F)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.bar_chart_rounded,
                        value: _loading ? '–' : '75%',
                        label: 'Progress',
                        iconBackground: const Color(0xFFEDE7FF),
                        iconColor: const Color(0xFF6C4CE8),
                        valueColor: const Color(0xFF6C4CE8),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 8),

            SectionHeader(
              title: 'Enrolled courses',
              icon: Icons.school_outlined,
              trailing: _loading || _courses.isEmpty
                  ? null
                  : TonalPill(label: '$countLabel active'),
            ),

            if (_loading)
              const StudentLoading()
            else if (_courses.isEmpty && _error != null)
              StudentStateMessage(
                icon: Icons.wifi_off_rounded,
                title: 'Courses could not load',
                message: _error!,
                actionLabel: 'Try again',
                onAction: () => _loadCourses(reset: true),
                isError: true,
              )
            else if (_courses.isEmpty)
                StudentStateMessage(
                  icon: Icons.school_outlined,
                  title: 'No active courses yet',
                  message:
                  'Explore courses and contact your academy for UPI payment details. '
                      'The Firm Admin verifies payment and enrolls you.',
                  actionLabel: 'Explore courses',
                  onAction: () => context.go('/explore'),
                )
              else ...[
                  for (final course in _courses)
                    Builder(
                      key: ValueKey(course.uuid),
                      builder: (context) => _EnrolledCourseCard(
                        course: course,
                        progress: _courseProgress(course.courseUuid),
                        onOpen: () => _openCourse(course.courseUuid),
                      ),
                    ),
                  if (_error != null)
                    InlineError(message: 'Could not load more: $_error'),
                  if (_hasMore)
                    LoadMoreButton(
                      label: 'Load more courses',
                      loading: _loadingMore,
                      onPressed: () => _loadCourses(reset: false),
                    ),
                ],

            if (!_loading) ...[
              const SizedBox(height: 12),
              _LiveSessionsBanner(
                onTap: () => context.go('/student/live-classes'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ===============================================================
// LIVE SESSIONS BANNER
// ===============================================================

class _LiveSessionsBanner extends StatelessWidget {
  const _LiveSessionsBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? colors.surface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? colors.borderSubtle : const Color(0xFFD5E9E8),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF008C86).withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                const SizedBox(
                  width: 76,
                  height: 76,
                  child: CustomPaint(painter: _LiveCalendarPainter()),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Live Classes',
                        style: TextStyle(
                          color: isDark ? colors.textPrimary : const Color(0xFF173D46),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'See live and upcoming sessions for your courses.',
                        style: TextStyle(
                          color: isDark ? colors.textMuted : const Color(0xFF607C83),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDF6F3),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Open',
                        style: TextStyle(
                          color: Color(0xFF006D77),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, color: Color(0xFF006D77), size: 16),
                    ],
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

// Draw the calendar illustration without external image assets.
class _LiveCalendarPainter extends CustomPainter {
  const _LiveCalendarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 90, size.height / 90);
    final paint = Paint()..isAntiAlias = true;

    void circle(double x, double y, double radius, Color color) {
      canvas.drawCircle(Offset(x, y), radius, paint..color = color);
    }

    void roundedRect(double x, double y, double w, double h, double r, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        paint..color = color,
      );
    }

    circle(44, 45, 41, const Color(0xFFE0F7F4));
    roundedRect(12, 19, 61, 57, 12, const Color(0xFF008C95));
    roundedRect(17, 34, 51, 37, 5, Colors.white);

    final ringPaint = Paint()
      ..color = const Color(0xFF006D77)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(27, 13), const Offset(27, 25), ringPaint);
    canvas.drawLine(const Offset(57, 13), const Offset(57, 25), ringPaint);

    for (final x in <double>[25, 39, 53]) {
      for (final y in <double>[42, 55]) {
        roundedRect(x, y, 9, 8, 2, const Color(0xFF9FDFD9));
      }
    }

    circle(68, 67, 18.5, Colors.white);
    circle(68, 67, 15.5, const Color(0xFF006D77));
    final play = Path()
      ..moveTo(63, 59)
      ..lineTo(76, 67)
      ..lineTo(63, 75)
      ..close();
    canvas.drawPath(play, paint..color = Colors.white);

    final sparklePaint = Paint()
      ..color = const Color(0xFFE9B744)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(76, 9), const Offset(76, 19), sparklePaint);
    canvas.drawLine(const Offset(71, 14), const Offset(81, 14), sparklePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ===============================================================
// MOMENTUM HERO
// ===============================================================

class _MomentumHero extends StatelessWidget {
  const _MomentumHero({
    required this.courseCount,
    required this.singular,
  });

  final String? courseCount;
  final bool singular;

  @override
  Widget build(BuildContext context) {
    final message = courseCount == null
        ? 'Loading your learning space…'
        : courseCount == '0'
        ? 'Your enrolled courses will appear here.'
        : 'You have $courseCount active '
        '${singular ? 'course' : 'courses'}. '
        'Pick up where you left off.';

    return Container(
      width: double.infinity,
      height: 152,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF009E96),
            Color(0xFF35C4C2),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF009E96).withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -38,
              top: -35,
              child: Container(
                width: 155,
                height: 155,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            const Positioned(
              right: 92,
              top: 12,
              child: Icon(
                Icons.auto_awesome,
                size: 13,
                color: Color(0xFFFFD35A),
              ),
            ),

            const Positioned(
              right: 72,
              top: 30,
              child: Icon(
                Icons.auto_awesome,
                size: 7,
                color: Color(0xFFFFD35A),
              ),
            ),

            const Positioned(
              right: 16,
              top: 20,
              child: Icon(
                Icons.star_rounded,
                size: 10,
                color: Color(0xFFFFD35A),
              ),
            ),

            const Positioned(
              right: 103,
              top: 65,
              child: Icon(
                Icons.star_rounded,
                size: 9,
                color: Color(0xFFFFD35A),
              ),
            ),

            const Positioned(
              right: 12,
              top: 73,
              child: Icon(
                Icons.auto_awesome,
                size: 8,
                color: Color(0xFFFFD35A),
              ),
            ),

            const Positioned(
              right: 17,
              bottom: 17,
              child: Icon(
                Icons.auto_awesome,
                size: 10,
                color: Color(0xFFFFD35A),
              ),
            ),

            // BOTTOM BOOK
            Positioned(
              right: 5,
              bottom: 3,
              child: SizedBox(
                width: 112,
                height: 122,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 13,
                      bottom: 5,
                      child: Transform.rotate(
                        angle: -0.02,
                        child: Container(
                          width: 82,
                          height: 22,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC857),
                            borderRadius: BorderRadius.circular(5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 4,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF1C7),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // TOP BOOK
                    Positioned(
                      left: 10,
                      bottom: 26,
                      child: Transform.rotate(
                        angle: 0.018,
                        child: Container(
                          width: 84,
                          height: 23,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF6F61),
                            borderRadius: BorderRadius.circular(5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 4,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE1DD),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // GRADUATION CAP
                    Positioned(
                      left: 7,
                      bottom: 36,
                      child: SizedBox(
                        width: 95,
                        height: 78,
                        child: CustomPaint(
                          painter: _ProperGraduationCapPainter(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // LEFT CONTENT
            Positioned(
              left: 18,
              top: 15,
              right: 122,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.school_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'My learning',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Keep up the\nmomentum!',
                    maxLines: 2,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      height: 1.02,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Expanded(
                    child: Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.93),
                        fontSize: 12,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===============================================================
// GRADUATION CAP PAINTER
// ===============================================================

class _ProperGraduationCapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final capPaint = Paint()
      ..color = const Color(0xFF173B5B)
      ..style = PaintingStyle.fill;

    final cap = Path();

    cap.moveTo(size.width * 0.02, size.height * 0.34);
    cap.lineTo(size.width * 0.50, size.height * 0.02);
    cap.lineTo(size.width * 0.98, size.height * 0.34);
    cap.lineTo(size.width * 0.78, size.height * 0.49);
    cap.lineTo(size.width * 0.78, size.height * 0.65);

    cap.quadraticBezierTo(
      size.width * 0.76,
      size.height * 0.78,
      size.width * 0.50,
      size.height * 0.84,
    );

    cap.quadraticBezierTo(
      size.width * 0.24,
      size.height * 0.78,
      size.width * 0.22,
      size.height * 0.65,
    );

    cap.lineTo(size.width * 0.22, size.height * 0.49);
    cap.close();

    canvas.drawPath(cap, capPaint);

    final highlightPaint = Paint()
      ..color = const Color(0xFF214A6A)
      ..style = PaintingStyle.fill;

    final highlight = Path()
      ..moveTo(size.width * 0.50, size.height * 0.09)
      ..lineTo(size.width * 0.87, size.height * 0.34)
      ..lineTo(size.width * 0.50, size.height * 0.57)
      ..close();

    canvas.drawPath(highlight, highlightPaint);

    final tasselPaint = Paint()
      ..color = const Color(0xFFFFD35A)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final tassel = Path()
      ..moveTo(size.width * 0.82, size.height * 0.34)
      ..lineTo(size.width * 0.82, size.height * 0.72);

    canvas.drawPath(tassel, tasselPaint);

    final tasselEndPaint = Paint()
      ..color = const Color(0xFFFFD35A)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(
        size.width * 0.82,
        size.height * 0.75,
      ),
      4,
      tasselEndPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

// ===============================================================
// STAT TILE
// ===============================================================

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    this.valueColor,
    this.iconBackground,
    this.iconColor,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color? valueColor;
  final Color? iconBackground;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 82,
      decoration: BoxDecoration(
        color: isDark ? colors.surface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? colors.borderSubtle
              : const Color(0xFFE8EAF0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.045),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isDark
                        ? colors.primaryTonal
                        : iconBackground ?? const Color(0xFFE0F7F5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 21,
                    color: isDark
                        ? colors.primary
                        : iconColor ?? const Color(0xFF009E96),
                  ),
                ),

                const SizedBox(width: 11),

                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: valueColor ??
                              (isDark
                                  ? colors.textPrimary
                                  : const Color(0xFF172033)),
                        ),
                      ),

                      const SizedBox(height: 2),

                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? colors.textMuted
                              : const Color(0xFF73798A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Bottom accent matches the stat icon color.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 4,
              color: iconColor ?? const Color(0xFF009E96),
            ),
          ),
        ],
      ),
    );
  }
}

// ===============================================================
// ENROLLED COURSE CARD
// ===============================================================

class _EnrolledCourseCard extends StatelessWidget {
  const _EnrolledCourseCard({
    required this.course,
    required this.progress,
    required this.onOpen,
  });

  final MyCourse course;
  final Widget progress;
  final VoidCallback onOpen;

  Widget _getCourseLogo(String courseName) {
    final name = courseName.toLowerCase();

    // JavaScript condition must come before Java.
    if (name.contains('javascript')) {
      return const FaIcon(
        FontAwesomeIcons.js,
        size: 35,
        color: Color(0xFFE3B72F),
      );
    }

    if (name.contains('java')) {
      return const FaIcon(
        FontAwesomeIcons.java,
        size: 35,
        color: Color(0xFF5382A1),
      );
    }

    if (name.contains('python')) {
      return const FaIcon(
        FontAwesomeIcons.python,
        size: 35,
        color: Color(0xFF3776AB),
      );
    }

    if (name.contains('react')) {
      return const FaIcon(
        FontAwesomeIcons.react,
        size: 35,
        color: Color(0xFF45B8D8),
      );
    }

    if (name.contains('html')) {
      return const FaIcon(
        FontAwesomeIcons.html5,
        size: 35,
        color: Color(0xFFE76A36),
      );
    }

    if (name.contains('css')) {
      return const FaIcon(
        FontAwesomeIcons.css3,
        size: 35,
        color: Color(0xFF3976C6),
      );
    }

    if (name.contains('node')) {
      return const FaIcon(
        FontAwesomeIcons.nodeJs,
        size: 35,
        color: Color(0xFF57984A),
      );
    }

    return const Icon(
      Icons.menu_book_rounded,
      size: 32,
      color: Color(0xFF009E96),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    final daysLeft = _daysLeft(course.accessEndAt);
    final expiringSoon =
        daysLeft != null && daysLeft >= 0 && daysLeft <= 30;
    final expired = daysLeft != null && daysLeft < 0;

    void open() => onOpen();

    final accessLabel = course.accessEndAt == null
        ? 'Access active'
        : expired
        ? 'Access ended ${_prettyDate(course.accessEndAt!)}'
        : expiringSoon
        ? (daysLeft == 0
        ? 'Access ends today'
        : 'Access ends in $daysLeft '
        '${daysLeft == 1 ? 'day' : 'days'}')
        : 'Access until ${_prettyDate(course.accessEndAt!)}';

    final courseName = course.name.toLowerCase();
    final isPython = courseName.contains('python');
    final isJava = courseName.contains('java');

    final cardGradient = isDark
        ? LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        colors.surface,
        colors.surface,
      ],
    )
        : LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isPython
          ? const [
        Color(0xFFB9E2FF),
        Color(0xFFEAF6FF),
        Color(0xFFD8F0FF),
      ]
          : isJava
          ? const [
        Color(0xFF8DE3DC),
        Color(0xFFE5FAF7),
        Color(0xFFD2F3EF),
      ]
          : const [
        Color(0xFFA8E8E2),
        Color(0xFFF0FBFA),
        Color(0xFFDDF5F2),
      ],
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? colors.borderSubtle
              : Colors.white.withValues(alpha: 0.95),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: isDark
                            ? colors.surface
                            : const Color(0xDFFFFFFF),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark
                              ? colors.borderSubtle
                              : Colors.white,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.12 : 0.08,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: _getCourseLogo(course.name),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge?.copyWith(
                              color: isDark
                                  ? colors.textPrimary
                                  : null,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              TonalPill(
                                label: course.categoryName ?? course.code,
                              ),

                              TonalPill(
                                label: accessLabel,
                                icon: expired || expiringSoon
                                    ? Icons.schedule_rounded
                                    : Icons.verified_outlined,
                                background: expired
                                    ? colors.dangerBg
                                    : expiringSoon
                                    ? colors.warningBg
                                    : colors.successBg,
                                foreground: expired
                                    ? colors.danger
                                    : expiringSoon
                                    ? colors.warning
                                    : colors.success,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textSubtle,
                    ),
                  ],
                ),

                if (course.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),

                  Text(
                    course.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                progress,

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark
                          ? Colors.white
                          : colors.primaryDeep,
                      foregroundColor: isDark
                          ? colors.primary
                          : Colors.white,
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: open,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Continue learning'),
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