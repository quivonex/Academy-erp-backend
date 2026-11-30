import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../students/data/student_repository.dart';
import '../data/attendance_models.dart';
import '../data/attendance_repository.dart';

const _statusOptions = ['present', 'absent', 'late', 'excused'];

class AttendanceMarkingScreen extends ConsumerStatefulWidget {
  const AttendanceMarkingScreen({super.key});

  @override
  ConsumerState<AttendanceMarkingScreen> createState() => _AttendanceMarkingScreenState();
}

class _AttendanceMarkingScreenState extends ConsumerState<AttendanceMarkingScreen> {
  final List<AttendanceMark> _marks = [];
  final _searchController = TextEditingController();
  bool _isSubmitting = false;
  String? _feedback;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addStudent(String query) async {
    if (query.trim().isEmpty) return;
    final page = await ref.read(studentRepositoryProvider).list(search: query);
    final results = page.results;
    if (results.isEmpty || !mounted) return;
    final student = results.first;
    if (_marks.any((m) => m.studentUuid == student.uuid)) return;
    setState(() {
      _marks.add(AttendanceMark(studentUuid: student.uuid, studentName: student.fullName));
      _searchController.clear();
    });
  }

  Future<void> _submit() async {
    if (_marks.isEmpty) return;
    setState(() {
      _isSubmitting = true;
      _feedback = null;
    });
    try {
      await ref.read(attendanceRepositoryProvider).submitAttendance(
        courseUuid: '',
        sessionDate: DateTime.now(),
        marks: _marks,
      );
      if (mounted) setState(() => _feedback = 'Attendance submitted successfully.');
    } on ApiException catch (e) {
      if (mounted) setState(() => _feedback = e.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = _marks.length;
    final present = _marks.where((m) => m.status == 'present').length;
    final absent = _marks.where((m) => m.status == 'absent').length;
    final late = _marks.where((m) => m.status == 'late').length;

    return ColoredBox(
      color: _AttendanceStyle.background,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const _AttendanceHero(),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFAEB), borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFFF4E4B5)),
                    ),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.info_outline_rounded, size: 19, color: Color(0xFFB7791F)),
                      const SizedBox(width: 9),
                      Expanded(child: Text(
                        'Attendance tracking is coming soon. The backend module is under development.',
                        style: TextStyle(fontSize: 13, height: 1.45, color: colors.warning),
                      )),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(builder: (context, grid) {
                    final columns = grid.maxWidth >= 850 ? 4 : 2;
                    const gap = 12.0;
                    final cardWidth = (grid.maxWidth - gap * (columns - 1)) / columns;
                    return Wrap(spacing: gap, runSpacing: gap, children: [
                      SizedBox(width: cardWidth, child: _AttendanceStatCard(
                        label: 'Total Students', value: '$total', caption: 'Added to roster',
                        icon: Icons.groups_rounded, accent: _AttendanceStyle.teal,
                        tint: _AttendanceStyle.mint,
                      )),
                      SizedBox(width: cardWidth, child: _AttendanceStatCard(
                        label: 'Present', value: '$present', caption: 'Marked present',
                        icon: Icons.check_circle_outline_rounded, accent: const Color(0xFF059669),
                        tint: const Color(0xFFDCFCE7),
                      )),
                      SizedBox(width: cardWidth, child: _AttendanceStatCard(
                        label: 'Absent', value: '$absent', caption: 'Marked absent',
                        icon: Icons.person_off_outlined, accent: const Color(0xFFE15B5B),
                        tint: const Color(0xFFFFE8E8),
                      )),
                      SizedBox(width: cardWidth, child: _AttendanceStatCard(
                        label: 'Late', value: '$late', caption: 'Marked late',
                        icon: Icons.schedule_rounded, accent: const Color(0xFF9333EA),
                        tint: const Color(0xFFF3E8FF),
                      )),
                    ]);
                  }),
                  const SizedBox(height: 20),
                  Row(children: [
                    const Icon(Icons.fact_check_outlined, color: _AttendanceStyle.teal, size: 21),
                    const SizedBox(width: 9),
                    const Expanded(child: Text('Attendance Roster', style: TextStyle(
                      color: _AttendanceStyle.navy, fontSize: 18, fontWeight: FontWeight.w800,
                    ))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: _AttendanceStyle.mint, borderRadius: BorderRadius.circular(100)),
                      child: Text('$total students', style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700, color: _AttendanceStyle.darkTeal,
                      )),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: _AttendanceStyle.cardDecoration,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          labelText: 'Add student by name or code',
                          labelStyle: const TextStyle(fontSize: 13, color: _AttendanceStyle.muted),
                          prefixIcon: const Icon(Icons.person_add_outlined, color: _AttendanceStyle.teal),
                          filled: true, fillColor: const Color(0xFFFAFFFC),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _AttendanceStyle.border)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _AttendanceStyle.border)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _AttendanceStyle.teal, width: 1.5)),
                        ),
                        onSubmitted: _addStudent,
                      ),
                      const SizedBox(height: 14),
                      if (_marks.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 32),
                          decoration: BoxDecoration(color: const Color(0xFFFAFFFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _AttendanceStyle.border)),
                          child: Column(children: [
                            Container(
                              width: 54, height: 54, alignment: Alignment.center,
                              decoration: BoxDecoration(color: _AttendanceStyle.mint,
                                  borderRadius: BorderRadius.circular(16)),
                              child: const Icon(Icons.people_outline_rounded,
                                  color: _AttendanceStyle.teal, size: 28),
                            ),
                            const SizedBox(height: 12),
                            const Text('No students added yet', style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800, color: _AttendanceStyle.navy,
                            )),
                            const SizedBox(height: 5),
                            const Text('Add students above to build today\'s roster.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _AttendanceStyle.muted, fontSize: 12.5)),
                          ]),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _marks.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 9),
                          itemBuilder: (context, index) {
                            final mark = _marks[index];
                            final statusColor = _AttendanceStyle.statusColor(mark.status);
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFCFFFD), borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: _AttendanceStyle.border),
                              ),
                              child: LayoutBuilder(builder: (context, rowConstraints) {
                                final compact = rowConstraints.maxWidth < 345;
                                final identity = Row(children: [
                                  Container(
                                    width: 39, height: 39, alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: _AttendanceStyle.mint,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(_AttendanceStyle.initials(mark.studentName),
                                        style: const TextStyle(color: _AttendanceStyle.darkTeal,
                                            fontSize: 13, fontWeight: FontWeight.w800)),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(mark.studentName,
                                      softWrap: true,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: _AttendanceStyle.navy))),
                                ]);
                                final selector = Container(
                                  constraints: const BoxConstraints(maxWidth: 150),
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.07),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: statusColor.withValues(alpha: 0.18)),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: mark.status,
                                      isDense: true,
                                      borderRadius: BorderRadius.circular(12),
                                      dropdownColor: Colors.white,
                                      icon: Icon(Icons.keyboard_arrow_down_rounded,
                                          color: statusColor, size: 19),
                                      style: TextStyle(color: statusColor, fontSize: 12,
                                          fontWeight: FontWeight.w800),
                                      items: [for (final s in _statusOptions)
                                        DropdownMenuItem(value: s, child: Text(s.toUpperCase()))],
                                      onChanged: _isSubmitting ? null : (value) => setState(() => mark.status = value ?? mark.status),
                                    ),
                                  ),
                                );
                                if (compact) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [identity, const SizedBox(height: 10),
                                      Align(alignment: Alignment.centerRight, child: selector)],
                                  );
                                }
                                return Row(children: [
                                  Expanded(child: identity),
                                  const SizedBox(width: 10),
                                  selector,
                                ]);
                              }),
                            );
                          },
                        ),
                      if (_feedback != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                          decoration: BoxDecoration(color: _AttendanceStyle.mint,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: _AttendanceStyle.border)),
                          child: Row(children: [
                            const Icon(Icons.info_outline_rounded, color: _AttendanceStyle.teal, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(_feedback!, style: const TextStyle(
                                fontSize: 12.5, color: _AttendanceStyle.navy))),
                          ]),
                        ),
                      ],
                      const SizedBox(height: 17),
                      Center(child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
                        child: SizedBox(
                          width: double.infinity, height: 47,
                          child: FilledButton.icon(
                            onPressed: (_marks.isEmpty || _isSubmitting) ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: _AttendanceStyle.teal, foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xFFB5DAD8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: _isSubmitting
                                ? const SizedBox(width: 18, height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.check_circle_outline_rounded, size: 19),
                            label: const Text('Save & Submit Attendance', style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14,
                            )),
                          ),
                        ),
                      )),
                    ]),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttendanceStyle {
  static const teal = Color(0xFF009E87);
  static const darkTeal = Color(0xFF007D69);
  static const aqua = Color(0xFF25C4A4);
  static const navy = Color(0xFF173D36);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF5FCF8);
  static const border = Color(0xFFDDEFE7);
  static const muted = Color(0xFF58786F);

  static BoxDecoration get cardDecoration => BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Colors.white, Color(0xFFFBFFFC)],
    ), borderRadius: BorderRadius.circular(18),
    border: Border.all(color: border),
    boxShadow: [BoxShadow(color: darkTeal.withValues(alpha: 0.035),
        blurRadius: 18, offset: const Offset(0, 5))],
  );

  static Color statusColor(String status) => switch (status) {
    'present' => const Color(0xFF059669),
    'absent' => const Color(0xFFE15B5B),
    'late' => const Color(0xFF9333EA),
    'excused' => const Color(0xFF2563EB),
    _ => teal,
  };

  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      final word = words.first;
      return (word.length > 1 ? word.substring(0, 2) : word).toUpperCase();
    }
    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }
}

