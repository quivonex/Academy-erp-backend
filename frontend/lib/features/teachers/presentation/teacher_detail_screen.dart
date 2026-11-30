import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/teacher.dart';
import '../data/teacher_repository.dart';

class TeacherDetailScreen extends ConsumerStatefulWidget {
  const TeacherDetailScreen({super.key, required this.teacherUuid});
  final String teacherUuid;

  @override
  ConsumerState<TeacherDetailScreen> createState() =>
      _TeacherDetailScreenState();
}

class _TeacherDetailScreenState extends ConsumerState<TeacherDetailScreen> {
  late Future<Teacher> result;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant TeacherDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacherUuid != widget.teacherUuid) reload();
  }

  void reload() {
    result = ref.read(teacherRepositoryProvider).detail(widget.teacherUuid);
  }

  void goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/teachers');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> toggleStatus(Teacher teacher) async {
    if (busy) return;
    final repository = ref.read(teacherRepositoryProvider);
    final uuid = teacher.uuid;
    setState(() => busy = true);
    try {
      final updated = await repository.setActive(uuid, !teacher.isActive);
      if (!mounted || widget.teacherUuid != uuid) return;
      setState(() => result = Future<Teacher>.value(updated));
      showMessage(updated.isActive
          ? 'Teacher activated successfully.'
          : 'Teacher deactivated successfully.');
    } on ApiException catch (e) {
      if (mounted && widget.teacherUuid == uuid) showMessage(e.message);
    } catch (_) {
      if (mounted && widget.teacherUuid == uuid) {
        showMessage('Could not update teacher status. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> editTeacher(Teacher teacher) async {
    if (busy) return;
    final repository = ref.read(teacherRepositoryProvider);
    final uuid = teacher.uuid;
    setState(() => busy = true);
    try {
      final updated = await showDialog<Teacher>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _EditTeacherDialog(
          teacher: teacher,
          repository: repository,
        ),
      );
      if (!mounted || updated == null || widget.teacherUuid != uuid) return;
      setState(() => result = Future<Teacher>.value(updated));
      showMessage('Teacher updated successfully.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _TeacherDetailTheme.background,
      child: FutureBuilder<Teacher>(
        future: result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: _TeacherDetailTheme.primary,
              ),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            final error = snapshot.error;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: goBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Back to Teachers'),
                    style: TextButton.styleFrom(
                      foregroundColor: _TeacherDetailTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                AdminStateMessage(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load teacher',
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

          final teacher = snapshot.data!;
          final name = teacher.fullName.trim().isEmpty
              ? teacher.employeeId
              : teacher.fullName;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: goBack,
                                icon: const Icon(Icons.arrow_back_rounded, size: 19),
                                label: const Text('Teachers'),
                                style: TextButton.styleFrom(
                                  foregroundColor: _TeacherDetailTheme.darkTeal,
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Refresh teacher',
                            onPressed: busy ? null : () => setState(reload),
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                            style: IconButton.styleFrom(
                              foregroundColor: _TeacherDetailTheme.primary,
                              backgroundColor: _TeacherDetailTheme.mint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _TeacherProfileHero(teacher: teacher, name: name),
                      const SizedBox(height: 12),
                      _TeacherHighlights(teacher: teacher),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined,
                              color: _TeacherDetailTheme.primary, size: 22),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Personal & Professional Details',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: _TeacherDetailTheme.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: _TeacherDetailTheme.cardDecoration(),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth >= 850 ? 4 : 2;
                            const spacing = 9.0;
                            final tileWidth =
                                (constraints.maxWidth - (columns - 1) * spacing) /
                                    columns;
                            return Wrap(
                              spacing: spacing,
                              runSpacing: spacing,
                              children: [
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.badge_outlined,
                                  label: 'Employee ID', value: teacher.employeeId,
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.person_outline_rounded,
                                  label: 'First Name', value: teacher.firstName,
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.person_outline_rounded,
                                  label: 'Last Name', value: teacher.lastName,
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.mail_outline_rounded,
                                  label: 'Email', value: teacher.email,
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.phone_outlined,
                                  label: 'Phone', value: teacher.phone,
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.wc_outlined,
                                  label: 'Gender', value: teacher.gender ?? '',
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.school_outlined,
                                  label: 'Qualification',
                                  value: teacher.qualification ?? '',
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.menu_book_outlined,
                                  label: 'Specialization',
                                  value: teacher.specialization,
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.workspace_premium_outlined,
                                  label: 'Experience',
                                  value: '${teacher.experienceYears} years',
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.event_outlined,
                                  label: 'Joined Date',
                                  value: teacher.joinedDate ?? '',
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.apartment_outlined,
                                  label: 'Academy', value: teacher.firmName ?? '',
                                )),
                                SizedBox(width: tileWidth, child: _TeacherInfoTile(
                                  icon: Icons.location_on_outlined,
                                  label: 'Address', value: teacher.address ?? '',
                                )),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('Manage Faculty', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: _TeacherDetailTheme.navy, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 470;
                          final edit = FilledButton.icon(
                            onPressed: busy ? null : () => editTeacher(teacher),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit Teacher'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _TeacherDetailTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22, vertical: 17,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                              textStyle: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          );
                          final status = OutlinedButton.icon(
                            onPressed: busy ? null : () => toggleStatus(teacher),
                            icon: Icon(teacher.isActive
                                ? Icons.person_off_outlined
                                : Icons.person_outline_rounded, size: 18),
                            label: Text(teacher.isActive
                                ? 'Deactivate Teacher'
                                : 'Activate Teacher'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: teacher.isActive
                                  ? const Color(0xFFB45309)
                                  : _TeacherDetailTheme.darkTeal,
                              side: BorderSide(
                                color: teacher.isActive
                                    ? const Color(0xFFF1C99C)
                                    : _TeacherDetailTheme.border,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 17,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                              textStyle: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          );
                          if (narrow) {
                            return Row(children: [
                              Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: edit)),
                              const SizedBox(width: 8),
                              Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: status)),
                            ]);
                          }
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [edit, status],
                          );
                        },
                      ),
                      if (busy) ...[
                        const SizedBox(height: 14),
                        const LinearProgressIndicator(
                          color: _TeacherDetailTheme.primary,
                          backgroundColor: _TeacherDetailTheme.mint,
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

class _TeacherHighlights extends StatelessWidget {
  const _TeacherHighlights({required this.teacher});

  final Teacher teacher;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      _HighlightTile(
        icon: Icons.workspace_premium_outlined,
        value: '${teacher.experienceYears} yrs',
        label: 'Experience',
      ),
      _HighlightTile(
        icon: Icons.menu_book_outlined,
        value: teacher.specialization.trim().isEmpty
            ? 'Not specified'
            : teacher.specialization,
        label: 'Specialization',
      ),
      _HighlightTile(
        icon: teacher.isActive
            ? Icons.verified_user_outlined
            : Icons.person_off_outlined,
        value: teacher.isActive ? 'Active' : 'Inactive',
        label: 'Faculty status',
      ),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 850 ? 3 : 2;
      const gap = 9.0;
      final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final item in items) SizedBox(width: width, child: item)],
      );
    });
  }
}

