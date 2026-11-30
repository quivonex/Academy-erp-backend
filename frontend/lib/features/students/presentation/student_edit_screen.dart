import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/student.dart';
import '../data/student_repository.dart';

// Returns the updated student when opened using showDialog<Student>.
class StudentEditScreen extends ConsumerStatefulWidget {
  const StudentEditScreen({super.key, required this.student});

  final Student student;

  @override
  ConsumerState<StudentEditScreen> createState() => _StudentEditScreenState();
}

class _EditStyle {
  static const primary = Color(0xFF009E87);
  static const dark = Color(0xFF007D69);
  static const aqua = Color(0xFF25C4A4);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const navy = Color(0xFF173D36);
  static const muted = Color(0xFF58786F);
  static const border = Color(0xFFCBE8DC);
  static const white = Colors.white;
}

class _StudentEditScreenState extends ConsumerState<StudentEditScreen> {
  final form = GlobalKey<FormState>();

  late final fields = <String, TextEditingController>{
    'admission': TextEditingController(text: widget.student.admissionNumber),
    'first': TextEditingController(text: widget.student.firstName),
    'last': TextEditingController(text: widget.student.lastName),
    'email': TextEditingController(text: widget.student.email),
    'phone': TextEditingController(text: widget.student.phone),
    'address': TextEditingController(text: widget.student.address),
    'dob': TextEditingController(text: widget.student.dateOfBirth ?? ''),
    'joined': TextEditingController(text: widget.student.joinedDate ?? ''),
  };

  late String gender = widget.student.gender;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String value(String key) => fields[key]!.text.trim();

