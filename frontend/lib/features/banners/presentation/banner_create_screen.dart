import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../courses/data/course.dart';
import '../../courses/data/course_repository.dart';
import '../data/banner_repository.dart';

class BannerCreateScreen extends ConsumerStatefulWidget {
  const BannerCreateScreen({super.key});

  @override
  ConsumerState<BannerCreateScreen> createState() =>
      _BannerCreateScreenState();
}

class _BannerCreateScreenState extends ConsumerState<BannerCreateScreen> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final subtitle = TextEditingController();
  final actionLabel = TextEditingController();
  final actionUrl = TextEditingController();
  final displayOrder = TextEditingController(text: '0');

  List<Course> courses = [];
  String? courseUuid;
  Uint8List? imageBytes;
  String? imageName;
  DateTime? startsAt;
  DateTime? endsAt;

  bool isActive = true;
  bool loadingCourses = false;
  bool picking = false;
  bool saving = false;
  bool created = false;

  String? courseError;
  String? error;

  bool get locked => saving || picking;
  bool get editable => !locked && !created;

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  @override
  void dispose() {
    for (final c in [
      title,
      subtitle,
      actionLabel,
      actionUrl,
      displayOrder,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> loadCourses() async {
    if (!editable || loadingCourses) return;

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
          all[course.uuid] = course;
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

  String? imageError(Uint8List? bytes, String? name) {
    if (bytes == null || name == null || bytes.isEmpty) {
      return 'Please select a banner image.';
    }

    if (bytes.length > 5 * 1024 * 1024) {
      return 'Image size must not exceed 5 MB.';
    }

    final ext = name.toLowerCase().split('.').last;

    if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
      return 'Use a JPEG, PNG or WebP image.';
    }

    bool prefix(List<int> expected) {
      if (bytes.length < expected.length) return false;

      for (var i = 0; i < expected.length; i++) {
        if (bytes[i] != expected[i]) return false;
      }

      return true;
    }

    final jpeg = prefix([0xFF, 0xD8, 0xFF]);

    final png = prefix([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
    ]);

    final webp = bytes.length >= 12 &&
        prefix([0x52, 0x49, 0x46, 0x46]) &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50;

    if ((['jpg', 'jpeg'].contains(ext) && jpeg) ||
        (ext == 'png' && png) ||
        (ext == 'webp' && webp)) {
      return null;
    }

    return 'Image contents do not match its file type.';
  }

  Future<void> pickImage() async {
    if (!editable) return;

    setState(() => picking = true);

    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
        withData: true,
      );

      if (!mounted || picked == null || picked.files.isEmpty) return;

      final file = picked.files.single;

      final message = file.size > 5 * 1024 * 1024
          ? 'Image size must not exceed 5 MB.'
          : imageError(file.bytes, file.name);

      if (message != null) {
        setState(() {
          imageBytes = null;
          imageName = null;
          error = message;
        });
        return;
      }

      final codec = await ui.instantiateImageCodec(
        file.bytes!,
        targetWidth: 1,
        targetHeight: 1,
      );

      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }

      if (!mounted) return;

      setState(() {
        imageBytes = file.bytes;
        imageName = file.name;
        error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          imageBytes = null;
          imageName = null;
          error = 'Could not read this image. '
              'Select a valid JPEG, PNG or WebP file.';
        });
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> pickDate(bool start) async {
    if (!editable) return;

    setState(() => picking = true);

    try {
      final initial =
          (start ? startsAt : endsAt) ?? DateTime.now();

      final day = DateTime(
        initial.year,
        initial.month,
        initial.day,
      );

      final date = await showDatePicker(
        context: context,
        initialDate: day,
        firstDate: day.isBefore(DateTime(2000))
            ? day
            : DateTime(2000),
        lastDate: day.isAfter(DateTime(2100, 12, 31))
            ? day
            : DateTime(2100, 12, 31),
      );

      if (!mounted || date == null) return;

      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
      );

      if (!mounted || time == null) return;

      final value = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );

      setState(() {
        if (start) {
          startsAt = value;
        } else {
          endsAt = value;
        }
        error = null;
      });
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  void back() {
    if (locked) return;

    if (context.canPop()) {
      context.pop(created);
    } else {
      context.go('/banners');
    }
  }

  String? urlError(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;
    if (text.length > 200) return 'Use at most 200 characters.';

    final uri = Uri.tryParse(text);

    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !['http', 'https'].contains(uri.scheme.toLowerCase())) {
      return 'Enter a valid HTTP or HTTPS URL.';
    }

    return null;
  }

  String? orderError(String? value) {
    final text = value?.trim() ?? '';
    final number = int.tryParse(text);

    if (!RegExp(r'^\d+$').hasMatch(text) ||
        number == null ||
        number < 0 ||
        number > 2147483647) {
      return 'Enter a whole number from 0 to 2147483647.';
    }

    return null;
  }

  Future<void> save() async {
    if (!editable ||
        loadingCourses ||
        courseError != null ||
        !form.currentState!.validate()) {
      return;
    }

    final message = imageError(imageBytes, imageName);

    if (message != null) {
      setState(() => error = message);
      return;
    }

    if (courseUuid != null && actionUrl.text.trim().isNotEmpty) {
      setState(() {
        error = 'Choose either a course or an external URL.';
      });
      return;
    }

    if (startsAt != null &&
        endsAt != null &&
        !endsAt!.isAfter(startsAt!)) {
      setState(() {
        error = 'End date must be after start date.';
      });
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await ref.read(bannerRepositoryProvider).create(
        title: title.text.trim(),
        subtitle: subtitle.text.trim(),
        imageBytes: imageBytes!,
        imageName: imageName!,
        actionLabel: actionLabel.text.trim(),
        actionUrl: actionUrl.text.trim(),
        courseUuid: courseUuid,
        displayOrder: int.parse(displayOrder.text.trim()),
        startsAt: startsAt,
        endsAt: endsAt,
        isActive: isActive,
      );

      if (!mounted) return;

      setState(() {
        created = true;
        saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Banner created successfully.'),
        ),
      );

      back();
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = created
              ? 'Banner created. Open the banners list to review it.'
              : 'Could not create banner. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget dateField(
      String label,
      DateTime? value,
      bool start,
      ) =>
      FieldLabel(
        label: label,
        child: InputDecorator(
          decoration: adminFieldDecoration(context),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(_date(value)),
              IconButton(
                tooltip: 'Choose $label',
                onPressed: editable ? () => pickDate(start) : null,
                icon: const Icon(Icons.calendar_month_outlined),
              ),
              if (value != null)
                IconButton(
                  tooltip: 'Clear $label',
                  onPressed: editable
                      ? () {
                    setState(() {
                      if (start) {
                        startsAt = null;
                      } else {
                        endsAt = null;
                      }
                      error = null;
                    });
                  }
                      : null,
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ),
      );

// Local presentation helpers; existing form and repository logic stays unchanged.
  Widget _sectionTitle(IconData icon, String label, String description) => Row(
    children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(color: const Color(0xFFDDF8EB), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: const Color(0xFF009E87), size: 21),
      ),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF173D36))),
        const SizedBox(height: 3),
        Text(description, style: const TextStyle(fontSize: 12, color: Color(0xFF58786F))),
      ])),
    ],
  );

  Widget _panel({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE0EFE8)),
      boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: .04), blurRadius: 18, offset: const Offset(0, 5))],
    ),
    child: child,
  );

  Widget _hint(IconData icon, String message) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
    decoration: BoxDecoration(color: const Color(0xFFEBF9F1), borderRadius: BorderRadius.circular(12)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 18, color: const Color(0xFF009E87)),
      const SizedBox(width: 9),
      Expanded(child: Text(message, style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF315D60)))),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    Course? selected;
    for (final course in courses) {
      if (course.uuid == courseUuid) selected = course;
    }
    final publiclyEligible = selected == null ||
        (selected.isActive && selected.isPublished && selected.isPurchasableOnline);

    return PopScope(
      canPop: !locked,
      child: LayoutBuilder(builder: (context, constraints) {
        final compact = constraints.maxWidth < 640;
        return ListView(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 28),
          children: [
            Container(
              padding: EdgeInsets.all(compact ? 18 : 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF008C78), Color(0xFF009E87), Color(0xFF38C6A7)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(children: [
                Container(width: 48, height: 48,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .17), borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.add_photo_alternate_outlined, color: Colors.white, size: 27)),
                const SizedBox(width: 14),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Create Banner', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Colors.white)),
                  SizedBox(height: 4),
                  Text('Create a promotional banner for the home page.', style: TextStyle(fontSize: 13, color: Color(0xFFF0FFF8))),
                ])),
              ]),
            ),
            const SizedBox(height: 16),
            Form(
              key: form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _sectionTitle(Icons.image_outlined, 'Banner Image', 'Upload and preview your promotional artwork'),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBFEFC),
                      border: Border.all(color: const Color(0xFFD6EBDF)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (imageBytes != null)
                        AspectRatio(aspectRatio: 16 / 7,
                            child: Image.memory(imageBytes!, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(child: Text('Preview unavailable.'))))
                      else
                        const SizedBox(height: 170, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.cloud_upload_outlined, size: 44, color: Color(0xFF009E87)),
                          SizedBox(height: 8),
                          Text('Upload banner image', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF173D36))),
                          SizedBox(height: 4),
                          Text('JPEG, PNG or WebP • Up to 5 MB', style: TextStyle(fontSize: 12, color: Color(0xFF58786F))),
                        ])),
                      if (imageBytes != null) Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                        child: Row(children: [
                          const Icon(Icons.check_circle_outline, color: Color(0xFF009E87), size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text(imageName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF173D36)))),
                          Text('${(imageBytes!.length / 1024 / 1024).toStringAsFixed(2)} MB',
                              style: const TextStyle(color: Color(0xFF58786F), fontSize: 12)),
                        ]),
                      ),
                      Padding(padding: const EdgeInsets.all(12), child: Wrap(
                        alignment: WrapAlignment.center, spacing: 10, runSpacing: 8, children: [
                        AdminOutlineButton(label: picking ? 'Selecting...' : imageBytes == null ? 'Select Image' : 'Change Image',
                            icon: Icons.image_outlined, onPressed: editable ? pickImage : null),
                        if (imageBytes != null) AdminOutlineButton(label: 'Remove', icon: Icons.close,
                            onPressed: editable ? () => setState(() {
                              imageBytes = null; imageName = null; error = null;
                            }) : null),
                      ],
                      )),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  _hint(Icons.info_outline_rounded, 'Recommended wide banner ratio: 16:7. Supported formats: JPEG, PNG, WebP. Maximum size: 5 MB.'),
                ])),
                const SizedBox(height: 14),
                _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _sectionTitle(Icons.edit_note_outlined, 'Banner Details', 'Give your banner a title and supporting text'),
                  const SizedBox(height: 17),
                  FieldLabel(label: 'Title', required: true, child: TextFormField(
                    controller: title, enabled: editable, maxLength: 160,
                    decoration: adminFieldDecoration(context, hint: 'Banner title', icon: Icons.title_rounded),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Title is required.';
                      if (v.trim().length > 160) return 'Use at most 160 characters.';
                      return null;
                    },
                  )),
                  const SizedBox(height: 14),
                  FieldLabel(label: 'Subtitle', child: TextFormField(
                    controller: subtitle, enabled: editable, minLines: 2, maxLines: 4,
                    decoration: adminFieldDecoration(context, hint: 'Optional subtitle'),
                  )),
                ])),
                const SizedBox(height: 14),
                _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _sectionTitle(Icons.touch_app_outlined, 'Banner Action', 'Connect the banner to a course or external URL'),
                  const SizedBox(height: 17),
                  FieldLabel(label: 'Course (optional)', child: DropdownButtonFormField<String>(
                    key: ValueKey('${courseUuid}_${courses.length}'),
                    value: courseUuid, isExpanded: true,
                    decoration: adminFieldDecoration(context, hint: 'No course action', icon: Icons.school_outlined),
                    items: [
                      const DropdownMenuItem<String>(value: null, child: Text('No course action')),
                      for (final course in courses)
                        DropdownMenuItem(value: course.uuid,
                            child: Text('${course.name} (${course.code})${course.isActive ? '' : ' — inactive'}',
                                overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: editable && !loadingCourses && courseError == null ? (v) => setState(() {
                      courseUuid = v;
                      if (v != null) actionUrl.clear();
                      error = null;
                    }) : null,
                  )),
                  if (loadingCourses) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(color: Color(0xFF009E87)),
                  ],
                  if (courseError != null) ...[
                    const SizedBox(height: 12),
                    AdminErrorBanner(message: courseError!),
                    Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                        onPressed: editable ? loadCourses : null,
                        icon: const Icon(Icons.refresh), label: const Text('Retry courses'))),
                  ],
                  if (!publiclyEligible) ...[
                    const SizedBox(height: 12),
                    _hint(Icons.info_outline_rounded,
                        'This course banner will appear publicly only when the course is active, published and enabled for online purchase.'),
                  ],
                  const SizedBox(height: 14),
                  FieldLabel(label: 'External action URL', child: TextFormField(
                    controller: actionUrl, enabled: editable && courseUuid == null,
                    maxLength: 200, keyboardType: TextInputType.url, validator: urlError,
                    decoration: adminFieldDecoration(context, hint: 'https://example.com',
                        icon: Icons.link_rounded, helper: 'Use a course or an external URL.'),
                  )),
                  const SizedBox(height: 14),
                  FieldLabel(label: 'Action label', child: TextFormField(
                    controller: actionLabel, enabled: editable, maxLength: 60,
                    decoration: adminFieldDecoration(context, hint: 'View Course', icon: Icons.ads_click_outlined),
                    validator: (v) => (v?.trim().length ?? 0) > 60 ? 'Use at most 60 characters.' : null,
                  )),
                ])),
                const SizedBox(height: 14),
                _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _sectionTitle(Icons.event_available_outlined, 'Display Settings', 'Set priority, schedule and visibility'),
                  const SizedBox(height: 17),
                  FieldLabel(label: 'Display order', required: true, child: TextFormField(
                    controller: displayOrder, enabled: editable,
                    keyboardType: TextInputType.number, validator: orderError,
                    decoration: adminFieldDecoration(context, hint: '0', icon: Icons.format_list_numbered_rounded),
                  )),
                  const SizedBox(height: 14),
                  if (compact) ...[
                    dateField('Starts at', startsAt, true),
                    const SizedBox(height: 14),
                    dateField('Ends at', endsAt, false),
                  ] else Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: dateField('Starts at', startsAt, true)),
                    const SizedBox(width: 14),
                    Expanded(child: dateField('Ends at', endsAt, false)),
                  ]),
                  const SizedBox(height: 10),
                  _hint(Icons.schedule_outlined, 'Dates use local time. Leave a date unset to remove that schedule limit.'),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE0EFE8)),
                        borderRadius: BorderRadius.circular(13)),
                    child: SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      title: const Text('Active Banner', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF173D36))),
                      subtitle: const Text('Enable this banner to be displayed when eligible.', style: TextStyle(fontSize: 12)),
                      value: isActive,
                      activeColor: const Color(0xFF009E87),
                      onChanged: editable ? (v) => setState(() => isActive = v) : null,
                    ),
                  ),
                ])),
                if (error != null) ...[
                  const SizedBox(height: 14),
                  AdminErrorBanner(message: error!),
                ],
                const SizedBox(height: 18),
                _panel(child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12, runSpacing: 10, children: [
                    AdminOutlineButton(label: created ? 'Open Banners' : 'Cancel', onPressed: locked ? null : back),
                    if (!created) ConstrainedBox(constraints: const BoxConstraints(minWidth: 190),
                        child: GradientButton(label: 'Create Banner', icon: Icons.add_photo_alternate_outlined,
                            loading: saving,
                            onPressed: editable && !loadingCourses && courseError == null ? save : null)),
                  ],
                )),
              ]),
            ),
          ],
        );
      }),
    );
  }

}

String _date(DateTime? value) {
  if (value == null) return 'Not set';

  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');

  return '${two(d.day)}/${two(d.month)}/${d.year} '
      '${two(d.hour)}:${two(d.minute)}';
}
