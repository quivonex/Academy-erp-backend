import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/status_pill.dart';
import '../../courses/data/course.dart';
import '../../courses/data/course_repository.dart';
import '../../students/data/student.dart';
import '../../students/data/student_repository.dart';
import '../data/enrollment.dart';
import '../data/enrollment_repository.dart';

class EnrollmentsListScreen extends ConsumerStatefulWidget {
  const EnrollmentsListScreen({
    super.key,
  });

  @override
  ConsumerState<EnrollmentsListScreen> createState() =>
      _EnrollmentsListScreenState();
}

class _EnrollmentsListScreenState
    extends ConsumerState<EnrollmentsListScreen> {
  final searchController = TextEditingController();
  late Future<EnrollmentPage> result;
  String search = '';
  String statusFilter = 'ALL'; // ALL | ACTIVE | EXPIRING
  int page = 1;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    result = ref
        .read(
      enrollmentManagementRepositoryProvider,
    )
        .list(
      page: page,
    );
  }

  void refresh() {
    setState(reload);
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

  Future<void> addEnrollment() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const _CreateEnrollmentDialog(),
    );

    if (created == true && mounted) {
      setState(() {
        page = 1;
        reload();
      });
    }
  }

  Future<void> _openBulk() async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => const _BulkEnrollmentDialog(),
    );
    if (done == true && mounted) {
      setState(() {
        page = 1;
        reload();
      });
    }
  }

  String _date(DateTime? value) {
    if (value == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final d = value.toLocal();
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  bool _isExpiringSoon(Enrollment e, DateTime now) {
    final end = e.accessEndAt;
    return end != null &&
        end.isAfter(now) &&
        end.difference(now).inDays <= 30;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _EnrollmentPalette.teal,
          primary: _EnrollmentPalette.teal,
          secondary: _EnrollmentPalette.aqua,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: _EnrollmentPalette.background,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _EnrollmentPalette.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _EnrollmentPalette.teal, width: 1.5),
          ),
        ),
      ),
      child: Container(
        color: _EnrollmentPalette.background,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: FutureBuilder<EnrollmentPage>(
                future: result,
                builder: (context, snapshot) {
                  final state = adminFutureState(
                    snapshot,
                    noun: 'enrollments',
                    onRetry: refresh,
                  );
                  final data = snapshot.data;
                  final rows = data?.results ?? const <Enrollment>[];
                  final active =
                      rows.where((e) => e.status.toUpperCase() == 'ACTIVE').length;
                  final now = DateTime.now();
                  final endingSoon =
                      rows.where((e) => _isExpiringSoon(e, now)).length;
                  final coursesSet = rows
                      .map((e) => e.courseName.trim().isNotEmpty
                      ? e.courseName.trim()
                      : e.courseCode.trim())
                      .where((v) => v.isNotEmpty)
                      .toSet();
                  final coursesCount = rows.map((e) => e.courseCode).toSet().length;
                  final coursesCaption = coursesSet.isEmpty
                      ? 'On this page'
                      : coursesSet.take(1).join(', ');
                  final activePct = data == null || rows.isEmpty
                      ? null
                      : '${(active * 100 / rows.length).round()}% active';
                  final totalPages = data == null || data.count == 0
                      ? 1
                      : ((data.count - 1) ~/ 20) + 1;

                  final query = search.trim().toLowerCase();
                  final filteredRows = rows.where((e) {
                    final matchesFilter = switch (statusFilter) {
                      'ACTIVE' => e.status.toUpperCase() == 'ACTIVE',
                      'EXPIRING' => _isExpiringSoon(e, now),
                      _ => true,
                    };
                    if (!matchesFilter) return false;
                    if (query.isEmpty) return true;
                    return e.studentName.toLowerCase().contains(query) ||
                        e.admissionNumber.toLowerCase().contains(query) ||
                        e.courseName.toLowerCase().contains(query) ||
                        e.courseCode.toLowerCase().contains(query);
                  }).toList();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 22),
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
                                _EnrollmentPalette.darkTeal,
                                _EnrollmentPalette.teal,
                                _EnrollmentPalette.aqua,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: _EnrollmentPalette.teal.withValues(alpha: 0.17),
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
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Enrollments',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Manage student course access',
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
                                    icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
                                    ),
                                    child: Text(
                                      '${data != null ? active.toString() : '…'} active',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12),
                                    ),
                                  ),
                                  const Spacer(),
                                  FilledButton.icon(
                                    onPressed: addEnrollment,
                                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                                    label: const Text('Enroll Student'),
                                    style: FilledButton.styleFrom(
                                      foregroundColor: _EnrollmentPalette.darkTeal,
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

                      // 2. QUICK ACTIONS
                      Row(
                        children: [
                          Expanded(child: _QuickActionChip(
                            icon: Icons.group_add_outlined,
                            label: 'Bulk assign',
                            compact: true,
                            onTap: _openBulk,
                          )),
                          const SizedBox(width: 8),
                          Expanded(child: _QuickActionChip(
                            icon: Icons.video_library_outlined,
                            label: 'Chapter video access',
                            compact: true,
                            onTap: () async {
                              final granted = await context.push<bool>('/enrollments/video-access');
                              if (granted == true && mounted) refresh();
                            },
                          )),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // 3. KPI GRID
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
                                child: _EnrollmentStatCard(
                                  label: 'Total enrollments',
                                  value: data == null ? '…' : '${data.count}',
                                  caption: 'Academy records',
                                  showDot: true,
                                  dotColor: const Color(0xFF009E87),
                                  icon: Icons.how_to_reg_outlined,
                                  iconColor: const Color(0xFF009E87),
                                  iconBg: const Color(0xFFDDF8EB),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _EnrollmentStatCard(
                                  label: 'Active on page',
                                  value: data == null ? '…' : '$active',
                                  caption: activePct ?? 'Live status',
                                  captionColor: const Color(0xFF059669),
                                  showDot: true,
                                  dotColor: const Color(0xFF059669),
                                  icon: Icons.verified_rounded,
                                  iconColor: const Color(0xFF059669),
                                  iconBg: const Color(0xFFECFDF5),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _EnrollmentStatCard(
                                  label: 'Ending ≤ 30 days',
                                  value: data == null ? '…' : '$endingSoon',
                                  caption: 'On this page',
                                  icon: Icons.hourglass_bottom_rounded,
                                  iconColor: const Color(0xFFEA580C),
                                  iconBg: const Color(0xFFFFEDD5),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _EnrollmentStatCard(
                                  label: 'Courses on page',
                                  value: data == null ? '…' : '$coursesCount',
                                  caption: coursesCaption,
                                  icon: Icons.menu_book_outlined,
                                  iconColor: const Color(0xFF7C3AED),
                                  iconBg: const Color(0xFFF3E8FF),
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 12),

                      // 4. SEARCH BAR
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: _EnrollmentPalette.border),
                          boxShadow: [
                            BoxShadow(
                                color: _EnrollmentPalette.teal.withValues(alpha: .04),
                                blurRadius: 12,
                                offset: const Offset(0, 3))
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded, size: 20, color: _EnrollmentPalette.teal),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: searchController,
                                onChanged: (value) => setState(() => search = value),
                                style: const TextStyle(fontSize: 13, color: _EnrollmentPalette.navy),
                                decoration: const InputDecoration(
                                  hintText: 'Search student, course, or ID...',
                                  hintStyle: TextStyle(color: _EnrollmentPalette.muted, fontSize: 12),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                            if (search.isNotEmpty)
                              IconButton(
                                onPressed: () {
                                  searchController.clear();
                                  setState(() => search = '');
                                },
                                icon: const Icon(Icons.close_rounded, size: 17, color: _EnrollmentPalette.muted),
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                padding: EdgeInsets.zero,
                              ),
                            const SizedBox(width: 4),
                            FilledButton(
                              onPressed: () {}, // Search is live on change
                              style: FilledButton.styleFrom(
                                backgroundColor: _EnrollmentPalette.teal,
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

                      // 5. FILTER PILLS
                      if (data != null) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _EnrollmentFilterPill(
                                label: 'All (${rows.length})',
                                selected: statusFilter == 'ALL',
                                onTap: () => setState(() => statusFilter = 'ALL'),
                              ),
                              const SizedBox(width: 8),
                              _EnrollmentFilterPill(
                                label: 'Active ($active)',
                                selected: statusFilter == 'ACTIVE',
                                onTap: () => setState(() => statusFilter = 'ACTIVE'),
                              ),
                              const SizedBox(width: 8),
                              _EnrollmentFilterPill(
                                label: 'Expiring soon ($endingSoon)',
                                selected: statusFilter == 'EXPIRING',
                                onTap: () => setState(() => statusFilter = 'EXPIRING'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      if (state != null)
                        state
                      else if (filteredRows.isEmpty)
                        AdminStateMessage(
                          icon: Icons.search_off_rounded,
                          title: 'No matching enrollments',
                          message: 'Try clearing your search or filter.',
                          actionLabel: 'Reset',
                          onAction: () {
                            searchController.clear();
                            setState(() {
                              search = '';
                              statusFilter = 'ALL';
                            });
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
                                  for (final enrollment in filteredRows)
                                    SizedBox(
                                      width: width,
                                      child: _EnrollmentRecordCard(
                                        enrollment: enrollment,
                                        enrolledText: _date(enrollment.enrolledAt),
                                        accessUntilText: _date(enrollment.accessEndAt),
                                        onTap: () async {
                                          await context.push('/enrollments/${enrollment.uuid}');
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
                            noun: 'enrollments',
                            onPage: changePage,
                          ),
                        ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnrollmentPalette {
  static const teal = Color(0xFF009E87);
  static const aqua = Color(0xFF25C4A4);
  static const darkTeal = Color(0xFF007D69);
  static const navy = Color(0xFF173D36);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const border = Color(0xFFCFEADF);
  static const muted = Color(0xFF58786F);
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(15));
    return Material(
      color: Colors.white,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: _EnrollmentPalette.mint,
        highlightColor: _EnrollmentPalette.mint,
        child: Container(
          width: double.infinity,
          height: compact ? 54 : 68,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: radius,
            border: Border.all(color: _EnrollmentPalette.border, width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 32 : 42,
                height: compact ? 32 : 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _EnrollmentPalette.teal,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white, size: compact ? 18 : 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: compact ? 12 : 13,
                    fontWeight: FontWeight.w800,
                    color: _EnrollmentPalette.navy,
                    height: 1.16,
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

class _EnrollmentStatCard extends StatelessWidget {
  const _EnrollmentStatCard({
    required this.label, required this.value, required this.caption,
    required this.icon, required this.iconColor, required this.iconBg,
    this.captionColor, this.showDot = false, this.dotColor,
  });

  final String label, value, caption;
  final IconData icon;
  final Color iconColor, iconBg;
  final Color? captionColor, dotColor;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final Color accent;
    final Color tint;
    switch (label.toLowerCase()) {
      case 'active on page':
        accent = const Color(0xFF059669);
        tint = const Color(0xFFDCFCE7);
        break;
      case 'ending ≤ 30 days':
        accent = const Color(0xFFEA580C);
        tint = const Color(0xFFFFEDD5);
        break;
      case 'courses on page':
        accent = const Color(0xFF7C3AED);
        tint = const Color(0xFFF3E8FF);
        break;
      default:
        accent = _EnrollmentPalette.teal;
        tint = _EnrollmentPalette.mint;
    }

    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 170;
      return Container(
        height: 145,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _EnrollmentPalette.border),
          boxShadow: [BoxShadow(
            color: _EnrollmentPalette.darkTeal.withValues(alpha: 0.07),
            blurRadius: 16, offset: const Offset(0, 5),
          )],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(compact ? 10 : 15, 10, compact ? 10 : 15, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  height: 40,
                  child: Row(children: [
                    Expanded(child: Text(value, maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accent, fontSize: compact ? 27 : 31,
                        fontWeight: FontWeight.w800, height: 1, letterSpacing: -0.8,
                      ),
                    )),
                    const SizedBox(width: 5),
                    Container(
                      width: compact ? 36 : 40, height: compact ? 36 : 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
                      child: Icon(icon, color: accent, size: compact ? 20 : 23),
                    ),
                  ]),
                ),
                const SizedBox(height: 5),
                SizedBox(
                  height: 36,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _EnrollmentPalette.navy,
                          fontSize: compact ? 13 : 14, fontWeight: FontWeight.w800, height: 1.2),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 29),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    Container(width: 6, height: 6,
                        decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Expanded(child: Text(caption, maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _EnrollmentPalette.navy,
                          fontSize: compact ? 10 : 11, fontWeight: FontWeight.w600, height: 1.15),
                    )),
                  ]),
                ),
              ]),
            ),
          ),
          Container(height: 5, color: accent),
        ]),
      );
    });
  }
}

class _EnrollmentFilterPill extends StatelessWidget {
  const _EnrollmentFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _EnrollmentPalette.teal : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? _EnrollmentPalette.teal : _EnrollmentPalette.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: selected ? Colors.white : _EnrollmentPalette.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _EnrollmentRecordCard extends StatelessWidget {
  const _EnrollmentRecordCard({
    required this.enrollment,
    required this.enrolledText,
    required this.accessUntilText,
    required this.onTap,
  });

  final Enrollment enrollment;
  final String enrolledText;
  final String accessUntilText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final initials = adminInitials(enrollment.studentName);
    final isActive = enrollment.status.toUpperCase() == 'ACTIVE';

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
            border: Border.all(color: _EnrollmentPalette.border),
            boxShadow: [
              BoxShadow(
                color: _EnrollmentPalette.darkTeal.withValues(alpha: 0.055),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isActive ? _EnrollmentPalette.teal : _EnrollmentPalette.muted,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          enrollment.studentName,
                          maxLines: 2,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            height: 1.3,
                            color: _EnrollmentPalette.navy,
                          ),
                        ),
                        if (enrollment.admissionNumber.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: _EnrollmentPalette.mint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              enrollment.admissionNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _EnrollmentPalette.darkTeal,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2FBF6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${enrollment.courseName} (${enrollment.courseCode})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _EnrollmentPalette.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusPill(
                    label: enrollment.status.toUpperCase(),
                    tone: toneForStatus(enrollment.status),
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  color: _EnrollmentPalette.mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 7,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (enrolledText.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.calendar_today_outlined, size: 14, color: _EnrollmentPalette.muted),
                                const SizedBox(width: 5),
                                Text(
                                  'Enrolled: $enrolledText',
                                  style: textTheme.labelMedium?.copyWith(
                                    fontSize: 11,
                                    color: _EnrollmentPalette.navy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          if (accessUntilText.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.lock_outline_rounded, size: 14, color: _EnrollmentPalette.muted),
                                const SizedBox(width: 5),
                                Text(
                                  'Access: $accessUntilText',
                                  style: textTheme.labelMedium?.copyWith(
                                    fontSize: 11,
                                    color: _EnrollmentPalette.navy,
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

class _CreateEnrollmentDialog extends ConsumerStatefulWidget {
  const _CreateEnrollmentDialog();

  @override
  ConsumerState<_CreateEnrollmentDialog> createState() =>
      _CreateEnrollmentDialogState();
}

class _CreateEnrollmentDialogState
    extends ConsumerState<_CreateEnrollmentDialog> {
  Student? selectedStudent;
  Course? selectedCourse;
  String status = 'ACTIVE';

  List<Student> students = [];
  List<Course> courses = [];

  bool loadingStudents = false;
  bool loadingCourses = false;
  bool saving = false;

  String? error;

  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  Future<void> loadInitialData() async {
    if (!mounted) return;
    setState(() {
      loadingStudents = true;
      loadingCourses = true;
    });

    try {
      final loadedStudents = <Student>[];
      final loadedCourses = <Course>[];
      final studentRepository = ref.read(studentRepositoryProvider);
      final courseRepository = ref.read(courseRepositoryProvider);
      Future<void> loadStudents() async {
        var page = 1;
        while (mounted) {
          final response = await studentRepository.list(page: page);
          loadedStudents.addAll(response.results);
          if (response.results.isEmpty ||
              loadedStudents.length >= response.count) {
            break;
          }
          page++;
        }
      }

      Future<void> loadCourses() async {
        var page = 1;
        while (mounted) {
          final response = await courseRepository.list(page: page);
          loadedCourses.addAll(response.results);
          if (response.results.isEmpty ||
              loadedCourses.length >= response.count) {
            break;
          }
          page++;
        }
      }

      await Future.wait([loadStudents(), loadCourses()]);

      if (mounted) {
        setState(() {
          students = loadedStudents;
          courses = loadedCourses;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'Could not load students or courses: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          loadingStudents = false;
          loadingCourses = false;
        });
      }
    }
  }

  Future<void> save() async {
    if (selectedStudent == null) {
      setState(() {
        error = 'Please select a student.';
      });
      return;
    }

    if (selectedCourse == null) {
      setState(() {
        error = 'Please select a course.';
      });
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await ref.read(enrollmentManagementRepositoryProvider).create(
        studentUuid: selectedStudent!.uuid,
        courseUuid: selectedCourse!.uuid,
        status: status,
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF009E87);
    const darkTeal = Color(0xFF007D69);
    const navy = Color(0xFF173D36);
    const muted = Color(0xFF58786F);
    const mint = Color(0xFFDDF8EB);
    const border = Color(0xFFCBE8DC);
    final fieldStyle = InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF7FCFB),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: teal, width: 1.6)),
      disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: border)),
    );

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: teal, primary: teal, surface: Colors.white),
        inputDecorationTheme: fieldStyle,
      ),
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [darkTeal, teal, Color(0xFF25C4A4)],
                  ),
                ),
                child: Row(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(13)),
                    child: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 23),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Enroll Student', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                      SizedBox(height: 3),
                      Text('Assign a course to a student', style: TextStyle(color: Color(0xFFEAF9F0), fontSize: 12)),
                    ],
                  )),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ]),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Text('STUDENT DETAILS', style: TextStyle(color: teal, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      key: ValueKey('student_dd_${students.length}'),
                      value: students.any((s) => s.uuid == selectedStudent?.uuid) ? selectedStudent?.uuid : null,
                      decoration: const InputDecoration(
                        labelText: 'Select student',
                        prefixIcon: Icon(Icons.person_outline_rounded, color: teal),
                      ),
                      items: students.map((student) => DropdownMenuItem<String>(
                        value: student.uuid,
                        child: Text('${student.fullName} (${student.admissionNumber})', overflow: TextOverflow.ellipsis),
                      )).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          selectedStudent = students.firstWhere((s) => s.uuid == value);
                          error = null;
                        });
                      },
                    ),
                    if (loadingStudents) const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(color: teal),
                    ),
                    const SizedBox(height: 13),
                    const Text('COURSE DETAILS', style: TextStyle(color: teal, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      key: ValueKey('course_dd_${courses.length}'),
                      value: courses.any((c) => c.uuid == selectedCourse?.uuid) ? selectedCourse?.uuid : null,
                      decoration: const InputDecoration(
                        labelText: 'Select course',
                        prefixIcon: Icon(Icons.menu_book_outlined, color: teal),
                      ),
                      items: courses.map((course) => DropdownMenuItem<String>(
                        value: course.uuid,
                        child: Text('${course.name} (${course.code})', overflow: TextOverflow.ellipsis),
                      )).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          selectedCourse = courses.firstWhere((c) => c.uuid == value);
                          error = null;
                        });
                      },
                    ),
                    if (loadingCourses) const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(color: teal),
                    ),
                    const SizedBox(height: 13),
                    const Text('ENROLLMENT STATUS', style: TextStyle(color: teal, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: status,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        prefixIcon: Icon(Icons.verified_user_outlined, color: teal),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'ACTIVE', child: Text('Active')),
                        DropdownMenuItem(value: 'PENDING', child: Text('Pending')),
                        DropdownMenuItem(value: 'COMPLETED', child: Text('Completed')),
                        DropdownMenuItem(value: 'CANCELLED', child: Text('Cancelled')),
                      ],
                      onChanged: (value) {
                        setState(() { status = value ?? 'ACTIVE'; });
                      },
                    ),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(color: mint, borderRadius: BorderRadius.circular(11)),
                      child: const Row(children: [
                        Icon(Icons.info_outline_rounded, color: darkTeal, size: 17),
                        SizedBox(width: 9),
                        Expanded(child: Text('Choose a student, course and enrollment status before saving.', style: TextStyle(fontSize: 11.5, height: 1.35, color: muted))),
                      ]),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFFFFF0EE), borderRadius: BorderRadius.circular(11)),
                        child: Row(children: [
                          const Icon(Icons.error_outline_rounded, color: Color(0xFFB42318), size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 12))),
                        ]),
                      ),
                    ],
                  ]),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 13, 20, 18),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: border))),
                child: Row(children: [
                  Expanded(child: OutlinedButton(
                    onPressed: saving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: navy,
                      side: const BorderSide(color: border),
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton.icon(
                    onPressed: saving || loadingStudents || loadingCourses ? null : save,
                    icon: saving
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check_circle_outline_rounded, size: 18),
                    label: Text(saving ? 'Enrolling...' : 'Enroll Student', maxLines: 1, overflow: TextOverflow.ellipsis),
                    style: FilledButton.styleFrom(
                      backgroundColor: teal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  )),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BulkEnrollmentDialog extends ConsumerStatefulWidget {
  const _BulkEnrollmentDialog();

  @override
  ConsumerState<_BulkEnrollmentDialog> createState() =>
      _BulkEnrollmentDialogState();
}

class _BulkEnrollmentDialogState
    extends ConsumerState<_BulkEnrollmentDialog> {
  List<Course> courses = [];

  Course? selectedCourse;

  DateTime? joinedDateFrom;
  DateTime? joinedDateTo;

  bool grantAccess = true;

  DateTime? accessStartAt;
  DateTime? accessEndAt;

  bool loadingCourses = false;
  bool saving = false;

  String? error;

  Map<String, dynamic>? result;

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  Future<void> loadCourses() async {
    setState(() {
      loadingCourses = true;
    });

    try {
      final loadedCourses = <Course>[];
      final repository = ref.read(courseRepositoryProvider);
      int nextPage = 1;
      while (true) {
        final response = await repository.list(page: nextPage);
        loadedCourses.addAll(response.results);
        if (response.results.isEmpty ||
            loadedCourses.length >= response.count) {
          break;
        }
        nextPage++;
      }
      if (!mounted) return;
      setState(() {
        courses = loadedCourses;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = 'Could not load courses: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          loadingCourses = false;
        });
      }
    }
  }

  Future<DateTime?> pickDate(
      DateTime? current,
      ) async {
    return showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
  }

  Future<DateTime?> pickDateTime(
      DateTime? current,
      ) async {
    final initial = current ?? DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (date == null || !mounted) {
      return null;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        initial,
      ),
    );

    if (time == null) {
      return null;
    }

    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  Future<void> submit() async {
    if (selectedCourse == null) {
      setState(() {
        error = 'Please select a course.';
      });

      return;
    }

    if (joinedDateFrom == null) {
      setState(() {
        error = 'Student Admission Date From is required.';
      });

      return;
    }

    if (joinedDateTo != null && joinedDateTo!.isBefore(joinedDateFrom!)) {
      setState(() {
        error = 'Joined Date To must be on or after Joined Date From.';
      });

      return;
    }

    if (grantAccess &&
        accessStartAt != null &&
        accessEndAt != null &&
        !accessEndAt!.isAfter(accessStartAt!)) {
      setState(() {
        error = 'Access end time must be after access start time.';
      });

      return;
    }

    setState(() {
      saving = true;
      error = null;
      result = null;
    });

    try {
      final response = await ref
          .read(
        enrollmentManagementRepositoryProvider,
      )
          .bulkAssignByAdmissionDate(
        courseUuid: selectedCourse!.uuid,
        joinedDateFrom: joinedDateFrom!,
        joinedDateTo: joinedDateTo,
        grantAccess: grantAccess,
        accessStartAt: grantAccess ? accessStartAt : null,
        accessEndAt: grantAccess ? accessEndAt : null,
      );

      if (!mounted) return;

      setState(() {
        result = response;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  String formatDate(
      DateTime? value,
      ) {
    if (value == null) {
      return 'Not selected';
    }

    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/'
        '${value.year}';
  }

  String formatDateTime(
      DateTime? value,
      ) {
    if (value == null) {
      return 'Not selected';
    }

    return '${formatDate(value)} '
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  Widget _dateTile({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    bool requiredField = false,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: saving ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBE8DC)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF8EB),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: const Color(0xFF009E87), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$title${requiredField ? ' *' : ''}',
                      style: const TextStyle(
                        color: Color(0xFF173D36),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        color: Color(0xFF58786F),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: Color(0xFF009E87), size: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF009E87);
    const navy = Color(0xFF173D36);
    const mint = Color(0xFFDDF8EB);
    const subtle = Color(0xFFCBE8DC);

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          primary: teal,
          secondary: const Color(0xFF25C4A4),
          surface: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: subtle),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: subtle),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: teal, width: 1.5),
          ),
          labelStyle: const TextStyle(color: navy, fontSize: 13),
        ),
      ),
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF007D69), teal, Color(0xFF25C4A4)],
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(Icons.group_add_rounded,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bulk Assign Course',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800)),
                          SizedBox(height: 3),
                          Text('Enroll students by admission date',
                              style: TextStyle(
                                  color: Color(0xFFEAF9F0), fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: saving ? null : () => Navigator.pop(context, result != null),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('SELECT COURSE',
                          style: TextStyle(
                              color: teal, fontSize: 11,
                              letterSpacing: 0.8, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        key: ValueKey('bulk_course_dd_${courses.length}'),
                        value: courses.any((c) => c.uuid == selectedCourse?.uuid)
                            ? selectedCourse?.uuid : null,
                        decoration: const InputDecoration(
                          labelText: 'Course *',
                          prefixIcon: Icon(Icons.menu_book_outlined, color: teal),
                        ),
                        items: courses.map((course) => DropdownMenuItem<String>(
                          value: course.uuid,
                          child: Text('${course.name} (${course.code})',
                              overflow: TextOverflow.ellipsis),
                        )).toList(),
                        onChanged: loadingCourses ? null : (value) {
                          if (value == null) return;
                          setState(() {
                            selectedCourse = courses.firstWhere((c) => c.uuid == value);
                            error = null;
                          });
                        },
                      ),
                      if (loadingCourses) const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: LinearProgressIndicator(color: teal),
                      ),
                      const SizedBox(height: 22),
                      const Text('ADMISSION DATE RANGE',
                          style: TextStyle(
                              color: teal, fontSize: 11,
                              letterSpacing: 0.8, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      _dateTile(
                        title: 'Student Admission Date From',
                        value: formatDate(joinedDateFrom),
                        icon: Icons.calendar_month_outlined,
                        requiredField: true,
                        onTap: () async {
                          final value = await pickDate(joinedDateFrom);
                          if (value != null && mounted) {
                            setState(() => joinedDateFrom = value);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      _dateTile(
                        title: 'Student Admission Date To',
                        value: formatDate(joinedDateTo),
                        icon: Icons.event_outlined,
                        onTap: () async {
                          final value = await pickDate(joinedDateTo);
                          if (value != null && mounted) {
                            setState(() => joinedDateTo = value);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FAF8),
                          border: Border.all(color: subtle),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeColor: teal,
                          title: const Text('Grant Access',
                              style: TextStyle(
                                  color: navy, fontWeight: FontWeight.w700, fontSize: 13)),
                          subtitle: const Text('Create active course access for matched students',
                              style: TextStyle(color: Color(0xFF58786F), fontSize: 11)),
                          value: grantAccess,
                          onChanged: saving ? null : (value) {
                            setState(() => grantAccess = value);
                          },
                        ),
                      ),
                      if (grantAccess) ...[
                        const SizedBox(height: 14),
                        const Text('ACCESS PERIOD',
                            style: TextStyle(
                                color: teal, fontSize: 11,
                                letterSpacing: 0.8, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        _dateTile(
                          title: 'Access Start',
                          value: formatDateTime(accessStartAt),
                          icon: Icons.schedule_rounded,
                          onTap: () async {
                            final value = await pickDateTime(accessStartAt);
                            if (value != null && mounted) {
                              setState(() => accessStartAt = value);
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        _dateTile(
                          title: 'Access End',
                          value: formatDateTime(accessEndAt),
                          icon: Icons.event_available_outlined,
                          onTap: () async {
                            final value = await pickDateTime(accessEndAt);
                            if (value != null && mounted) {
                              setState(() => accessEndAt = value);
                            }
                          },
                        ),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF0EE),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(error!, style: const TextStyle(color: Color(0xFFB42318))),
                        ),
                      ],
                      if (result != null) ...[
                        const SizedBox(height: 13),
                        const Divider(color: subtle),
                        const SizedBox(height: 8),
                        const Text('Bulk Enrollment Result',
                            style: TextStyle(color: navy, fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 12),
                        Text('Course: ${result!['course_name'] ?? '-'}'),
                        Text('Matched Students: ${result!['matched_students_count'] ?? 0}'),
                        Text('Created Enrollments: ${result!['created_enrollments_count'] ?? 0}'),
                        Text('Skipped Students: ${result!['skipped_students_count'] ?? 0}'),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: subtle)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: saving ? null : () => Navigator.pop(context, result != null),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: navy,
                          side: const BorderSide(color: subtle),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(result == null ? 'Cancel' : 'Close'),
                      ),
                    ),
                    if (result == null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: saving || loadingCourses ? null : submit,
                          icon: saving
                              ? const SizedBox(
                              height: 17, width: 17,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.group_add_rounded, size: 18),
                          label: Text(saving ? 'Assigning...' : 'Assign Course',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          style: FilledButton.styleFrom(
                            backgroundColor: teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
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