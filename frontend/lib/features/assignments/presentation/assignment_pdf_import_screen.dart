import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../courses/data/course.dart';
import '../../courses/data/course_repository.dart';
import '../data/assignment_repository.dart';

class AssignmentPdfImportScreen extends ConsumerStatefulWidget {
  const AssignmentPdfImportScreen({super.key});

  @override
  ConsumerState<AssignmentPdfImportScreen> createState() =>
      _AssignmentPdfImportScreenState();
}

class _AssignmentPdfImportScreenState
    extends ConsumerState<AssignmentPdfImportScreen> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final description = TextEditingController();
  final instructions = TextEditingController();

  List<Course> courses = [];
  String? courseUuid;
  PlatformFile? selectedPdf;

  bool loadingCourses = false;
  bool picking = false;
  bool importing = false;
  bool imported = false;

  String? importedUuid;
  String? courseError;
  String? error;

  bool get locked => importing || picking;

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    instructions.dispose();
    super.dispose();
  }

  Future<void> loadCourses() async {
    if (loadingCourses || locked || imported) return;

    setState(() {
      loadingCourses = true;
      courseError = null;
    });

    try {
      final all = <String, Course>{};
      final repository = ref.read(courseRepositoryProvider);

      for (var page = 1; ; page++) {
        final data = await repository.list(page: page);

        if (!mounted) return;

        for (final course in data.results) {
          if (course.isActive) {
            all[course.uuid] = course;
          }
        }

        if (page * 20 >= data.count) break;
      }

      if (!mounted) return;

      setState(() {
        courses = all.values.toList();
        if (!all.containsKey(courseUuid)) courseUuid = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => courseError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          courseError = 'Could not load courses. Please retry.';
        });
      }
    } finally {
      if (mounted) setState(() => loadingCourses = false);
    }
  }

  String? pdfError(PlatformFile? file) {
    if (file == null) return 'Please select a PDF file.';

    final bytes = file.bytes;

    if (!file.name.toLowerCase().endsWith('.pdf')) {
      return 'Only PDF files are allowed.';
    }

    if (bytes == null || bytes.isEmpty) {
      return 'Could not read this PDF. Select the file again.';
    }

    if (file.size > 10 * 1024 * 1024 ||
        bytes.length > 10 * 1024 * 1024) {
      return 'PDF size must not exceed 10 MB.';
    }

    const header = [0x25, 0x50, 0x44, 0x46, 0x2D];

    if (bytes.length < header.length) {
      return 'Selected file is not a valid PDF.';
    }

    for (var i = 0; i < header.length; i++) {
      if (bytes[i] != header[i]) {
        return 'Selected file is not a valid PDF.';
      }
    }

    return null;
  }

  Future<void> choosePdf() async {
    if (locked || imported) return;

    setState(() => picking = true);

    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
        withData: true,
      );

      if (!mounted || picked == null || picked.files.isEmpty) return;

      final file = picked.files.single;
      final message = pdfError(file);

      setState(() {
        selectedPdf = message == null ? file : null;
        error = message;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not select PDF. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  void reviewImport() {
    if (locked) return;

    context.go(
      importedUuid == null
          ? '/assignments'
          : '/assignments/$importedUuid',
    );
  }

  Future<void> importPdf() async {
    if (locked ||
        imported ||
        loadingCourses ||
        courseError != null) {
      return;
    }

    if (!form.currentState!.validate()) return;

    final message = pdfError(selectedPdf);

    if (message != null) {
      setState(() => error = message);
      return;
    }

    setState(() {
      importing = true;
      error = null;
    });

    try {
      final data = await ref.read(assignmentRepositoryProvider).importPdf(
        courseUuid: courseUuid!,
        title: title.text.trim(),
        description: description.text.trim(),
        instructions: instructions.text.trim(),
        pdfBytes: selectedPdf!.bytes!,
        pdfFileName: selectedPdf!.name,
      );

      if (!mounted) return;

// The request succeeded; prevent another POST
// even if navigation fails.
      setState(() => imported = true);

      final assignment = data['assignment'];
      final uuid = assignment is Map
          ? assignment['uuid']?.toString() ?? ''
          : '';

      if (!RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
        r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(uuid)) {
        setState(() {
          error = 'PDF imported, but its detail link was unavailable. '
              'Open the assignments list to review it.';
        });
        return;
      }

      setState(() => importedUuid = uuid);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'PDF imported. Review questions before publishing.',
          ),
        ),
      );

      context.go('/assignments/$uuid');
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = imported
              ? 'PDF imported. Open the assignment to review it.'
              : 'Could not import PDF. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editable = !locked && !imported;
    const teal = Color(0xFF009E87);
    const darkTeal = Color(0xFF007D69);
    const aqua = Color(0xFF25C4A4);
    const navy = Color(0xFF173D36);
    const muted = Color(0xFF58786F);
    const mint = Color(0xFFDDF8EB);
    const border = Color(0xFFCDEBDF);

    BoxDecoration panelDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: border),
      boxShadow: [BoxShadow(color: darkTeal.withValues(alpha: 0.055), blurRadius: 16, offset: const Offset(0, 5))],
    );

    Widget sectionHeading(IconData icon, String heading, String subtitle) => Row(
      children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: mint, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: teal, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(heading, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: navy)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: muted)),
        ])),
      ],
    );

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: teal, primary: teal, secondary: aqua, surface: Colors.white),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: const Color(0xFFF9FDFB),
          hintStyle: const TextStyle(fontSize: 14, color: muted),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: teal, width: 1.6)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD94848))),
          focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD94848), width: 1.5)),
        ),
      ),
      child: PopScope(
        canPop: !locked,
        child: ColoredBox(
          color: const Color(0xFFF0FAF5),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Center(child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [darkTeal, teal, aqua], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [BoxShadow(color: teal.withValues(alpha: .14), blurRadius: 18, offset: const Offset(0, 7))],
                    ),
                    child: Stack(children: [
                      Positioned(right: -55, top: -65, child: Container(
                        width: 175, height: 175,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .08)),
                      )),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Row(children: [
                            Icon(Icons.assignment_outlined, color: Color(0xFFE5FFFC), size: 17),
                            SizedBox(width: 7),
                            Text('EVALUATION HUB  /  PDF IMPORT',
                                style: TextStyle(fontSize: 12, letterSpacing: .6, fontWeight: FontWeight.w800, color: Color(0xFFE5FFFC))),
                          ]),
                          const SizedBox(height: 14),
                          const Text('Import Assignment from PDF',
                              style: TextStyle(fontSize: 24, height: 1.2, fontWeight: FontWeight.w800, color: Colors.white)),
                          const SizedBox(height: 7),
                          Text('Upload a PDF, then review extracted questions before publishing.',
                              style: TextStyle(fontSize: 14, height: 1.4, color: Colors.white.withValues(alpha: .90))),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Form(
                    key: form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Container(
                        padding: const EdgeInsets.all(17), decoration: panelDecoration(),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          sectionHeading(Icons.description_outlined, 'Assignment Details', 'Choose a course and enter the assignment information'),
                          const SizedBox(height: 17),
                          FieldLabel(
                            label: 'Course', required: true,
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('${courseUuid}_${courses.length}'),
                              value: courseUuid, isExpanded: true,
                              decoration: adminFieldDecoration(context, hint: 'Choose an active course'),
                              items: [for (final course in courses) DropdownMenuItem(
                                value: course.uuid,
                                child: Text('${course.name} (${course.code})', overflow: TextOverflow.ellipsis),
                              )],
                              onChanged: editable && !loadingCourses && courseError == null ? (value) {
                                setState(() { courseUuid = value; error = null; });
                              } : null,
                              validator: (v) => v == null || !courses.any((c) => c.uuid == v)
                                  ? 'Please select an active course.' : null,
                            ),
                          ),
                          if (loadingCourses) ...[
                            const SizedBox(height: 8),
                            const LinearProgressIndicator(color: teal),
                          ],
                          if (courseError != null) ...[
                            const SizedBox(height: 12),
                            AdminErrorBanner(message: courseError!),
                            Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                              onPressed: editable ? loadCourses : null,
                              icon: const Icon(Icons.refresh_rounded), label: const Text('Retry courses'),
                            )),
                          ],
                          if (!loadingCourses && courseError == null && courses.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text('No active courses available. Create or activate a course first.'),
                            ),
                          const SizedBox(height: 13),
                          FieldLabel(
                            label: 'Assignment title', required: true,
                            child: TextFormField(
                              controller: title, enabled: editable, maxLength: 255,
                              decoration: adminFieldDecoration(context, hint: 'Assignment Title'),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Title is required.';
                                if (v.trim().length > 255) return 'Use at most 255 characters.';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          FieldLabel(
                            label: 'Description',
                            child: TextFormField(
                              controller: description, enabled: editable, minLines: 2, maxLines: 4,
                              decoration: adminFieldDecoration(context, hint: 'Optional description'),
                            ),
                          ),
                          const SizedBox(height: 13),
                          FieldLabel(
                            label: 'Instructions',
                            child: TextFormField(
                              controller: instructions, enabled: editable, minLines: 3, maxLines: 6,
                              decoration: adminFieldDecoration(context, hint: 'Instructions for students'),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(17), decoration: panelDecoration(),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          sectionHeading(Icons.picture_as_pdf_outlined, 'Upload PDF', 'Choose one PDF file, up to 10 MB'),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2FAF6),
                              border: Border.all(color: border, width: 1.3),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
                              Container(
                                width: 52, height: 52,
                                decoration: BoxDecoration(color: mint, borderRadius: BorderRadius.circular(14)),
                                child: Icon(selectedPdf == null ? Icons.upload_file_rounded : Icons.picture_as_pdf_rounded,
                                    color: teal, size: 27),
                              ),
                              const SizedBox(height: 10),
                              Text(selectedPdf?.name ?? 'No PDF selected',
                                  maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: navy)),
                              const SizedBox(height: 5),
                              Text(selectedPdf == null ? 'Select a file to import your questions'
                                  : '${(selectedPdf!.bytes!.length / 1024 / 1024).toStringAsFixed(2)} MB',
                                  style: const TextStyle(fontSize: 12, color: muted)),
                              const SizedBox(height: 12),
                              Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 8, children: [
                                OutlinedButton.icon(
                                  onPressed: editable ? choosePdf : null,
                                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                                  label: Text(picking ? 'Selecting...' : 'Select PDF'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: darkTeal, side: const BorderSide(color: teal),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                  ),
                                ),
                                if (selectedPdf != null) TextButton.icon(
                                  onPressed: editable ? () {
                                    setState(() { selectedPdf = null; error = null; });
                                  } : null,
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  label: const Text('Remove'),
                                ),
                              ]),
                            ]),
                          ),
                          const SizedBox(height: 11),
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(color: mint, borderRadius: BorderRadius.circular(11)),
                            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Icon(Icons.info_outline_rounded, color: darkTeal, size: 18),
                              SizedBox(width: 8),
                              Expanded(child: Text(
                                'Maximum size: 10 MB. Use a PDF with selectable text. '
                                    'Scanned PDFs need OCR before import. MCQs must include correct answers.',
                                style: TextStyle(color: navy, fontSize: 13, height: 1.4),
                              )),
                            ]),
                          ),
                        ]),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12), AdminErrorBanner(message: error!),
                      ],
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: panelDecoration(),
                        child: Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 9, children: [
                          if (!imported) FilledButton.icon(
                            onPressed: editable && !loadingCourses && courseError == null && courses.isNotEmpty
                                ? importPdf : null,
                            icon: importing ? const SizedBox(
                              width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            ) : const Icon(Icons.upload_file_rounded, size: 19),
                            label: Text(importing ? 'Importing...' : 'Import PDF'),
                            style: FilledButton.styleFrom(
                              backgroundColor: teal, foregroundColor: Colors.white,
                              minimumSize: const Size(220, 46),
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          if (imported) FilledButton.icon(
                            onPressed: locked ? null : reviewImport,
                            icon: const Icon(Icons.assignment_outlined, size: 19),
                            label: Text(importedUuid == null ? 'Open Assignments' : 'Review Assignment'),
                            style: FilledButton.styleFrom(
                              backgroundColor: teal, foregroundColor: Colors.white,
                              minimumSize: const Size(220, 46),
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                ]),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

