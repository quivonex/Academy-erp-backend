import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../courses/data/course.dart';
import '../../courses/data/course_repository.dart';

import '../data/banner_repository.dart';

class BannerFormScreen extends ConsumerStatefulWidget {
  const BannerFormScreen({
    super.key,
    this.bannerUuid,
  });

  final String? bannerUuid;

  bool get isEdit => bannerUuid != null;

  @override
  ConsumerState<BannerFormScreen> createState() => _BannerFormScreenState();
}

class _BannerFormScreenState extends ConsumerState<BannerFormScreen> {
  final title = TextEditingController();
  final subtitle = TextEditingController();
  final actionLabel = TextEditingController();
  final actionUrl = TextEditingController();
  final displayOrder = TextEditingController(
    text: '0',
  );

  List<Course> courses = [];
  Course? selectedCourse;

  Uint8List? imageBytes;
  String? imageFileName;

  DateTime? startsAt;
  DateTime? endsAt;

  bool isActive = true;
  bool loading = false;
  bool saving = false;

  String? existingImageUrl;
  String? error;

  @override
  void initState() {
    super.initState();
    loadInitial();
  }

  Future<void> loadInitial() async {
    setState(() {
      loading = true;
    });

    try {
      final courseResult = await ref
          .read(
        courseRepositoryProvider,
      )
          .list();

      HomeBanner? banner;

      if (widget.isEdit) {
        banner = await ref
            .read(
          bannerRepositoryProvider,
        )
            .detail(
          widget.bannerUuid!,
        );
      }

      if (!mounted) return;

      setState(() {
        courses = courseResult.results;

        if (banner != null) {
          title.text = banner.title;
          subtitle.text = banner.subtitle;
          actionLabel.text = banner.actionLabel;
          actionUrl.text = banner.actionUrl;
          displayOrder.text = banner.displayOrder.toString();

          existingImageUrl = banner.imageUrl;

          startsAt = banner.startsAt;
          endsAt = banner.endsAt;

          isActive = banner.isActive;

          if (banner.courseName != null) {
            final matches = courses.where(
                  (c) => c.name == banner!.courseName,
            );

            if (matches.isNotEmpty) {
              selectedCourse = matches.first;
            }
          }
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'jpg',
        'jpeg',
        'png',
        'webp',
      ],
      withData: true,
    );

    if (result == null) {
      return;
    }

    final file = result.files.single;

    if (file.bytes == null) {
      return;
    }

    if (file.size > 5 * 1024 * 1024) {
      setState(() {
        error = 'Image must be less than 5 MB.';
      });
      return;
    }

    setState(() {
      imageBytes = file.bytes!;
      imageFileName = file.name;
      error = null;
    });
  }

  Future<DateTime?> pickDateTime(
      DateTime? current,
      ) async {
    final initial = current ?? DateTime.now();

    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDate: initial,
    );

    if (date == null || !mounted) {
      return null;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        initial,
      ),
    );

    if (time == null) {
      return null;
    }

    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  Future<void> save() async {
    if (title.text.trim().isEmpty) {
      setState(() {
        error = 'Banner title is required.';
      });
      return;
    }

    if (!widget.isEdit && imageBytes == null) {
      setState(() {
        error = 'Please select banner image.';
      });
      return;
    }

    if (selectedCourse != null && actionUrl.text.trim().isNotEmpty) {
      setState(() {
        error = 'Select either a course or external URL, not both.';
      });
      return;
    }

    if (actionUrl.text.trim().isNotEmpty &&
        !actionUrl.text.trim().startsWith(
          'http://',
        ) &&
        !actionUrl.text.trim().startsWith(
          'https://',
        )) {
      setState(() {
        error = 'Action URL must start with http:// or https://';
      });
      return;
    }

    if (startsAt != null && endsAt != null && !endsAt!.isAfter(startsAt!)) {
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
      final order = int.tryParse(
        displayOrder.text,
      ) ??
          0;

      if (widget.isEdit) {
        await ref
            .read(
          bannerRepositoryProvider,
        )
            .update(
          uuid: widget.bannerUuid!,
          title: title.text,
          subtitle: subtitle.text,
          actionLabel: actionLabel.text,
          actionUrl: actionUrl.text,
          courseUuid: selectedCourse?.uuid,
          displayOrder: order,
          startsAt: startsAt,
          endsAt: endsAt,
          isActive: isActive,
          imageBytes: imageBytes,
          imageName: imageFileName,
        );
      } else {
        await ref
            .read(
          bannerRepositoryProvider,
        )
            .create(
          title: title.text,
          subtitle: subtitle.text,
          imageBytes: imageBytes!,
          imageName: imageFileName!,
          actionLabel: actionLabel.text,
          actionUrl: actionUrl.text,
          courseUuid: selectedCourse?.uuid,
          displayOrder: order,
          startsAt: startsAt,
          endsAt: endsAt,
          isActive: isActive,
        );
      }

      if (mounted) {
        Navigator.pop(
          context,
          true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: _BannerColors.teal));
    }

    final compact = MediaQuery.sizeOf(context).width < 650;
    final hasImage = imageBytes != null || (existingImageUrl?.isNotEmpty ?? false);

    return ListView(
      padding: EdgeInsets.fromLTRB(compact ? 14 : 20, 12, compact ? 14 : 20, 28),
      children: [
        Container(
          padding: EdgeInsets.all(compact ? 18 : 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF008C78), _BannerColors.teal, Color(0xFF38C6A7)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: _BannerColors.teal.withValues(alpha: .16), blurRadius: 18, offset: const Offset(0, 7))],
          ),
          child: Row(children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .17), borderRadius: BorderRadius.circular(14)),
              child: Icon(widget.isEdit ? Icons.edit_note_rounded : Icons.add_photo_alternate_outlined, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.isEdit ? 'Edit Banner' : 'Create Banner', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 5),
              Text(widget.isEdit ? 'Update banner content, action and display settings.' : 'Create a banner for your academy homepage.',
                  style: TextStyle(color: Colors.white.withValues(alpha: .92), fontSize: 13, height: 1.4)),
            ])),
          ]),
        ),
        const SizedBox(height: 16),
        _BannerSectionCard(
          icon: Icons.image_outlined, title: 'Banner Image', subtitle: 'Upload a clear, wide banner image',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: _BannerColors.mint, border: Border.all(color: _BannerColors.border), borderRadius: BorderRadius.circular(14)),
              child: AspectRatio(
                aspectRatio: 16 / 7,
                child: imageBytes != null
                    ? Image.memory(imageBytes!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _BannerEmptyPreview())
                    : existingImageUrl != null && existingImageUrl!.isNotEmpty
                    ? Image.network(existingImageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _BannerEmptyPreview())
                    : const _BannerEmptyPreview(),
              ),
            ),
            if (imageFileName != null) ...[
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.check_circle_rounded, color: _BannerColors.teal, size: 18),
                const SizedBox(width: 7),
                Expanded(child: Text(imageFileName!, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _BannerColors.navy, fontWeight: FontWeight.w600, fontSize: 12))),
                if (imageBytes != null) Text('${(imageBytes!.length / 1024 / 1024).toStringAsFixed(2)} MB',
                    style: const TextStyle(fontSize: 11, color: _BannerColors.muted)),
              ]),
            ],
            const SizedBox(height: 12),
            Center(child: OutlinedButton.icon(
              onPressed: saving ? null : pickImage,
              icon: Icon(hasImage ? Icons.change_circle_outlined : Icons.upload_file_rounded, size: 19),
              label: Text(hasImage ? 'Change Image' : 'Select Image'),
              style: OutlinedButton.styleFrom(foregroundColor: _BannerColors.teal, side: const BorderSide(color: _BannerColors.teal),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            )),
            const SizedBox(height: 9),
            const Text('Supported: JPG, JPEG, PNG, WebP  •  Maximum 5 MB',
                textAlign: TextAlign.center, style: TextStyle(color: _BannerColors.muted, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 14),
        _BannerSectionCard(
          icon: Icons.edit_document, title: 'Banner Details', subtitle: 'Content displayed on the banner',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _BannerFieldLabel('Banner Title *'),
            TextField(controller: title, decoration: _bannerInput('Enter banner title', Icons.title_rounded)),
            const SizedBox(height: 14),
            const _BannerFieldLabel('Subtitle'),
            TextField(controller: subtitle, maxLines: 2, decoration: _bannerInput('Optional subtitle', Icons.notes_rounded)),
          ]),
        ),
        const SizedBox(height: 14),
        _BannerSectionCard(
          icon: Icons.touch_app_outlined, title: 'Banner Action', subtitle: 'Choose where users go after tapping the banner',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _BannerFieldLabel('Course (optional)'),
            DropdownButtonFormField<String>(
              key: ValueKey('course_dd_${courses.length}'),
              value: courses.any((c) => c.uuid == selectedCourse?.uuid) ? selectedCourse?.uuid : '',
              isExpanded: true,
              decoration: _bannerInput('Choose a course', Icons.school_outlined),
              items: [
                const DropdownMenuItem<String>(value: '', child: Text('No Course')),
                ...courses.map((course) => DropdownMenuItem<String>(
                  value: course.uuid,
                  child: Text('${course.name} (${course.code})', overflow: TextOverflow.ellipsis),
                )),
              ],
              onChanged: (value) {
                setState(() {
                  if (value == null || value.isEmpty) {
                    selectedCourse = null;
                  } else {
                    selectedCourse = courses.firstWhere((c) => c.uuid == value);
                    actionUrl.clear();
                  }
                });
              },
            ),
            const SizedBox(height: 14),
            const _BannerFieldLabel('Action Label'),
            TextField(controller: actionLabel, decoration: _bannerInput('e.g. View Course', Icons.label_outline_rounded)),
            const SizedBox(height: 14),
            const _BannerFieldLabel('External Action URL'),
            TextField(controller: actionUrl, enabled: selectedCourse == null,
                decoration: _bannerInput('https://example.com', Icons.link_rounded)),
            const SizedBox(height: 8),
            const Text('Select a course or enter an external URL, not both.',
                style: TextStyle(color: _BannerColors.muted, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 14),
        _BannerSectionCard(
          icon: Icons.tune_rounded, title: 'Display & Schedule', subtitle: 'Control when and where this banner appears',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _BannerFieldLabel('Display Order'),
            TextField(controller: displayOrder, keyboardType: TextInputType.number,
                decoration: _bannerInput('0', Icons.format_list_numbered_rounded)),
            const SizedBox(height: 14),
            LayoutBuilder(builder: (context, constraints) {
              final narrow = constraints.maxWidth < 470;
              final startTile = _BannerDateTile(
                label: 'Start Date', value: startsAt,
                onTap: saving ? null : () async {
                  final result = await pickDateTime(startsAt);
                  if (result != null) setState(() => startsAt = result);
                },
              );
              final endTile = _BannerDateTile(
                label: 'End Date', value: endsAt,
                onTap: saving ? null : () async {
                  final result = await pickDateTime(endsAt);
                  if (result != null) setState(() => endsAt = result);
                },
              );
              return narrow
                  ? Column(children: [startTile, const SizedBox(height: 10), endTile])
                  : Row(children: [Expanded(child: startTile), const SizedBox(width: 12), Expanded(child: endTile)]);
            }),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: _BannerColors.mint, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _BannerColors.border)),
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active Banner', style: TextStyle(color: _BannerColors.navy, fontWeight: FontWeight.w700, fontSize: 13.5)),
                subtitle: const Text('Show this banner when its schedule allows', style: TextStyle(fontSize: 12)),
                activeTrackColor: _BannerColors.teal,
                value: isActive,
                onChanged: (value) => setState(() => isActive = value),
              ),
            ),
          ]),
        ),
        if (error != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF1F0), border: Border.all(color: const Color(0xFFF2C5C2)), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.error_outline_rounded, color: Color(0xFFB42318)),
              const SizedBox(width: 9),
              Expanded(child: Text(error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 13))),
            ]),
          ),
        ],
        const SizedBox(height: 20),
        Center(child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 225, maxWidth: 340),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF008C78), _BannerColors.teal, Color(0xFF38C6A7)]),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [BoxShadow(color: _BannerColors.teal.withValues(alpha: .2), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                  foregroundColor: Colors.white, minimumSize: const Size(225, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
              onPressed: saving ? null : save,
              icon: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_outlined, size: 19),
              label: Text(saving ? 'Saving...' : widget.isEdit ? 'Save Changes' : 'Create Banner',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        )),
      ],
    );
  }
}

