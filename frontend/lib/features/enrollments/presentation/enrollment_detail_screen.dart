import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/status_pill.dart';
import '../data/enrollment.dart';
import '../data/enrollment_repository.dart';

class EnrollmentDetailScreen extends ConsumerStatefulWidget {
  const EnrollmentDetailScreen({
    super.key,
    required this.enrollmentUuid,
  });

  final String enrollmentUuid;

  @override
  ConsumerState<EnrollmentDetailScreen> createState() =>
      _EnrollmentDetailScreenState();
}

class _EnrollmentDetailScreenState
    extends ConsumerState<EnrollmentDetailScreen> {
  late Future<Enrollment> result;
  bool busy = false;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant EnrollmentDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.enrollmentUuid != widget.enrollmentUuid) {
      revision++;
      reload();
    }
  }

  void reload() {
    result = ref
        .read(enrollmentManagementRepositoryProvider)
        .detail(widget.enrollmentUuid);
  }

  void refresh() {
    if (!busy) setState(reload);
  }

  Future<void> editEnrollment(Enrollment enrollment) async {
    if (busy) return;

    final currentRevision = revision;
    setState(() => busy = true);

    try {
      final updated = await showDialog<Enrollment>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _EditEnrollmentDialog(
          enrollment: enrollment,
        ),
      );

      if (!mounted ||
          currentRevision != revision ||
          updated == null) {
        return;
      }

      setState(() => result = Future.value(updated));

      AppToast.success('Enrollment updated successfully.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openFees(Enrollment enrollment) async {
    if (busy) return;

    final currentRevision = revision;
    setState(() => busy = true);

    try {
      await context.push('/fees/${enrollment.uuid}');

      if (mounted && currentRevision == revision) {
        setState(reload);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    color: _EnrollmentPalette.background,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: FutureBuilder<Enrollment>(
              future: result,
              builder: (context, snapshot) {
                final state = adminFutureState(
                  snapshot,
                  noun: 'enrollment',
                  onRetry: refresh,
                );
                if (state != null) return state;

                final enrollment = snapshot.data!;
                final status = enrollment.status.toUpperCase();
                final isActive = status == 'ACTIVE';
                final tone = switch (status) {
                  'ACTIVE' => PillTone.success,
                  'PENDING' => PillTone.info,
                  'CANCELLED' => PillTone.danger,
                  _ => PillTone.neutral,
                };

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
                            _EnrollmentPalette.dark,
                            _EnrollmentPalette.primary,
                            _EnrollmentPalette.aqua,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: _EnrollmentPalette.primary
                                .withValues(alpha: 0.16),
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
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                      Colors.white.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: const Text(
                                      'ENROLLMENT DETAILS',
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
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(9),
                                    child: InkWell(
                                      onTap: busy ? null : refresh,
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
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color:
                                      Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color:
                                        Colors.white.withValues(alpha: 0.32),
                                      ),
                                    ),
                                    child: Text(
                                      adminInitials(enrollment.studentName),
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
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          enrollment.studentName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 18,
                                            height: 1.15,
                                          ),
                                        ),
                                        if (enrollment
                                            .admissionNumber.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            'Admission: ${enrollment.admissionNumber}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFFE1FAF8),
                                              fontSize: 11.5,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  StatusPill(
                                    label: status,
                                    tone: tone,
                                    compact: true,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      enrollment.courseName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final columns = width >= 750 ? 3 : 2;
                        final gap = width < 370 ? 7.0 : 10.0;
                        final itemWidth =
                            (width - gap * (columns - 1)) / columns;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            SizedBox(
                              width: itemWidth,
                              child: _EnrollmentMetricCard(
                                label: 'Enrollment status',
                                value: status,
                                icon: Icons.verified_user_outlined,
                                color: isActive
                                    ? const Color(0xFF059669)
                                    : _EnrollmentPalette.primary,
                                tint: isActive
                                    ? const Color(0xFFDCFCE7)
                                    : _EnrollmentPalette.mint,
                              ),
                            ),
                            SizedBox(
                              width: itemWidth,
                              child: _EnrollmentMetricCard(
                                label: 'Course code',
                                value: enrollment.courseCode.isEmpty
                                    ? '—'
                                    : enrollment.courseCode,
                                icon: Icons.menu_book_outlined,
                                color: _EnrollmentPalette.primary,
                                tint: _EnrollmentPalette.mint,
                              ),
                            ),
                            SizedBox(
                              width: itemWidth,
                              child: _EnrollmentMetricCard(
                                label: 'Access ends',
                                value: enrollment.accessEndAt == null
                                    ? 'Not set'
                                    : _dateOnly(enrollment.accessEndAt),
                                icon: Icons.event_available_outlined,
                                color: const Color(0xFF7C3AED),
                                tint: const Color(0xFFF3E8FF),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _EnrollmentDetailSection(
                      icon: Icons.person_outline_rounded,
                      title: 'Student & course',
                      children: [
                        _InfoRow(
                          label: 'Student name',
                          value: enrollment.studentName,
                        ),
                        _InfoRow(
                          label: 'Admission number',
                          value: enrollment.admissionNumber,
                        ),
                        _InfoRow(
                          label: 'Course name',
                          value: enrollment.courseName,
                        ),
                        _InfoRow(
                          label: 'Course code',
                          value: enrollment.courseCode,
                        ),
                        _InfoRow(
                          label: 'Status',
                          value: status,
                          isLast: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _EnrollmentDetailSection(
                      icon: Icons.calendar_month_outlined,
                      title: 'Enrollment & access',
                      children: [
                        _InfoRow(
                          label: 'Enrolled at',
                          value: _date(enrollment.enrolledAt),
                        ),
                        _InfoRow(
                          label: 'Access start',
                          value: _date(enrollment.accessStartAt),
                        ),
                        _InfoRow(
                          label: 'Access end',
                          value: _date(enrollment.accessEndAt),
                          isLast: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _EnrollmentDetailSection(
                      icon: Icons.info_outline_rounded,
                      title: 'Record information',
                      children: [
                        _InfoRow(
                          label: 'Created',
                          value: _date(enrollment.createdAt),
                        ),
                        _InfoRow(
                          label: 'Last updated',
                          value: _date(enrollment.updatedAt),
                        ),
                        _InfoRow(
                          label: 'Enrollment UUID',
                          value: enrollment.uuid,
                          isLast: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _EnrollmentActionCard(
                          label: 'Fees & payments',
                          icon: Icons.account_balance_wallet_outlined,
                          onTap: busy ? null : () => openFees(enrollment),
                          primary: true,
                        ),
                        const SizedBox(height: 8),
                        _EnrollmentActionCard(
                          label: 'Manage enrollment',
                          icon: Icons.edit_outlined,
                          onTap: busy ? null : () => editEnrollment(enrollment),
                          primary: true,
                        ),
                      ],
                    ),
                    if (busy) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(
                        color: _EnrollmentPalette.primary,
                        backgroundColor: _EnrollmentPalette.mint,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ],
    ),
  );
}

class _EnrollmentPalette {
  static const dark = Color(0xFF007D69);
  static const primary = Color(0xFF009E87);
  static const aqua = Color(0xFF25C4A4);
  static const navy = Color(0xFF173D36);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const border = Color(0xFFCBE8DC);
  static const muted = Color(0xFF58786F);

  static BoxDecoration card = BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Colors.white, Color(0xFFF3FCF7)],
    ),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: dark.withValues(alpha: 0.05),
        blurRadius: 16,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

class _EnrollmentActionCard extends StatelessWidget {
  const _EnrollmentActionCard({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.primary,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.55 : 1,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              _EnrollmentPalette.dark,
              _EnrollmentPalette.primary,
              _EnrollmentPalette.aqua,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF91DEDA)),
          boxShadow: [
            BoxShadow(
              color: _EnrollmentPalette.dark.withValues(alpha: 0.15),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  Positioned(
                    right: -32,
                    bottom: -58,
                    child: Transform.rotate(
                      angle: -0.2,
                      child: Container(
                        width: 165,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -52,
                    bottom: -73,
                    child: Transform.rotate(
                      angle: -0.2,
                      child: Container(
                        width: 150,
                        height: 90,
                        decoration: BoxDecoration(
                          color: const Color(0xFF58E2D6).withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Icon(icon, color: Colors.white, size: 17),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 2,
                          height: 24,
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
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
        ),
      ),
    );
  }
}

class _EnrollmentMetricCard extends StatelessWidget {
  const _EnrollmentMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.tint,
  });
  final String label, value;
  final IconData icon;
  final Color color, tint;

  @override
  Widget build(BuildContext context) => Container(
    height: 106,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _EnrollmentPalette.border),
      boxShadow: [
        BoxShadow(
          color: _EnrollmentPalette.dark.withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: color, size: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _EnrollmentPalette.navy,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(height: 4, color: color),
      ],
    ),
  );
}

class _EnrollmentDetailSection extends StatelessWidget {
  const _EnrollmentDetailSection({
    required this.icon,
    required this.title,
    required this.children,
  });
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _EnrollmentPalette.card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _EnrollmentPalette.mint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: _EnrollmentPalette.primary, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _EnrollmentPalette.navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(height: 1, color: _EnrollmentPalette.border),
        const SizedBox(height: 4),
        ...children,
      ],
    ),
  );
}

class _EditEnrollmentDialog extends ConsumerStatefulWidget {
  const _EditEnrollmentDialog({required this.enrollment});

  final Enrollment enrollment;

  @override
  ConsumerState<_EditEnrollmentDialog> createState() =>
      _EditEnrollmentDialogState();
}

class _EditEnrollmentDialogState
    extends ConsumerState<_EditEnrollmentDialog> {
  static const statuses = [
    'PENDING',
    'ACTIVE',
    'COMPLETED',
    'CANCELLED',
  ];

  final formKey = GlobalKey<FormState>();

  late String status;
  DateTime? accessStart;
  DateTime? accessEnd;
  bool saving = false;
  bool picking = false;
  String? error;

  bool get pending => status == 'PENDING';

  @override
  void initState() {
    super.initState();

    status = widget.enrollment.status.toUpperCase();
    accessStart = widget.enrollment.accessStartAt?.toLocal();
    accessEnd = widget.enrollment.accessEndAt?.toLocal();
  }

  Future<void> pick(bool start) async {
    if (saving || picking || pending) return;

    setState(() => picking = true);

    try {
      final initial =
          (start ? accessStart : accessEnd ?? accessStart) ?? DateTime.now();

      final day = DateTime(
        initial.year,
        initial.month,
        initial.day,
      );

      final first = day.isBefore(DateTime(2000)) ? day : DateTime(2000);

      final last =
      day.isAfter(DateTime(2100, 12, 31)) ? day : DateTime(2100, 12, 31);

      final date = await showDatePicker(
        context: context,
        initialDate: day,
        firstDate: first,
        lastDate: last,
      );

      if (!mounted || date == null) return;

      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
      );

      if (!mounted || time == null) return;

      setState(() {
        final value = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );

        if (start) {
          accessStart = value;
        } else {
          accessEnd = value;
        }

        error = null;
      });
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  void clearDate(bool start) {
    if (saving || picking || pending) return;

    setState(() {
      if (start) {
        accessStart = null;
      } else {
        accessEnd = null;
      }

      error = null;
    });
  }

  Future<void> save() async {
    if (saving || picking || !formKey.currentState!.validate()) {
      return;
    }

    if (!pending &&
        accessStart != null &&
        accessEnd != null &&
        !accessEnd!.isAfter(accessStart!)) {
      setState(() {
        error = 'Access end must be after access start.';
      });
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      final updated = await ref
          .read(enrollmentManagementRepositoryProvider)
          .update(
        uuid: widget.enrollment.uuid,
        status: status,
        accessStartAt: pending ? null : accessStart,
        accessEndAt: pending ? null : accessEnd,
      );

      if (mounted) Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not update enrollment. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving && !picking,
    child: Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _EnrollmentPalette.dark,
                    _EnrollmentPalette.primary,
                    _EnrollmentPalette.aqua,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.manage_accounts_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Manage enrollment',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${widget.enrollment.studentName} • ${widget.enrollment.courseName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFE0F9F7),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed:
                    saving || picking ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _EnrollmentDialogLabel(
                        icon: Icons.verified_user_outlined,
                        title: 'Enrollment status',
                      ),
                      const SizedBox(height: 9),
                      DropdownButtonFormField<String>(
                        value: status,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        style: const TextStyle(
                          color: _EnrollmentPalette.navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        decoration: adminFieldDecoration(context).copyWith(
                          filled: true,
                          fillColor: const Color(0xFFF4FBFA),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 12,
                          ),
                        ),
                        items: [
                          for (final value in statuses)
                            DropdownMenuItem(value: value, child: Text(value)),
                          if (!statuses.contains(status))
                            DropdownMenuItem(value: status, child: Text(status)),
                        ],
                        validator: (value) =>
                        statuses.contains(value) ? null : 'Select a valid status.',
                        onChanged: saving || picking
                            ? null
                            : (value) {
                          if (value == null) return;
                          setState(() {
                            status = value;
                            error = null;
                          });
                        },
                      ),
                      const SizedBox(height: 13),
                      if (pending)
                        const _EnrollmentDialogNotice(
                          icon: Icons.info_outline_rounded,
                          message:
                          'Pending enrollment has no content access. Saving clears its access dates.',
                        )
                      else ...[
                        const _EnrollmentDialogLabel(
                          icon: Icons.event_available_outlined,
                          title: 'Course access period',
                        ),
                        const SizedBox(height: 9),
                        for (final start in [true, false])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _DateField(
                              label: start
                                  ? 'Access start (local time)'
                                  : 'Access end (local time)',
                              value: _date(start ? accessStart : accessEnd),
                              onTap: saving || picking ? null : () => pick(start),
                              onClear: saving ||
                                  picking ||
                                  (start ? accessStart : accessEnd) == null
                                  ? null
                                  : () => clearDate(start),
                            ),
                          ),
                        _EnrollmentDialogNotice(
                          icon: Icons.info_outline_rounded,
                          message: status == 'ACTIVE'
                              ? 'A blank start date begins access now. A blank end date may be set automatically using the course access duration.'
                              : 'Set access dates where needed. You can clear a date.',
                        ),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEEEE),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: Color(0xFFB42318),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  error!,
                                  style: const TextStyle(
                                    color: Color(0xFFB42318),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: _EnrollmentPalette.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: saving || picking
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _EnrollmentPalette.navy,
                        side: const BorderSide(color: _EnrollmentPalette.border),
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            _EnrollmentPalette.dark,
                            _EnrollmentPalette.aqua,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: _EnrollmentPalette.primary
                                .withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: FilledButton(
                        onPressed: saving || picking ? null : save,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          disabledBackgroundColor: _EnrollmentPalette.border,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: saving
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          'Save changes',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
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
  );
}

class _EnrollmentDialogLabel extends StatelessWidget {
  const _EnrollmentDialogLabel({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 29,
        height: 29,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _EnrollmentPalette.mint,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 17, color: _EnrollmentPalette.primary),
      ),
      const SizedBox(width: 8),
      Text(
        title,
        style: const TextStyle(
          color: _EnrollmentPalette.navy,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _EnrollmentDialogNotice extends StatelessWidget {
  const _EnrollmentDialogNotice({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFE8F8F5),
      border: Border.all(color: _EnrollmentPalette.border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: _EnrollmentPalette.dark),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: Color(0xFF42676D),
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    this.onTap,
    this.onClear,
  });
  final String label;
  final String value;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF4FBFA),
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
        decoration: BoxDecoration(
          border: Border.all(color: _EnrollmentPalette.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _EnrollmentPalette.mint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.calendar_month_outlined,
                size: 19,
                color: _EnrollmentPalette.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: _EnrollmentPalette.muted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: const TextStyle(
                      color: _EnrollmentPalette.navy,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              IconButton(
                tooltip: 'Clear date',
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: _EnrollmentPalette.dark,
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: _EnrollmentPalette.primary,
            ),
          ],
        ),
      ),
    ),
  );
}

// Side-by-side label & value row (eka samore ek)
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final displayValue = value.trim().isEmpty ? '—' : value.trim();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: _EnrollmentPalette.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _EnrollmentPalette.muted,
                fontSize: 12,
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
                color: _EnrollmentPalette.navy,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _two(int number) => number.toString().padLeft(2, '0');

String _dateOnly(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  return '${_two(local.day)}/${_two(local.month)}/${local.year}';
}

String _date(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  final period = local.hour >= 12 ? 'PM' : 'AM';
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  return '${_two(local.day)}/${_two(local.month)}/${local.year} '
      '${_two(hour12)}:${_two(local.minute)} $period';
}