class _HighlightTile extends StatelessWidget {
  const _HighlightTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
      decoration: _TeacherDetailTheme.cardDecoration(),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: _TeacherDetailTheme.mint,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: _TeacherDetailTheme.primary, size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(
              color: _TeacherDetailTheme.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            )),
            const SizedBox(height: 4),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _TeacherDetailTheme.navy,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        )),
      ]),
    );
  }
}

class _TeacherDetailTheme {
  static const Color navy = Color(0xFF173D36);
  static const Color primary = Color(0xFF009E87);
  static const Color aqua = Color(0xFF25C4A4);
  static const Color darkTeal = Color(0xFF007D69);
  static const Color mint = Color(0xFFDDF8EB);
  static const Color background = Color(0xFFF0FAF5);
  static const Color border = Color(0xFFCFEADF);
  static const Color muted = Color(0xFF58786F);

  static BoxDecoration cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: darkTeal.withValues(alpha: 0.055),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

class _TeacherProfileHero extends StatelessWidget {
  const _TeacherProfileHero({required this.teacher, required this.name});

  final Teacher teacher;
  final String name;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 500;
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(narrow ? 14 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _TeacherDetailTheme.darkTeal,
            _TeacherDetailTheme.primary,
            _TeacherDetailTheme.aqua,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _TeacherDetailTheme.primary.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -70,
            right: -50,
            child: Container(
              height: 180,
              width: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: narrow ? 52 : 76,
                height: narrow ? 52 : 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  adminInitials(name),
                  style: TextStyle(
                    fontSize: narrow ? 19 : 27,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'FACULTY PROFILE',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFD7FFFA),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: narrow ? 19 : 24,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _HeroPill(
                          icon: Icons.badge_outlined,
                          label: teacher.employeeId,
                        ),
                        _HeroPill(
                          icon: teacher.isActive
                              ? Icons.check_circle_outline_rounded
                              : Icons.do_not_disturb_on_outlined,
                          label: teacher.isActive ? 'Active' : 'Inactive',
                        ),
                      ],
                    ),
                    if (teacher.specialization.trim().isNotEmpty) ...[
                      const SizedBox(height: 11),
                      Text(
                        teacher.specialization,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.white),
        const SizedBox(width: 6),
        Flexible(child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        )),
      ],
    ),
  );
}

