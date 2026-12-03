import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/form_pop_scope.dart';
import '../application/enrollment_wizard_notifier.dart';
import '../data/enrollment_repository.dart';

class EnrollmentWizardScreen extends ConsumerStatefulWidget {
  const EnrollmentWizardScreen({super.key});

  @override
  ConsumerState<EnrollmentWizardScreen> createState() => _EnrollmentWizardScreenState();
}

class _EnrollmentWizardScreenState extends ConsumerState<EnrollmentWizardScreen> {
  final _studentSearchController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();

  static const _primary = Color(0xFF009E87);
  static const _deep = Color(0xFF007D69);
  static const _aqua = Color(0xFF25C4A4);
  static const _mint = Color(0xFFDDF8EB);
  static const _background = Color(0xFFF0FAF5);
  static const _navy = Color(0xFF173D36);
  static const _muted = Color(0xFF58786F);
  static const _border = Color(0xFFCBE8DC);

  @override
  void dispose() {
    _studentSearchController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (!mounted) return;
    if (picked != null) {
      controller.text = picked.toIso8601String().split('T').first;
    }
  }

  InputDecoration _fieldDecoration(String label, IconData icon, {String? helper}) => InputDecoration(
    labelText: label,
    helperText: helper,
    helperMaxLines: 2,
    prefixIcon: Icon(icon, color: _primary, size: 20),
    filled: true,
    fillColor: const Color(0xFFFAFDFC),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _primary, width: 1.6)),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
  );

  Widget _section({required int number, required String title, required String caption, required IconData icon, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [BoxShadow(color: _deep.withValues(alpha: 0.045), blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 36, height: 36, alignment: Alignment.center,
            decoration: BoxDecoration(color: _mint, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: _deep, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$number. $title', style: const TextStyle(color: _navy, fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(caption, style: const TextStyle(color: _muted, fontSize: 12)),
          ])),
        ]),
        const SizedBox(height: 11),
        child,
      ]),
    );
  }

  Widget _header() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    decoration: BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_deep, _primary, _aqua]),
      borderRadius: BorderRadius.circular(19),
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
        Text('ENROLLMENT MANAGEMENT', style: TextStyle(color: _mint, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
        SizedBox(height: 8),
        Text('New Enrollment', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        SizedBox(height: 5),
        Text('Assign a student to a course and set access dates.', style: TextStyle(color: Color(0xFFE7FFFD), fontSize: 12, height: 1.4)),
      ])),
      const SizedBox(width: 12),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(15)),
        child: const Icon(Icons.how_to_reg_rounded, color: Colors.white, size: 24),
      ),
    ]),
  );

  Widget _submitButton({required bool submitting, required VoidCallback onPressed}) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_deep, _primary, _aqua]),
          borderRadius: BorderRadius.circular(13),
          boxShadow: [BoxShadow(color: _primary.withValues(alpha: .20), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: submitting ? null : onPressed,
            child: SizedBox(
              height: 46,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (submitting)
                  const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                else
                  const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 9),
                Text(submitting ? 'Creating...' : 'Create Enrollment', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
              ]),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final wizard = ref.watch(enrollmentWizardProvider);
    final coursesAsync = ref.watch(courseOptionsProvider);
    final colors = context.colors;
    final notifier = ref.read(enrollmentWizardProvider.notifier);

    return FormPopScope(
      child: () {
        if (wizard.isComplete) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 62, height: 62,
                  decoration: const BoxDecoration(color: Color(0xFFDCFCE7), shape: BoxShape.circle),
                  child: Icon(Icons.check_circle_rounded, color: colors.success, size: 36),
                ),
                const SizedBox(height: 16),
                const Text('Enrollment created', textAlign: TextAlign.center,
                    style: TextStyle(color: _navy, fontWeight: FontWeight.w800, fontSize: 22)),
                const SizedBox(height: 8),
                Text('${wizard.studentName} has been enrolled successfully.', textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted, fontSize: 14)),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: notifier.reset,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text('Create another enrollment'),
                  style: OutlinedButton.styleFrom(foregroundColor: _primary, side: const BorderSide(color: _border),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return Container(
      color: _background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _header(),
              const SizedBox(height: 12),
              if (wizard.errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: colors.dangerBg, borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.danger.withValues(alpha: .25))),
                  child: Row(children: [
                    Icon(Icons.error_outline_rounded, color: colors.danger, size: 20),
                    const SizedBox(width: 9),
                    Expanded(child: Text(wizard.errorMessage!, style: TextStyle(color: colors.danger))),
                  ]),
                ),
                const SizedBox(height: 14),
              ],
              _section(number: 1, title: 'Select Student', caption: 'Student to be enrolled', icon: Icons.person_outline_rounded,
                child: wizard.studentUuid != null
                    ? Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    labelStyle: const TextStyle(fontSize: 13, color: _navy),
                    avatar: const Icon(Icons.person_rounded, color: _primary, size: 19),
                    label: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.55),
                      child: Text(wizard.studentName ?? wizard.studentUuid!,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    backgroundColor: _mint,
                    deleteIconColor: _deep,
                    side: const BorderSide(color: _border),
                    onDeleted: () => notifier.setStudent(uuid: '', name: ''),
                  ),
                )
                    : TextField(
                  controller: _studentSearchController,
                  decoration: _fieldDecoration('Search student by name', Icons.search_rounded,
                      helper: 'Select a student from the students list first'),
                ),
              ),
              const SizedBox(height: 10),
              _section(number: 2, title: 'Choose Course', caption: 'Select the course for this enrollment', icon: Icons.menu_book_outlined,
                child: coursesAsync.when(
                  data: (courses) => DropdownButtonFormField<String>(
                    value: courses.any((course) => course.uuid == wizard.courseUuid)
                        ? wizard.courseUuid
                        : null,
                    isExpanded: true,
                    decoration: _fieldDecoration('Select a course', Icons.school_outlined),
                    items: [for (final course in courses)
                      DropdownMenuItem(value: course.uuid, child: Text(course.name, overflow: TextOverflow.ellipsis))],
                    onChanged: (uuid) { if (uuid != null) notifier.setCourse(uuid); },
                  ),
                  loading: () => const LinearProgressIndicator(color: _primary),
                  error: (e, _) => Text('Could not load courses: $e', style: TextStyle(color: colors.danger)),
                ),
              ),
              const SizedBox(height: 10),
              _section(number: 3, title: 'Enrollment Dates', caption: 'Optional start and end dates', icon: Icons.event_available_outlined,
                child: LayoutBuilder(builder: (context, constraints) {
                  final compact = constraints.maxWidth < 460;
                  final startField = TextField(
                    controller: _startDateController,
                    readOnly: true,
                    decoration: _fieldDecoration('Start date', Icons.calendar_today_outlined),
                    onTap: () async {
                      await _pickDate(_startDateController);
                      notifier.setDates(startDate: _startDateController.text);
                    },
                  );
                  final endField = TextField(
                    controller: _endDateController,
                    readOnly: true,
                    decoration: _fieldDecoration('End date', Icons.event_outlined),
                    onTap: () async {
                      await _pickDate(_endDateController);
                      notifier.setDates(endDate: _endDateController.text);
                    },
                  );
                  return compact
                      ? Column(children: [startField, const SizedBox(height: 10), endField])
                      : Row(children: [Expanded(child: startField), const SizedBox(width: 12), Expanded(child: endField)]);
                }),
              ),
              const SizedBox(height: 14),
              _submitButton(submitting: wizard.isSubmitting, onPressed: notifier.submit),
              const SizedBox(height: 12),
            ]),
          ),
        ),
      ),
    );
      }(),
    );
  }
}