class _AttendanceHero extends StatelessWidget {
  const _AttendanceHero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF008D79), Color(0xFF14AF96), Color(0xFF55CFB3)]),
      borderRadius: BorderRadius.circular(22),
      boxShadow: [BoxShadow(color: _AttendanceStyle.teal.withValues(alpha: 0.17),
          blurRadius: 20, offset: const Offset(0, 7))],
    ),
    child: Row(children: [
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ACADEMY MANAGEMENT', style: TextStyle(fontSize: 10, letterSpacing: 1.2,
            fontWeight: FontWeight.w800, color: Color(0xFFE0FFFA))),
        SizedBox(height: 9),
        Text('Daily Attendance', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800,
            color: Colors.white)),
        SizedBox(height: 5),
        Text('Mark and manage student attendance in one place.',
            style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFFE8FFF5))),
      ])),
      const SizedBox(width: 12),
      Container(
        width: 48, height: 48, alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(15)),
        child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 25),
      ),
    ]),
  );
}

class _AttendanceStatCard extends StatelessWidget {
  const _AttendanceStatCard({
    required this.label, required this.value, required this.caption,
    required this.icon, required this.accent, required this.tint,
  });

  final String label, value, caption;
  final IconData icon;
  final Color accent, tint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final compact = constraints.maxWidth < 170;
    return Container(
      height: 170, clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _AttendanceStyle.border),
        boxShadow: [BoxShadow(color: _AttendanceStyle.darkTeal.withValues(alpha: 0.04),
            blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Padding(
          padding: EdgeInsets.fromLTRB(compact ? 10 : 14, 11, compact ? 10 : 14, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: compact ? 27 : 31, height: 1.1,
                      fontWeight: FontWeight.w900, color: accent))),
              const SizedBox(width: 5),
              Container(width: compact ? 35 : 39, height: compact ? 35 : 39,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11)),
                  child: Icon(icon, size: compact ? 20 : 23, color: accent)),
            ]),
            const SizedBox(height: 6),
            SizedBox(height: 36, child: Text(label, maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: compact ? 12 : 14, height: 1.2,
                    fontWeight: FontWeight.w800, color: _AttendanceStyle.navy))),
            const SizedBox(height: 3),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(9)),
              child: Row(children: [
                Container(width: 6, height: 6,
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Expanded(child: Text(caption, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _AttendanceStyle.navy, fontSize: compact ? 10 : 11,
                        height: 1.1, fontWeight: FontWeight.w600))),
              ]),
            ),
          ]),
        )),
        Container(height: 5, color: accent),
      ]),
    );
  });
}
