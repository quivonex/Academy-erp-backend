import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enrollment updated successfully.'),
        ),
      );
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
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 22),
    children: [
      FutureBuilder<Enrollment>(
        future: result,
        builder: (context, snapshot) {
          final state = adminFutureState(snapshot, noun: 'enrollment', onRetry: refresh);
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
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: const Color(0xFF009E87).withValues(alpha: 0.16), blurRadius: 17, offset: const Offset(0, 6))],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(24)),
                      child: const Text('ENROLLMENT DETAILS', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .9)),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Refresh', onPressed: busy ? null : refresh,
                      style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .16)),
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                    ),
                  ]),
                  const SizedBox(height: 15),
                  Text(enrollment.studentName, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22, height: 1.2)),
                  if (enrollment.admissionNumber.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Admission: ${enrollment.admissionNumber}', style: const TextStyle(color: Color(0xFFE1FAF8), fontSize: 12)),
                  ],
                  const SizedBox(height: 12),
                  Row(children: [
                    StatusPill(label: status, tone: tone, compact: true),
                    const SizedBox(width: 10),
                    Expanded(child: Text(enrollment.courseName, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
                  ]),
                ]),
              ),
              const SizedBox(height: 11),
              LayoutBuilder(builder: (context, constraints) {
                final width = constraints.maxWidth;
                final columns = width >= 750 ? 3 : 2;
                final gap = width < 370 ? 7.0 : 10.0;
                final itemWidth = (width - gap * (columns - 1)) / columns;
                return Wrap(spacing: gap, runSpacing: gap, children: [
                  SizedBox(width: itemWidth, child: _EnrollmentMetricCard(
                      label: 'Enrollment status', value: status, icon: Icons.verified_user_outlined,
                      color: isActive ? const Color(0xFF059669) : const Color(0xFF009E87),
                      tint: isActive ? const Color(0xFFDCFCE7) : const Color(0xFFDDF8EB))),
                  SizedBox(width: itemWidth, child: _EnrollmentMetricCard(
                      label: 'Course code', value: enrollment.courseCode.isEmpty ? '—' : enrollment.courseCode, icon: Icons.menu_book_outlined,
                      color: Color(0xFF009E87), tint: Color(0xFFDDF8EB))),
                  SizedBox(width: itemWidth, child: _EnrollmentMetricCard(
                      label: 'Access ends', value: enrollment.accessEndAt == null ? 'Not set' : _date(enrollment.accessEndAt).split(' ').first,
                      icon: Icons.event_available_outlined, color: const Color(0xFF7C3AED), tint: const Color(0xFFF3E8FF))),
                ]);
              }),
              const SizedBox(height: 12),
              _EnrollmentDetailSection(
                icon: Icons.person_outline_rounded, title: 'Student & course',
                children: [
                  _InfoRow(label: 'Student name', value: enrollment.studentName),
                  _InfoRow(label: 'Admission number', value: enrollment.admissionNumber),
                  _InfoRow(label: 'Course name', value: enrollment.courseName),
                  _InfoRow(label: 'Course code', value: enrollment.courseCode),
                  _InfoRow(label: 'Status', value: status),
                ],
              ),
              const SizedBox(height: 12),
              _EnrollmentDetailSection(
                icon: Icons.calendar_month_outlined, title: 'Enrollment & access',
                children: [
                  _InfoRow(label: 'Enrolled at', value: _date(enrollment.enrolledAt)),
                  _InfoRow(label: 'Access start', value: _date(enrollment.accessStartAt)),
                  _InfoRow(label: 'Access end', value: _date(enrollment.accessEndAt)),
                ],
              ),
              const SizedBox(height: 12),
              _EnrollmentDetailSection(
                icon: Icons.info_outline_rounded, title: 'Record information',
                children: [
                  _InfoRow(label: 'Created', value: _date(enrollment.createdAt)),
                  _InfoRow(label: 'Last updated', value: _date(enrollment.updatedAt)),
                  _InfoRow(label: 'Enrollment UUID', value: enrollment.uuid),
                ],
              ),
              const SizedBox(height: 12),
              // Full-width action buttons, stacked for clear mobile labels.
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
              if (busy) ...[const SizedBox(height: 12), const LinearProgressIndicator()],
            ],
          );
        },
      ),
    ],
  );
}