class _BannerColors {
  static const darkTeal = Color(0xFF007D69);
  static const teal = Color(0xFF009E87);
  static const aqua = Color(0xFF25C4A4);
  static const mint = Color(0xFFDDF8EB);
  static const navy = Color(0xFF173D36);
  static const muted = Color(0xFF637C80);
  static const border = Color(0xFFE0EFE8);
  static const field = Color(0xFFFBFEFC);
}

InputDecoration _bannerInput(String hint, IconData icon) => InputDecoration(
  hintText: hint, prefixIcon: Icon(icon, color: _BannerColors.teal, size: 19),
  filled: true, fillColor: _BannerColors.field, isDense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _BannerColors.border)),
  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _BannerColors.border)),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _BannerColors.teal, width: 1.6)),
);

class _BannerFieldLabel extends StatelessWidget {
  const _BannerFieldLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(label, style: const TextStyle(color: _BannerColors.navy, fontSize: 13, fontWeight: FontWeight.w700)),
  );
}

class _BannerSectionCard extends StatelessWidget {
  const _BannerSectionCard({required this.icon, required this.title, required this.subtitle, required this.child});
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _BannerColors.border),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: _BannerColors.teal.withValues(alpha: .04), blurRadius: 16, offset: const Offset(0, 5))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(width: 39, height: 39,
            decoration: BoxDecoration(color: _BannerColors.mint, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: _BannerColors.teal, size: 21)),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: _BannerColors.navy, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: _BannerColors.muted, fontSize: 12)),
        ])),
      ]),
      const SizedBox(height: 16),
      child,
    ]),
  );
}

