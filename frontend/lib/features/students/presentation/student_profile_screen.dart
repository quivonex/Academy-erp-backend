import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../data/student.dart';
import '../data/student_repository.dart';
import 'student_edit_screen.dart';

class StudentProfileScreen extends ConsumerStatefulWidget {
  const StudentProfileScreen({super.key, required this.studentUuid});

  final String studentUuid;

  @override
  ConsumerState<StudentProfileScreen> createState() =>
      _StudentProfileScreenState();
}

class _StudentProfileScreenState extends ConsumerState<StudentProfileScreen> {
  late Future<Student> result;
  bool changing = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant StudentProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.studentUuid != widget.studentUuid) reload();
  }

  void reload() {
    result = ref.read(studentRepositoryProvider).detail(widget.studentUuid);
  }

  Future<void> toggle(Student student) async {
    if (changing) return;
    final repository = ref.read(studentRepositoryProvider);
    final studentUuid = student.uuid;
    setState(() => changing = true);
    try {
      final updated = await repository.setActive(
        studentUuid,
        !student.isActive,
      );
      if (!mounted || widget.studentUuid != studentUuid) return;
      setState(() => result = Future<Student>.value(updated));
      AppToast.success(updated.isActive
          ? 'Student activated successfully.'
          : 'Student deactivated successfully.');
    } on ApiException catch (e) {
      if (mounted && widget.studentUuid == studentUuid) {
        AppToast.error(e.message);
      }
    } catch (_) {
      if (mounted && widget.studentUuid == studentUuid) {
        AppToast.error('Could not update student status. Please try again.');
      }
    } finally {
      if (mounted) setState(() => changing = false);
    }
  }

  Future<void> showEnableLoginDialog(Student student) async {
    if (changing) return;
    final repository = ref.read(studentRepositoryProvider);
    final studentUuid = student.uuid;
    setState(() => changing = true);
    try {
      final enabled = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _EnableLoginDialog(
          repository: repository,
          studentUuid: studentUuid,
          initialEmail: student.email,
        ),
      );
      if (!mounted || enabled != true || widget.studentUuid != studentUuid) {
        return;
      }
      setState(reload);
      AppToast.success('Student login enabled successfully.');
    } finally {
      if (mounted) setState(() => changing = false);
    }
  }

  Future<void> editStudent(Student student) async {
    if (changing) return;

    final uuid = student.uuid;
    setState(() => changing = true);

    try {
      final updated = await showDialog<Student>(
        context: context,
        barrierDismissible: false,
        builder: (_) => StudentEditScreen(student: student),
      );

      if (!mounted || updated == null || widget.studentUuid != uuid) {
        return;
      }

      setState(() {
        result = Future<Student>.value(updated);
      });

      AppToast.success('Student updated successfully.');
    } finally {
      if (mounted) setState(() => changing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _StudentPalette.background,
      child: FutureBuilder<Student>(
        future: result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: _StudentPalette.primary),
            );
          }
          if (snapshot.hasError || !snapshot.hasData) {
            final error = snapshot.error;
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                AdminStateMessage(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load student',
                  message: error is ApiException ? error.message : 'Please try again.',
                  actionLabel: 'Retry',
                  onAction: () => setState(reload),
                  isError: true,
                ),
              ],
            );
          }

          final student = snapshot.data!;
          final name = student.fullName.trim().isEmpty
              ? student.admissionNumber
              : student.fullName;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _StudentHero(
                        student: student,
                        name: name,
                        onRefresh: changing ? null : () => setState(reload),
                      ),
                      const SizedBox(height: 22),
                      const _StudentSectionHeading(
                        icon: Icons.person_outline_rounded,
                        text: 'Student Information',
                      ),
                      const SizedBox(height: 12),
                      _StudentDetailsCard(
                        items: [
                          _StudentInfoData(Icons.badge_outlined, 'Admission number', student.admissionNumber),
                          _StudentInfoData(Icons.mail_outline_rounded, 'Email', student.email),
                          _StudentInfoData(Icons.phone_outlined, 'Phone', student.phone),
                          _StudentInfoData(Icons.wc_rounded, 'Gender', student.gender),
                          _StudentInfoData(Icons.cake_outlined, 'Date of birth', student.dateOfBirth ?? ''),
                          _StudentInfoData(Icons.event_available_outlined, 'Joined', student.joinedDate ?? ''),
                          _StudentInfoData(Icons.school_outlined, 'Academy', student.firmName ?? ''),
                          _StudentInfoData(Icons.verified_user_outlined, 'Status', student.isActive ? 'Active' : 'Inactive'),
                          _StudentInfoData(Icons.location_on_outlined, 'Address', student.address),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const _StudentSectionHeading(
                        icon: Icons.settings_outlined,
                        text: 'Manage Student',
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxWidth < 580;
                          final buttons = <Widget>[
                            _StudentActionButton(
                              label: 'Edit student',
                              icon: Icons.edit_outlined,
                              primary: true,
                              onPressed: changing ? null : () => editStudent(student),
                            ),
                            _StudentActionButton(
                              label: 'Enable student login',
                              icon: Icons.lock_open_rounded,
                              onPressed: changing ? null : () => showEnableLoginDialog(student),
                            ),
                            _StudentActionButton(
                              label: student.isActive ? 'Deactivate student' : 'Activate student',
                              icon: student.isActive ? Icons.person_off_outlined : Icons.person_outline_rounded,
                              warning: student.isActive,
                              onPressed: changing ? null : () => toggle(student),
                            ),
                          ];
                          if (compact) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < buttons.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 10),
                                  buttons[i],
                                ],
                              ],
                            );
                          }
                          return Wrap(spacing: 12, runSpacing: 12, children: buttons);
                        },
                      ),
                      if (changing) ...[
                        const SizedBox(height: 16),
                        const LinearProgressIndicator(
                          color: _StudentPalette.primary,
                          backgroundColor: _StudentPalette.mint,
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

class _StudentPalette {
  static const primary = Color(0xFF009E87);
  static const dark = Color(0xFF007D69);
  static const aqua = Color(0xFF25C4A4);
  static const navy = Color(0xFF173D36);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const border = Color(0xFFCEE9DE);
  static const muted = Color(0xFF58786F);

  static BoxDecoration card = BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Colors.white, Color(0xFFF3FCF7)],
    ),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: dark.withValues(alpha: 0.055),
        blurRadius: 20,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

class _StudentHero extends StatelessWidget {
  const _StudentHero({
    required this.student,
    required this.name,
    required this.onRefresh,
  });

  final Student student;
  final String name;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(16), // Reduced padding from 20
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_StudentPalette.dark, _StudentPalette.primary, _StudentPalette.aqua],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _StudentPalette.primary.withValues(alpha: 0.20),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -75,
            top: -90,
            child: Container(
              width: 210,
              height: 210,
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
                      'STUDENT PROFILE',
                      style: TextStyle(color: Color(0xFFDCFFFB), fontWeight: FontWeight.w800, fontSize: 10, letterSpacing: 1.2),
                    ),
                  ),
                  Material(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: onRefresh,
                      borderRadius: BorderRadius.circular(10),
                      child: const Padding(
                        padding: EdgeInsets.all(6.0),
                        child: Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 52, // Reduced from 62
                    width: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      adminInitials(name),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          softWrap: true,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 20, height: 1.2, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _StudentHeroBadge(icon: Icons.badge_outlined, text: student.admissionNumber),
                            _StudentHeroBadge(
                              icon: student.isActive ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
                              text: student.isActive ? 'Active' : 'Inactive',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if ((student.firmName ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.school_outlined, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(student.firmName!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StudentHeroBadge extends StatelessWidget {
  const _StudentHeroBadge({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), // Reduced padding
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withValues(alpha: 0.23)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 13),
        const SizedBox(width: 4),
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
      ],
    ),
  );
}

class _StudentSectionHeading extends StatelessWidget {
  const _StudentSectionHeading({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: _StudentPalette.primary, size: 22),
      const SizedBox(width: 9),
      Expanded(child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _StudentPalette.navy, fontSize: 18, height: 1.2, fontWeight: FontWeight.w800))),
    ],
  );
}

