import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../data/assignment.dart';
import '../data/assignment_repository.dart';

class AssignmentEditScreen extends ConsumerStatefulWidget {
  const AssignmentEditScreen({
    super.key,
    required this.assignment,
  });

  final Assignment assignment;

  @override
  ConsumerState<AssignmentEditScreen> createState() =>
      _AssignmentEditScreenState();
}

class _AssignmentEditScreenState
    extends ConsumerState<AssignmentEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _instructions;

  DateTime? _dueAt;
  late bool _allowLateSubmission;

  bool _saving = false;
  bool _choosingDue = false;
  String? _error;

  bool get _busy => _saving || _choosingDue;

  @override
  void initState() {
    super.initState();

    final assignment = widget.assignment;

    _title = TextEditingController(
      text: assignment.title,
    );
    _description = TextEditingController(
      text: assignment.description,
    );
    _instructions = TextEditingController(
      text: assignment.instructions,
    );

    _dueAt = assignment.dueAt?.toLocal();
    _allowLateSubmission = assignment.allowLateSubmission;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _instructions.dispose();
    super.dispose();
  }

  String _dueLabel() {
    final date = _dueAt;

    if (date == null) return 'No deadline';

    String two(int value) =>
        value.toString().padLeft(2, '0');

    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  Future<void> _chooseDue() async {
    if (_busy) return;

    setState(() => _choosingDue = true);

    try {
      final initial = _dueAt ?? DateTime.now();

      final date = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(1),
        lastDate: DateTime(9999, 12, 31),
      );

      if (!mounted || date == null) return;

      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
      );

      if (!mounted || time == null) return;

      setState(() {
        _dueAt = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );
        _error = null;
      });
    } finally {
      if (mounted) {
        setState(() => _choosingDue = false);
      }
    }
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) {
      return;
    }

    final title = _title.text.trim();
    final description = _description.text.trim();
    final instructions = _instructions.text.trim();
    final dueAt = _dueAt;
    final allowLateSubmission = _allowLateSubmission;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final updated = await ref
          .read(assignmentRepositoryProvider)
          .update(
        uuid: widget.assignment.uuid,
        title: title,
        description: description,
        instructions: instructions,
        dueAt: dueAt,
        allowLateSubmission: allowLateSubmission,
      );

      if (!mounted) return;

      Navigator.of(context).pop(updated);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
          'Could not save the assignment. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignment = widget.assignment;
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < 520;

    // Scoped styling: no changes to the app-wide theme or backend logic.
    final localizedTheme = Theme.of(context).copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _AssignmentUi.green,
        primary: _AssignmentUi.green,
        secondary: _AssignmentUi.teal,
        surface: _AssignmentUi.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _AssignmentUi.white,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _AssignmentUi.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _AssignmentUi.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _AssignmentUi.green, width: 1.7),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDC5555)),
        ),
        floatingLabelStyle: const TextStyle(color: _AssignmentUi.green),
      ),
      textTheme: Theme.of(context).textTheme.apply(
        bodyColor: _AssignmentUi.navy,
        displayColor: _AssignmentUi.navy,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
              ? _AssignmentUi.white
              : _AssignmentUi.green,
        ),
        trackColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
              ? _AssignmentUi.green
              : _AssignmentUi.background,
        ),
      ),
    );

    return Theme(
      data: localizedTheme,
      child: PopScope(
        canPop: !_busy,
        child: Dialog(
          insetPadding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 24,
            vertical: 20,
          ),
          backgroundColor: _AssignmentUi.background,
          surfaceTintColor: _AssignmentUi.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 650,
              maxHeight: size.height * .88,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Teal gradient header matching the academy theme.
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_AssignmentUi.darkTeal, _AssignmentUi.green, _AssignmentUi.teal],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 18 : 24,
                      15,
                      compact ? 12 : 16,
                      15,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: _AssignmentUi.white.withValues(alpha: .20),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.edit_note_rounded,
                            color: _AssignmentUi.white,
                            size: 27,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Edit Assignment',
                                style: TextStyle(
                                  color: _AssignmentUi.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 20,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                assignment.courseName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _AssignmentUi.white.withValues(alpha: .92),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: _busy ? null : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded,
                              color: _AssignmentUi.white),
                        ),
                      ],
                    ),
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(compact ? 12 : 18),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _AssignmentSurface(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.info_outline_rounded,
                                    color: _AssignmentUi.green, size: 21),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Assignments with student submissions cannot be edited.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.35,
                                      fontWeight: FontWeight.w600,
                                      color: _AssignmentUi.darkTeal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _AssignmentSurface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _AssignmentSectionHeading(
                                  icon: Icons.description_outlined,
                                  title: 'Assignment Details',
                                  caption: 'Update the title and learning instructions',
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _title,
                                  enabled: !_busy,
                                  maxLength: 255,
                                  textCapitalization: TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Assignment Title *',
                                    counterText: '',
                                    prefixIcon: Icon(Icons.title_rounded,
                                        color: _AssignmentUi.green),
                                  ),
                                  validator: (value) {
                                    final title = value?.trim() ?? '';
                                    if (title.isEmpty) return 'Enter an assignment title.';
                                    if (title.length > 255) {
                                      return 'Use 255 characters or fewer.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _description,
                                  enabled: !_busy,
                                  minLines: 2,
                                  maxLines: 6,
                                  textCapitalization: TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Description',
                                    alignLabelWithHint: true,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _instructions,
                                  enabled: !_busy,
                                  minLines: 2,
                                  maxLines: 8,
                                  textCapitalization: TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Instructions',
                                    alignLabelWithHint: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _AssignmentSurface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _AssignmentSectionHeading(
                                  icon: Icons.event_outlined,
                                  title: 'Submission Settings',
                                  caption: 'Deadline and late submission preferences',
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _AssignmentUi.background,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _AssignmentUi.teal.withValues(alpha: .28),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_month_rounded,
                                          color: _AssignmentUi.green, size: 26),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Submission deadline',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: _AssignmentUi.green,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _dueLabel(),
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: _AssignmentUi.navy,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            const Text(
                                              'Shown in your device\'s local time',
                                              style: TextStyle(fontSize: 11, color: _AssignmentUi.muted),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 9,
                                  runSpacing: 9,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: _busy ? null : _chooseDue,
                                      icon: const Icon(Icons.edit_calendar_rounded, size: 19),
                                      label: Text(_dueAt == null
                                          ? 'Set deadline'
                                          : 'Change deadline'),
                                    ),
                                    if (_dueAt != null)
                                      TextButton.icon(
                                        onPressed: _busy
                                            ? null
                                            : () => setState(() {
                                          _dueAt = null;
                                          _error = null;
                                        }),
                                        icon: const Icon(Icons.close_rounded, size: 18),
                                        label: const Text('Remove deadline'),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: _AssignmentUi.green.withValues(alpha: .18),
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: SwitchListTile.adaptive(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 0,
                                    ),
                                    title: const Text(
                                      'Allow late submissions',
                                      style: TextStyle(fontWeight: FontWeight.w700,
                                          color: _AssignmentUi.navy, fontSize: 14),
                                    ),
                                    subtitle: const Text(
                                      'Students can submit after the deadline when enabled.',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    value: _allowLateSubmission,
                                    onChanged: _busy
                                        ? null
                                        : (value) => setState(
                                            () => _allowLateSubmission = value),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3F2),
                                border: Border.all(color: const Color(0xFFF3BCB7)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline_rounded,
                                      color: Color(0xFFB42318)),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(_error!, style: const TextStyle(color: Color(0xFFB42318)))),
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
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 14 : 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _AssignmentUi.white,
                    border: Border(top: BorderSide(
                      color: _AssignmentUi.green.withValues(alpha: .14),
                    )),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _busy ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_AssignmentUi.green, _AssignmentUi.teal],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: _AssignmentUi.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 17,
                                vertical: 14,
                              ),
                            ),
                            onPressed: _busy ? null : _save,
                            icon: _saving
                                ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _AssignmentUi.white,
                              ),
                            )
                                : const Icon(Icons.check_rounded, size: 19),
                            label: Text(_saving ? 'Saving...' : 'Save Changes'),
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
    );
  }
}

class _AssignmentUi {
  static const green = Color(0xFF009E87);
  static const teal = Color(0xFF25C4A4);
  static const darkTeal = Color(0xFF007D69);
  static const navy = Color(0xFF173D36);
  static const muted = Color(0xFF58786F);
  static const border = Color(0xFFCDEBDF);
  static const background = Color(0xFFF0FAF5);
  static const white = Color(0xFFFFFFFF);
}

class _AssignmentSurface extends StatelessWidget {
  const _AssignmentSurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [_AssignmentUi.white, Color(0xFFF5FCF8)],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: _AssignmentUi.border,
      ),
      boxShadow: [
        BoxShadow(
          color: _AssignmentUi.green.withValues(alpha: .055),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class _AssignmentSectionHeading extends StatelessWidget {
  const _AssignmentSectionHeading({
    required this.icon,
    required this.title,
    required this.caption,
  });
  final IconData icon;
  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: _AssignmentUi.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _AssignmentUi.green, size: 20),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: _AssignmentUi.navy,
              ),
            ),
            const SizedBox(height: 3),
            Text(caption, style: const TextStyle(fontSize: 13, color: _AssignmentUi.muted)),
          ],
        ),
      ),
    ],
  );
}