class _BannerEmptyPreview extends StatelessWidget {
  const _BannerEmptyPreview();
  @override
  Widget build(BuildContext context) => const Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.add_photo_alternate_outlined, size: 40, color: _BannerColors.teal),
      SizedBox(height: 7),
      Text('No banner image selected', style: TextStyle(color: _BannerColors.navy, fontWeight: FontWeight.w700, fontSize: 13)),
      SizedBox(height: 4),
      Text('Recommended wide image (16:7)', style: TextStyle(color: _BannerColors.muted, fontSize: 11)),
    ],
  );
}

class _BannerDateTile extends StatelessWidget {
  const _BannerDateTile({required this.label, required this.value, required this.onTap});
  final String label;
  final DateTime? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final date = value;
    String pad(int v) => v.toString().padLeft(2, '0');
    final text = date == null ? 'Not set' : '${pad(date.day)}/${pad(date.month)}/${date.year}  ${pad(date.hour)}:${pad(date.minute)}';
    return Material(
      color: _BannerColors.field,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12), onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: _BannerColors.border)),
          child: Row(children: [
            const Icon(Icons.calendar_month_outlined, color: _BannerColors.teal, size: 21),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: _BannerColors.navy)),
              const SizedBox(height: 3),
              Text(text, style: const TextStyle(fontSize: 12, color: _BannerColors.muted)),
            ])),
            const Icon(Icons.edit_calendar_outlined, size: 17, color: _BannerColors.teal),
          ]),
        ),
      ),
    );
  }
}