class _StudentInfoData {
  const _StudentInfoData(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
}

class _StudentDetailsCard extends StatelessWidget {
  const _StudentDetailsCard({required this.items});
  final List<_StudentInfoData> items;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _StudentPalette.card,
    child: LayoutBuilder(
      builder: (context, constraints) {
        // Changed threshold from 650 to 380 to show 2 columns side-by-side on more screens
        final columns = constraints.maxWidth >= 380 ? 2 : 1;
        const gap = 12.0;
        final tileWidth = (constraints.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: tileWidth,
                child: _StudentInfoTile(item: item),
              ),
          ],
        );
      },
    ),
  );
}

class _StudentInfoTile extends StatelessWidget {
  const _StudentInfoTile({required this.item});
  final _StudentInfoData item;

  @override
  Widget build(BuildContext context) {
    final value = item.value.trim();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF1FAF5)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _StudentPalette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _StudentPalette.mint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(item.icon, color: _StudentPalette.primary, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.label, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _StudentPalette.muted, fontWeight: FontWeight.w600, fontSize: 12, height: 1.3)),
                const SizedBox(height: 5),
                SelectableText(
                  value.isEmpty ? '—' : value,
                  style: const TextStyle(color: _StudentPalette.navy, fontWeight: FontWeight.w700, fontSize: 14, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentActionButton extends StatelessWidget {
  const _StudentActionButton({required this.label, required this.icon, required this.onPressed, this.primary = false, this.warning = false});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final radius = RoundedRectangleBorder(borderRadius: BorderRadius.circular(13));
    if (primary) {
      return FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label, textAlign: TextAlign.center, softWrap: true,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        style: FilledButton.styleFrom(
          backgroundColor: _StudentPalette.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: radius,
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, textAlign: TextAlign.center, softWrap: true,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      style: OutlinedButton.styleFrom(
        foregroundColor: warning ? const Color(0xFFB45309) : _StudentPalette.dark,
        backgroundColor: Colors.white,
        side: BorderSide(color: warning ? const Color(0xFFF3D0A1) : _StudentPalette.border),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: radius,
      ),
    );
  }
}

class _EnableLoginDialog extends StatefulWidget {
  const _EnableLoginDialog({
    required this.repository,
    required this.studentUuid,
    required this.initialEmail,
  });

  final StudentRepository repository;
  final String studentUuid;
  final String initialEmail;

  @override
  State<_EnableLoginDialog> createState() => _EnableLoginDialogState();
}

class _EnableLoginDialogState extends State<_EnableLoginDialog> {
  final form = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.initialEmail);
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool saving = false;
  bool obscure = true;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (saving) return;
    if (!(form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.repository.enableLogin(
        widget.studentUuid,
        email: email.text.trim(),
        password: password.text,
        confirmPassword: confirm.text,
      );
      if (!mounted) return;
      setState(() => saving = false);
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not enable login. Please try again.');
      }
    } finally {
      if (mounted && saving) setState(() => saving = false);
    }
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _StudentPalette.muted, fontSize: 13),
      prefixIcon: Icon(icon, size: 20, color: _StudentPalette.primary),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF6FCF8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: border(_StudentPalette.border),
      focusedBorder: border(_StudentPalette.primary, 1.6),
      errorBorder: border(const Color(0xFFDC5555)),
      focusedErrorBorder: border(const Color(0xFFDC5555), 1.6),
    );
  }

  Widget _label(String value) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      value,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: _StudentPalette.navy,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final availableHeight = MediaQuery.sizeOf(context).height;

    return PopScope(
      canPop: !saving,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 480,
            maxHeight: availableHeight * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)],
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: const Icon(Icons.lock_open_rounded, color: Colors.white, size: 23),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Enable Student Login',
                              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                          SizedBox(height: 4),
                          Text('Set up secure student access',
                              style: TextStyle(color: Color(0xFFE6FFF5), fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: saving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  child: Form(
                    key: form,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _StudentPalette.mint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.shield_outlined, size: 18, color: _StudentPalette.dark),
                              SizedBox(width: 9),
                              Expanded(
                                child: Text('Login credentials will be used by this student to access the academy.',
                                    style: TextStyle(fontSize: 13, color: _StudentPalette.dark, height: 1.4)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        _label('Email address *'),
                        TextFormField(
                          controller: email,
                          style: const TextStyle(fontSize: 14, color: _StudentPalette.navy),
                          enabled: !saving,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          decoration: _inputDecoration(hint: 'student@academy.edu', icon: Icons.mail_outline_rounded),
                          validator: (value) {
                            final text = (value ?? '').trim();
                            return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
                                ? null : 'Enter a valid email';
                          },
                        ),
                        const SizedBox(height: 17),
                        _label('Password *'),
                        TextFormField(
                          controller: password,
                          style: const TextStyle(fontSize: 14, color: _StudentPalette.navy),
                          enabled: !saving,
                          obscureText: obscure,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.next,
                          decoration: _inputDecoration(
                            hint: 'Minimum 8 characters',
                            icon: Icons.lock_outline_rounded,
                            suffixIcon: IconButton(
                              tooltip: obscure ? 'Show passwords' : 'Hide passwords',
                              onPressed: saving ? null : () => setState(() => obscure = !obscure),
                              icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                  color: _StudentPalette.dark),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.length < 8) return 'Use at least 8 characters';
                            if (value != value.trim()) return 'Avoid spaces at the start or end';
                            return null;
                          },
                        ),
                        const SizedBox(height: 17),
                        _label('Confirm password *'),
                        TextFormField(
                          controller: confirm,
                          style: const TextStyle(fontSize: 14, color: _StudentPalette.navy),
                          enabled: !saving,
                          obscureText: obscure,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          decoration: _inputDecoration(
                            hint: 'Re-enter password',
                            icon: Icons.verified_user_outlined,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Confirm your password';
                            return value != password.text ? 'Passwords do not match' : null;
                          },
                          onFieldSubmitted: (_) => submit(),
                        ),
                        if (error != null) ...[
                          const SizedBox(height: 16),
                          AdminErrorBanner(message: error!),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 13, 18, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: _StudentPalette.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: saving ? null : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _StudentPalette.dark,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: _StudentPalette.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: saving ? null : submit,
                        icon: saving
                            ? const SizedBox(width: 17, height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: Text(saving ? 'Enabling...' : 'Enable Login'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _StudentPalette.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
}