// Premium gradient actions; full-width layout avoids clipped labels.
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
    const darkTeal = Color(0xFF007D69);
    const teal = Color(0xFF009E87);
    const aqua = Color(0xFF25C4A4);

    return Opacity(
      opacity: onTap == null ? 0.55 : 1,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [darkTeal, teal, aqua],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF91DEDA)),
          boxShadow: [
            BoxShadow(
              color: darkTeal.withValues(alpha: 0.16),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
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
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Icon(icon, color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 2,
                          height: 26,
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
                              fontSize: 14,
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
  const _EnrollmentMetricCard({required this.label, required this.value, required this.icon, required this.color, required this.tint});
  final String label, value;
  final IconData icon;
  final Color color, tint;

  @override
  Widget build(BuildContext context) => Container(
    height: 116, clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBE8DC)),
        boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: .06), blurRadius: 12, offset: const Offset(0, 4))]),
    child: Column(children: [
      Expanded(child: Padding(padding: const EdgeInsets.all(10), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800))),
          Container(width: 31, height: 31, alignment: Alignment.center,
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 17)),
        ]),
        const SizedBox(height: 9),
        Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF173D36), fontSize: 11, fontWeight: FontWeight.w700)),
      ],
      ))),
      Container(height: 4, color: color),
    ]),
  );
}

class _EnrollmentDetailSection extends StatelessWidget {
  const _EnrollmentDetailSection({required this.icon, required this.title, required this.children});
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AdminCard(
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(width: 36, height: 36, alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFFDDF8EB), borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: const Color(0xFF009E87), size: 19)),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: const TextStyle(color: Color(0xFF173D36), fontWeight: FontWeight.w800, fontSize: 15))),
      ]),
      const SizedBox(height: 8),
      const Divider(color: Color(0xFFCBE8DC)),
      ...children,
    ]),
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
          (start ? accessStart : accessEnd ?? accessStart) ??
              DateTime.now();

      final day = DateTime(
        initial.year,
        initial.month,
        initial.day,
      );

      final first =
      day.isBefore(DateTime(2000)) ? day : DateTime(2000);

      final last = day.isAfter(DateTime(2100, 12, 31))
          ? day
          : DateTime(2100, 12, 31);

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
    if (saving ||
        picking ||
        !formKey.currentState!.validate()) {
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
          error =
          'Could not update enrollment. Please try again.';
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
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)],
              ),
            ),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.manage_accounts_outlined, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Manage enrollment', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('${widget.enrollment.studentName} • ${widget.enrollment.courseName}',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFE0F9F7), fontSize: 11.5)),
              ])),
              IconButton(
                tooltip: 'Close',
                onPressed: saving || picking ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 21),
              ),
            ]),
          ),
          Flexible(child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Form(
              key: formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const _EnrollmentDialogLabel(icon: Icons.verified_user_outlined, title: 'Enrollment status'),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  value: status,
                  isExpanded: true,
                  dropdownColor: Colors.white,
                  style: const TextStyle(color: Color(0xFF173D36), fontWeight: FontWeight.w700, fontSize: 13),
                  decoration: adminFieldDecoration(context).copyWith(
                    filled: true, fillColor: const Color(0xFFF4FBFA),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                  ),
                  items: [
                    for (final value in statuses)
                      DropdownMenuItem(value: value, child: Text(value)),
                    if (!statuses.contains(status))
                      DropdownMenuItem(value: status, child: Text(status)),
                  ],
                  validator: (value) => statuses.contains(value) ? null : 'Select a valid status.',
                  onChanged: saving || picking ? null : (value) {
                    if (value == null) return;
                    setState(() { status = value; error = null; });
                  },
                ),
                const SizedBox(height: 13),
                if (pending)
                  const _EnrollmentDialogNotice(
                    icon: Icons.info_outline_rounded,
                    message: 'Pending enrollment has no content access. Saving clears its access dates.',
                  )
                else ...[
                  const _EnrollmentDialogLabel(icon: Icons.event_available_outlined, title: 'Course access period'),
                  const SizedBox(height: 9),
                  for (final start in [true, false])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DateField(
                        label: start ? 'Access start (local time)' : 'Access end (local time)',
                        value: _date(start ? accessStart : accessEnd),
                        onTap: saving || picking ? null : () => pick(start),
                        onClear: saving || picking || (start ? accessStart : accessEnd) == null
                            ? null : () => clearDate(start),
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
                    decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(11)),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded, size: 18, color: Color(0xFFB42318)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 12))),
                    ]),
                  ),
                ],
              ]),
            ),
          )),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFCBE8DC)))),
            child: Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: saving || picking ? null : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF173D36),
                  side: const BorderSide(color: Color(0xFFCBE8DC)),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              )),
              const SizedBox(width: 10),
              Expanded(child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF007D69), Color(0xFF25C4A4)]),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: const Color(0xFF009E87).withValues(alpha: .15), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: FilledButton(
                  onPressed: saving || picking ? null : save,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    disabledBackgroundColor: const Color(0xFFCBE8DC),
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save changes', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                ),
              )),
            ]),
          ),
        ]),
      ),
    ),
  );

}