  String? dateError(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return null;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      return 'Use YYYY-MM-DD';
    }
    final parsed = DateTime.tryParse(text);
    if (parsed == null ||
        parsed.year < 1 ||
        parsed.toIso8601String().substring(0, 10) != text) {
      return 'Enter a valid calendar date';
    }
    return null;
  }

  String? emailValidator(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return null;
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
        ? null
        : 'Enter a valid email';
  }

  InputDecoration _decoration({required String label, String? hint, IconData? icon}) {
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: color, width: width));

    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 13, color: _EditStyle.muted),
      floatingLabelStyle: const TextStyle(fontSize: 14, color: _EditStyle.dark,
          fontWeight: FontWeight.w700),
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: _EditStyle.muted),
      prefixIcon: icon == null ? null : Icon(icon, size: 20, color: _EditStyle.primary),
      filled: true,
      fillColor: _EditStyle.white,
      counterText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 16),
      enabledBorder: outline(_EditStyle.border),
      disabledBorder: outline(_EditStyle.border),
      focusedBorder: outline(_EditStyle.primary, 1.6),
      errorBorder: outline(const Color(0xFFD85F5F)),
      focusedErrorBorder: outline(const Color(0xFFD85F5F), 1.6),
    );
  }

  Widget _field(String key, String label, {
    bool required = false,
    int? maxLength,
    int lines = 1,
    TextInputType? keyboard,
    String? hint,
    String? Function(String?)? validator,
    IconData? icon,
  }) => TextFormField(
    controller: fields[key],
    enabled: !saving,
    maxLength: maxLength,
    maxLines: lines,
    keyboardType: keyboard,
    style: const TextStyle(color: _EditStyle.navy, fontSize: 14, height: 1.35),
    decoration: _decoration(
      label: required ? '$label *' : label,
      hint: hint,
      icon: icon,
    ),
    validator: (raw) {
      final text = (raw ?? '').trim();
      if (required && text.isEmpty) return '$label is required';
      if (maxLength != null && text.runes.length > maxLength) {
        return 'Use at most $maxLength characters';
      }
      return validator?.call(raw);
    },
  );

  Widget _genderDropdown() => DropdownButtonFormField<String>(
    value: {'', 'MALE', 'FEMALE', 'OTHER'}.contains(gender) ? gender : '',
    isExpanded: true,
    style: const TextStyle(color: _EditStyle.navy, fontSize: 14),
    decoration: _decoration(label: 'Gender', icon: Icons.people_outline_rounded),
    items: const [
      DropdownMenuItem(value: '', child: Text('Not specified', overflow: TextOverflow.ellipsis)),
      DropdownMenuItem(value: 'MALE', child: Text('Male')),
      DropdownMenuItem(value: 'FEMALE', child: Text('Female')),
      DropdownMenuItem(value: 'OTHER', child: Text('Other')),
    ],
    onChanged: saving ? null : (next) => setState(() => gender = next ?? ''),
  );

  // Use available dialog width rather than full screen width for field layout.
  Widget _pairRow(BuildContext context, {required Widget left, required Widget right}) =>
      LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            left, const SizedBox(height: 14), right,
          ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: left), const SizedBox(width: 14), Expanded(child: right),
        ]);
      });

  Future<void> save() async {
    if (saving || !(form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() { saving = true; error = null; });

    try {
      final updated = await ref.read(studentRepositoryProvider).update(
        uuid: widget.student.uuid,
        admissionNumber: value('admission'),
        firstName: value('first'),
        lastName: value('last'),
        email: value('email'),
        phone: value('phone'),
        gender: gender,
        address: value('address'),
        dateOfBirth: value('dob').isEmpty ? null : value('dob'),
        joinedDate: value('joined').isEmpty ? null : value('joined'),
      );
      if (!mounted) return;
      setState(() => saving = false);
      Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error =
        'Could not confirm the update. Refresh the profile before retrying.');
      }
    } finally {
      if (mounted && saving) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: !saving,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        backgroundColor: _EditStyle.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 720,
            maxHeight: (screen.height - keyboardInset - 32).clamp(220.0, screen.height).toDouble(),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 17, 10, 17),
              decoration: const BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [_EditStyle.dark, _EditStyle.primary, _EditStyle.aqua],
              )),
              child: Row(children: [
                Container(width: 42, height: 42,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 24)),
                const SizedBox(width: 10),
                const Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Edit Student', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 19, color: Colors.white, fontWeight: FontWeight.w800)),
                    SizedBox(height: 3),
                    Text('Update student information', maxLines: 2,
                        style: TextStyle(color: Color(0xFFECFFF7), fontSize: 12)),
                  ],
                )),
                IconButton(
                  tooltip: 'Close',
                  onPressed: saving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ]),
            ),
            Flexible(child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              child: Form(
                key: form,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _pairRow(context,
                    left: _field('admission', 'Admission number', required: true,
                        maxLength: 50, icon: Icons.badge_outlined),
                    right: _field('email', 'Email', maxLength: 254,
                        keyboard: TextInputType.emailAddress,
                        validator: emailValidator, icon: Icons.mail_outline_rounded),
                  ),
                  const SizedBox(height: 14),
                  _pairRow(context,
                    left: _field('first', 'First name', required: true,
                        maxLength: 100, icon: Icons.person_outline_rounded),
                    right: _field('last', 'Last name', maxLength: 100,
                        icon: Icons.person_outline_rounded),
                  ),
                  const SizedBox(height: 14),
                  _pairRow(context,
                    left: _field('phone', 'Phone', maxLength: 20,
                        keyboard: TextInputType.phone, icon: Icons.call_outlined),
                    right: _genderDropdown(),
                  ),
                  const SizedBox(height: 14),
                  _pairRow(context,
                    left: _field('dob', 'Date of birth', hint: 'YYYY-MM-DD',
                        validator: dateError, icon: Icons.cake_outlined),
                    right: _field('joined', 'Joined date', hint: 'YYYY-MM-DD',
                        validator: dateError, icon: Icons.event_outlined),
                  ),
                  const SizedBox(height: 14),
                  _field('address', 'Address', lines: 3, icon: Icons.location_on_outlined),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    AdminErrorBanner(message: error!),
                  ],
                  if (saving) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(color: _EditStyle.primary),
                  ],
                ]),
              ),
            )),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: const BoxDecoration(color: _EditStyle.background,
                  border: Border(top: BorderSide(color: _EditStyle.border))),
              child: Row(children: [
                Expanded(child: OutlinedButton(
                  onPressed: saving ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _EditStyle.dark,
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    side: const BorderSide(color: _EditStyle.border),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Cancel', maxLines: 1, overflow: TextOverflow.ellipsis),
                )),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: FilledButton(
                  onPressed: saving ? null : save,
                  style: FilledButton.styleFrom(
                    backgroundColor: _EditStyle.primary,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(saving ? 'Saving...' : 'Save changes', maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                )),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