class _TeacherInfoTile extends StatelessWidget {
  const _TeacherInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 88),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FCF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _TeacherDetailTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 29,
            width: 29,
            decoration: BoxDecoration(
              color: _TeacherDetailTheme.mint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 16, color: _TeacherDetailTheme.primary),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _TeacherDetailTheme.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                SelectableText(
                  value.trim().isEmpty ? '—' : value,
                  style: const TextStyle(
                    color: _TeacherDetailTheme.navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditTeacherDialog extends StatefulWidget {
  const _EditTeacherDialog({
    required this.teacher,
    required this.repository,
  });

  final Teacher teacher;
  final TeacherRepository repository;

  @override
  State<_EditTeacherDialog> createState() => _EditTeacherDialogState();
}

class _EditTeacherDialogState extends State<_EditTeacherDialog> {
  final formKey = GlobalKey<FormState>();
  late final employeeId = TextEditingController(text: widget.teacher.employeeId);
  late final firstName = TextEditingController(text: widget.teacher.firstName);
  late final lastName = TextEditingController(text: widget.teacher.lastName);
  late final email = TextEditingController(text: widget.teacher.email);
  late final phone = TextEditingController(text: widget.teacher.phone);
  late final qualification = TextEditingController(text: widget.teacher.qualification ?? '');
  late final specialization = TextEditingController(text: widget.teacher.specialization);
  late final experience = TextEditingController(
    text: widget.teacher.experienceYears.toString(),
  );
  late final address = TextEditingController(text: widget.teacher.address ?? '');

  bool saving = false;
  String? error;

  @override
  void dispose() {
    employeeId.dispose();
    firstName.dispose();
    lastName.dispose();
    email.dispose();
    phone.dispose();
    qualification.dispose();
    specialization.dispose();
    experience.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final years = int.parse(experience.text.trim());
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final updated = await widget.repository.update(
        widget.teacher.uuid,
        employeeId: employeeId.text,
        firstName: firstName.text,
        lastName: lastName.text,
        email: email.text,
        phone: phone.text,
        qualification: qualification.text,
        specialization: specialization.text,
        experienceYears: years,
        address: address.text,
      );
      if (!mounted) return;
      setState(() => saving = false);
      Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not update teacher. Please try again.');
      }
    } finally {
      if (mounted && saving) setState(() => saving = false);
    }
  }

  Widget field({
    required String label,
    required TextEditingController controller,
    bool mandatory = false,
    int? maxLength,
    int maxLines = 1,
    TextInputType? keyboardType,
    FormFieldValidator<String>? validator,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    return FieldLabel(
      label: label,
      required: mandatory,
      child: TextFormField(
        controller: controller,
        enabled: !saving,
        maxLength: maxLength,
        maxLines: maxLines,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autocorrect: keyboardType != TextInputType.emailAddress,
        decoration: adminFieldDecoration(
          context,
          hint: mandatory ? 'Enter ${label.toLowerCase()}' : 'Optional',
        ),
        validator: validator ?? (mandatory ? requiredField : null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AdminFormDialog(
      icon: Icons.edit_outlined,
      title: 'Edit teacher',
      subtitle: 'Update this teacher’s information.',
      onClose: saving ? null : () => Navigator.of(context).pop(),
      body: Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            field(
              label: 'Employee ID',
              controller: employeeId,
              mandatory: true,
              maxLength: 50,
            ),
            const SizedBox(height: 16),
            FormRow(
              left: field(
                label: 'First name',
                controller: firstName,
                mandatory: true,
                maxLength: 100,
              ),
              right: field(
                label: 'Last name',
                controller: lastName,
                maxLength: 100,
              ),
            ),
            const SizedBox(height: 16),
            field(
              label: 'Email',
              controller: email,
              maxLength: 254,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return null;
                return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                    .hasMatch(text)
                    ? null
                    : 'Enter a valid email';
              },
            ),
            const SizedBox(height: 16),
            field(
              label: 'Phone',
              controller: phone,
              maxLength: 20,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            field(
              label: 'Qualification',
              controller: qualification,
              maxLength: 255,
            ),
            const SizedBox(height: 16),
            field(
              label: 'Specialization',
              controller: specialization,
              maxLength: 255,
            ),
            const SizedBox(height: 16),
            field(
              label: 'Experience years',
              controller: experience,
              mandatory: true,
              keyboardType: TextInputType.number,
              validator: (value) {
                final years = int.tryParse((value ?? '').trim());
                return years == null || years < 0
                    ? 'Enter a whole number, 0 or greater'
                    : null;
              },
            ),
            const SizedBox(height: 16),
            field(
              label: 'Address',
              controller: address,
              maxLines: 3,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
            ),
            if (error != null) ...[
              const SizedBox(height: 16),
              AdminErrorBanner(message: error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        GradientButton(
          label: 'Save changes',
          icon: Icons.check_rounded,
          loading: saving,
          onPressed: saving ? null : save,
        ),
      ],
    ),
  );
}

String? requiredField(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;