class _EnrollmentDialogLabel extends StatelessWidget {
  const _EnrollmentDialogLabel({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(
      width: 29, height: 29, alignment: Alignment.center,
      decoration: BoxDecoration(color: const Color(0xFFDDF8EB), borderRadius: BorderRadius.circular(9)),
      child: Icon(icon, size: 17, color: const Color(0xFF009E87)),
    ),
    const SizedBox(width: 8),
    Text(title, style: const TextStyle(color: Color(0xFF173D36), fontSize: 13, fontWeight: FontWeight.w800)),
  ]);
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
      border: Border.all(color: const Color(0xFFCBE8DC)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 17, color: const Color(0xFF007D69)),
      const SizedBox(width: 9),
      Expanded(child: Text(message, style: const TextStyle(color: Color(0xFF42676D), fontSize: 11.5, height: 1.4))),
    ]),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, this.onTap, this.onClear});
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
          border: Border.all(color: const Color(0xFFCBE8DC)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Container(
            width: 34, height: 34, alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFFDDF8EB), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.calendar_month_outlined, size: 19, color: Color(0xFF009E87)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: Color(0xFF58786F), fontSize: 10.5, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text(value, style: const TextStyle(color: Color(0xFF173D36), fontSize: 12.5, fontWeight: FontWeight.w700)),
          ])),
          if (onClear != null)
            IconButton(
              tooltip: 'Clear date', onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF007D69)),
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          const Icon(Icons.chevron_right_rounded, size: 19, color: Color(0xFF009E87)),
        ]),
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final heading = Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF58786F), fontSize: 12),
        );

        final text = value.trim().isEmpty ? '—' : value;

        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const SizedBox(height: 3),
              SelectableText(text, style: const TextStyle(color: Color(0xFF173D36), fontWeight: FontWeight.w600)),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 170, child: heading),
            Expanded(child: SelectableText(text, style: const TextStyle(color: Color(0xFF173D36), fontWeight: FontWeight.w600))),
          ],
        );
      },
    ),
  );
}

String _date(DateTime? value) {
  if (value == null) return '—';

  final local = value.toLocal();

  String two(int number) =>
      number.toString().padLeft(2, '0');

  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}
