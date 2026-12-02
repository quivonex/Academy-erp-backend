import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../teachers/data/teacher.dart';
import '../../teachers/data/teacher_repository.dart';
import '../data/material.dart';
import '../data/material_repository.dart';

class MaterialDetailScreen extends ConsumerStatefulWidget {
  const MaterialDetailScreen({super.key, required this.materialUuid});
  final String materialUuid;

  @override
  ConsumerState<MaterialDetailScreen> createState() =>
      _MaterialDetailScreenState();
}

class _MaterialDetailScreenState extends ConsumerState<MaterialDetailScreen> {
  late Future<LearningMaterial> result;
  bool busy = false;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant MaterialDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.materialUuid != widget.materialUuid) {
      revision++;
      busy = false;
      reload();
    }
  }

  void reload() {
    result = ref.read(materialRepositoryProvider).detail(widget.materialUuid);
  }

  void back() {
    if (busy) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/materials');
    }
  }

  void notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> edit(LearningMaterial material) async {
    if (busy) return;
    final ticket = revision;
    setState(() => busy = true);
    try {
      final updated = await showDialog<LearningMaterial>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _EditMaterialDialog(material: material),
      );
      if (!mounted || ticket != revision) return;
      if (updated != null) {
        setState(() => result = Future.value(updated));
        notify('Material updated successfully.');
      }
    } finally {
      if (mounted && ticket == revision) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> openMaterial(LearningMaterial material) async {
    final isLink = material.materialType.toUpperCase() == 'LINK';
    final rawUrl = isLink ? material.externalUrl.trim() : material.fileUrl.trim();

    if (rawUrl.isEmpty) {
      notify(isLink
          ? 'This material does not have an external link.'
          : 'Material file is not available.');
      return;
    }

    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !uri.hasScheme) {
      notify('Could not open this material.');
      return;
    }

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && mounted) {
      notify('Could not open this material.');
    }
  }

  Future<void> delete(LearningMaterial material) async {
    if (busy) return;
    final ticket = revision;
    setState(() => busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Delete material?'),
          content: Text(
            'Permanently delete "${material.title}" and its uploaded file? '
                'This cannot be undone. Materials with student progress '
                'records cannot be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (!mounted || ticket != revision || confirmed != true) return;
      await ref.read(materialRepositoryProvider).delete(material.uuid);
      if (!mounted || ticket != revision) return;
      setState(() => busy = false);
      notify('Material deleted successfully.');
      back();
    } on ApiException catch (e) {
      if (mounted && ticket == revision) notify(e.message);
    } catch (_) {
      if (mounted && ticket == revision) {
        notify('Could not delete material. Please try again.');
      }
    } finally {
      if (mounted && ticket == revision) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !busy,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<LearningMaterial>(
              future: result,
              builder: (context, snapshot) {
                final state = adminFutureState(
                  snapshot,
                  noun: 'material',
                  onRetry: () {
                    if (!busy) setState(reload);
                  },
                );
                if (state != null) return state;
                final material = snapshot.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AdminPageHeader(
                      title: material.title.replaceFirst(RegExp(r'^\s*\d+(?=[A-Za-z])'), ''),
                      subtitle: material.courseName,
                      titleTrailing: [
                        SoftBadge(label: material.materialType),
                        ActiveBadge(active: material.isActive),
                      ],
                      actions: [
                        if (material.fileUrl.trim().isNotEmpty ||
                            material.externalUrl.trim().isNotEmpty)
                          AdminOutlineButton(
                            label: material.materialType.toUpperCase() == 'VIDEO'
                                ? 'Play Video'
                                : material.materialType.toUpperCase() == 'LINK'
                                ? 'Open Link'
                                : 'Open Material',
                            icon: material.materialType.toUpperCase() == 'VIDEO'
                                ? Icons.play_circle_outline
                                : Icons.open_in_new_outlined,
                            onPressed: busy ? null : () => openMaterial(material),
                          ),
                        GradientButton(
                          label: 'Edit Material',
                          icon: Icons.edit_outlined,
                          onPressed: busy ? null : () => edit(material),
                        ),
                        AdminOutlineButton(
                          label: 'Delete Material',
                          icon: Icons.delete_outline,
                          danger: true,
                          onPressed: busy ? null : () => delete(material),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    AdminCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Material information',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF173D36)),
                          ),
                          const SizedBox(height: 10),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              // Keep information cards side by side on mobile and desktop.
                              final columns = constraints.maxWidth >= 920 ? 4 : 2;
                              const gap = 9.0;
                              final cardWidth =
                                  (constraints.maxWidth - gap * (columns - 1)) / columns;
                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Course',
                                      value: material.courseName,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Subject',
                                      value: material.subjectName,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Chapter',
                                      value: material.chapterTitle,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Lesson',
                                      value: material.lessonTitle,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Type',
                                      value: material.materialType,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Teacher',
                                      value: material.teacherName,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Source',
                                      value: material.source,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth * 2 + gap,
                                    child: _InfoRow(
                                      label: 'File key',
                                      value: material.fileKey,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth * 2 + gap,
                                    child: _InfoRow(
                                      label: 'External URL',
                                      value: material.externalUrl,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Duration',
                                      value: material.durationSeconds == null
                                          ? null
                                          : '${material.durationSeconds} seconds',
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Sequence',                                      value: '${material.sequence}',
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Available from',
                                      value: _formatDate(material.availableFrom),
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Available until',
                                      value: _formatDate(material.availableUntil),
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Required',
                                      value: material.isRequired ? 'Yes' : 'No',
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _InfoRow(
                                      label: 'Counts toward progress',
                                      value: material.countsTowardProgress ? 'Yes' : 'No',
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth * 2 + gap,
                                    child: _InfoRow(
                                      label: 'Description',
                                      value: material.description,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, this.value});
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final displayValue = value?.trim().isNotEmpty == true ? value!.trim() : '—';
    return Container(
      constraints: const BoxConstraints(minHeight: 91),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FCF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD6ECE2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, height: 1.2,
                  fontWeight: FontWeight.w700, color: Color(0xFF58756E))),
          const SizedBox(height: 6),
          SelectableText(displayValue,
              style: const TextStyle(fontSize: 12, height: 1.25,
                  fontWeight: FontWeight.w600, color: Color(0xFF173D36))),
        ],
      ),
    );
  }
}

class _EditMaterialDialog extends ConsumerStatefulWidget {
  const _EditMaterialDialog({required this.material});
  final LearningMaterial material;

  @override
  ConsumerState<_EditMaterialDialog> createState() =>
      _EditMaterialDialogState();
}

class _EditMaterialDialogState
    extends ConsumerState<_EditMaterialDialog> {
  final form = GlobalKey<FormState>();
  late final TextEditingController title;
  late final TextEditingController description;
  late final TextEditingController externalUrl;
  late final TextEditingController duration;
  late final TextEditingController sequence;
  DateTime? availableFrom;
  DateTime? availableUntil;
  late bool isRequired;
  late bool countsTowardProgress;
  String? teacherUuid;
  late Future<List<Teacher>> teacherOptions;
  bool saving = false;
  bool picking = false;
  String? error;
  bool get locked => saving || picking;

  @override
  void initState() {
    super.initState();
    final m = widget.material;
    title = TextEditingController(text: m.title);
    description = TextEditingController(text: m.description);
    externalUrl = TextEditingController(text: m.externalUrl);
    duration = TextEditingController(
      text: m.durationSeconds?.toString() ?? '',
    );
    sequence = TextEditingController(text: '${m.sequence}');
    availableFrom = m.availableFrom?.toLocal();
    availableUntil = m.availableUntil?.toLocal();
    isRequired = m.isRequired;
    countsTowardProgress = m.countsTowardProgress;
    teacherUuid = m.teacherUuid;
    teacherOptions = loadTeachers();
  }

  Future<List<Teacher>> loadTeachers() async {
    final teachers = <Teacher>[];
    var page = 1;
    while (true) {
      final result = await ref.read(teacherRepositoryProvider).list(
        isActive: true,
        page: page,
      );
      teachers.addAll(result.results.where((teacher) => teacher.isActive));
      if (page * 20 >= result.count) return teachers;
      page++;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      title,
      description,
      externalUrl,
      duration,
      sequence,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? integerError(String? value, {bool optional = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return optional ? null : 'Sequence is required.';
    }
    final number = int.tryParse(text);
    if (!RegExp(r'^\d+$').hasMatch(text) ||
        number == null ||
        number < 0 ||
        number > 2147483647) {
      return 'Enter a whole number from 0 to 2147483647.';
    }
    return null;
  }

  Future<void> pick(bool from) async {
    if (locked) return;
    setState(() => picking = true);
    try {
      final initial =
          (from ? availableFrom : availableUntil) ?? DateTime.now();
      final day = DateTime(initial.year, initial.month, initial.day);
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
      final selected = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      setState(() {
        if (from) {
          availableFrom = selected;
        } else {
          availableUntil = selected;
        }
        error = null;
      });
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> save() async {
    if (locked || !form.currentState!.validate()) return;
    if (availableFrom != null &&
        availableUntil != null &&
        !availableUntil!.isAfter(availableFrom!)) {
      setState(() {
        error = 'Available until must be after available from.';
      });
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final updated = await ref.read(materialRepositoryProvider).update(
        uuid: widget.material.uuid,
        title: title.text.trim(),
        description: description.text.trim(),
        externalUrl: externalUrl.text.trim(),
        teacherUuid: teacherUuid,
        durationSeconds: duration.text.trim().isEmpty
            ? null
            : int.parse(duration.text.trim()),
        sequence: int.parse(sequence.text.trim()),
        availableFrom: availableFrom,
        availableUntil: availableUntil,
        isRequired: isRequired,
        countsTowardProgress: countsTowardProgress,
      );
      if (mounted) Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not save material. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget dateField(String label, DateTime? value, bool from) =>
      FieldLabel(
        label: label,
        child: InputDecorator(
          decoration: adminFieldDecoration(context),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(_formatDate(value)),
              IconButton(
                tooltip: 'Choose $label',
                onPressed: locked ? null : () => pick(from),                icon: const Icon(Icons.calendar_month_outlined),
              ),
              if (value != null)
                IconButton(
                  tooltip: 'Clear $label',
                  onPressed: locked
                      ? null
                      : () => setState(() {
                    if (from) {
                      availableFrom = null;
                    } else {
                      availableUntil = null;
                    }
                    error = null;
                  }),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !locked,
    child: AdminFormDialog(
      icon: Icons.edit_outlined,
      title: 'Edit material',
      subtitle: widget.material.courseName,
      onClose: locked
          ? null
          : () => Navigator.of(context).pop(),
      body: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel(
              label: 'Title',
              required: true,
              child: TextFormField(
                controller: title,
                enabled: !locked,
                maxLength: 255,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Material title',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Title is required.';
                  }
                  if (v.trim().length > 255) {
                    return 'Use at most 255 characters.';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 11),
            FieldLabel(
              label: 'Description',
              child: TextFormField(
                controller: description,
                enabled: !locked,
                minLines: 2,
                maxLines: 4,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Optional description',
                ),
              ),
            ),
            const SizedBox(height: 11),
            FieldLabel(
              label: 'Teacher',
              child: FutureBuilder<List<Teacher>>(
                future: teacherOptions,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Row(
                      children: [
                        const Expanded(child: Text('Could not load teachers.')),
                        TextButton(
                          onPressed: locked
                              ? null
                              : () => setState(() {
                            teacherOptions = loadTeachers();
                          }),
                          child: const Text('Retry'),
                        ),
                      ],
                    );
                  }
                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator();
                  }
                  final teachers = snapshot.data!;
                  return DropdownButtonFormField<String>(
                    value: teachers.any((teacher) => teacher.uuid == teacherUuid)
                        ? teacherUuid
                        : null,
                    isExpanded: true,
                    decoration: adminFieldDecoration(
                      context,
                      hint: 'No teacher assigned',
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('No teacher assigned'),
                      ),
                      for (final teacher in teachers)
                        DropdownMenuItem<String>(
                          value: teacher.uuid,
                          child: Text(
                            teacher.specialization.trim().isEmpty
                                ? teacher.fullName
                                : '${teacher.fullName} • ${teacher.specialization}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: locked
                        ? null
                        : (value) => setState(() => teacherUuid = value),
                  );
                },
              ),
            ),
            if (widget.material.materialType == 'LINK') ...[
              const SizedBox(height: 11),
              FieldLabel(
                label: 'External URL',
                required: true,
                child: TextFormField(
                  controller: externalUrl,
                  enabled: !locked,
                  maxLength: 1000,
                  keyboardType: TextInputType.url,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'https://...',
                  ),
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    final uri = Uri.tryParse(text);
                    if (text.isEmpty) {
                      return 'External URL is required.';
                    }
                    if (text.length > 1000) {
                      return 'Use at most 1000 characters.';
                    }
                    if (uri == null ||
                        !uri.hasAuthority ||
                        uri.host.isEmpty ||
                        !['http', 'https'].contains(
                          uri.scheme.toLowerCase(),
                        )) {
                      return 'Enter a valid HTTP or HTTPS URL.';
                    }
                    return null;
                  },
                ),
              ),
            ],
            const SizedBox(height: 11),
            FormRow(
              left: FieldLabel(
                label: 'Duration (seconds)',
                child: TextFormField(
                  controller: duration,
                  enabled: !locked,
                  keyboardType: TextInputType.number,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'Optional',
                  ),
                  validator: (v) => integerError(v, optional: true),
                ),
              ),
              right: FieldLabel(
                label: 'Sequence',
                required: true,
                child: TextFormField(
                  controller: sequence,
                  enabled: !locked,
                  keyboardType: TextInputType.number,
                  decoration: adminFieldDecoration(
                    context,
                    hint: '1',
                  ),
                  validator: (v) => integerError(v),
                ),
              ),
            ),
            const SizedBox(height: 11),
            dateField('Available from', availableFrom, true),
            const SizedBox(height: 11),
            dateField('Available until', availableUntil, false),
            const SizedBox(height: 8),
            const Text(
              'Dates use your local time. Clear a date to remove '
                  'that availability limit.',
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Required'),
              value: isRequired,
              onChanged: locked
                  ? null
                  : (v) => setState(() => isRequired = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Counts toward progress'),
              value: countsTowardProgress,
              onChanged: locked
                  ? null
                  : (v) => setState(() => countsTowardProgress = v),
            ),
            if (error != null) ...[
              const SizedBox(height: 9),
              AdminErrorBanner(message: error!),
            ],
          ],
        ),
      ),
      actions: [
        AdminOutlineButton(
          label: 'Cancel',
          onPressed: locked
              ? null
              : () => Navigator.of(context).pop(),
        ),
        GradientButton(
          label: 'Save Changes',
          icon: Icons.check,
          loading: saving,
          onPressed: locked ? null : save,
        ),
      ],
    ),
  );
}

String _formatDate(DateTime? value) {
  if (value == null) return '—';
  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} '
      '${two(d.hour)}:${two(d.minute)}';
}



