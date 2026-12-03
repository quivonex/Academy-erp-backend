import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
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

  void refresh() {
    if (busy) return;
    setState(reload);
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
    AppToast.info(message);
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

  IconData _typeIcon(String type) => switch (type.toUpperCase()) {
    'VIDEO' => Icons.play_circle_outline_rounded,
    'LINK' => Icons.link_rounded,
    'PDF' || 'DOCUMENT' || 'DOC' => Icons.description_outlined,
    _ => Icons.menu_book_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !busy,
      child: Container(
        color: _MaterialUi.background,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FutureBuilder<LearningMaterial>(
                    future: result,
                    builder: (context, snapshot) {
                      final state = adminFutureState(
                        snapshot,
                        noun: 'material',
                        onRetry: refresh,
                      );
                      if (state != null) return state;

                      final material = snapshot.data!;
                      final cleanTitle = material.title.replaceFirst(
                        RegExp(r'^\s*\d+(?=[A-Za-z])'),
                        '',
                      );
                      final hasUrl = material.fileUrl.trim().isNotEmpty ||
                          material.externalUrl.trim().isNotEmpty;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Compact Green Hero Card
                          Container(
                            clipBehavior: Clip.antiAlias,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  _MaterialUi.deep,
                                  _MaterialUi.primary,
                                  _MaterialUi.aqua,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: _MaterialUi.primary
                                      .withValues(alpha: 0.18),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  right: -70,
                                  top: -85,
                                  child: Container(
                                    width: 190,
                                    height: 190,
                                    decoration: BoxDecoration(
                                      color: Colors.white
                                          .withValues(alpha: 0.08),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                            BorderRadius.circular(20),
                                          ),
                                          child: const Text(
                                            'LEARNING MATERIAL',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.9,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Material(
                                          color: Colors.white
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                          BorderRadius.circular(9),
                                          child: InkWell(
                                            onTap: busy ? null : refresh,
                                            borderRadius:
                                            BorderRadius.circular(9),
                                            child: const Padding(
                                              padding: EdgeInsets.all(5),
                                              child: Icon(
                                                Icons.refresh_rounded,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.18),
                                            borderRadius:
                                            BorderRadius.circular(13),
                                            border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.32),
                                            ),
                                          ),
                                          child: Icon(
                                            _typeIcon(material.materialType),
                                            color: Colors.white,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 11),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                cleanTitle,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 18,
                                                  height: 1.15,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                material.courseName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Color(0xFFE1FAF8),
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        SoftBadge(label: material.materialType),
                                        ActiveBadge(active: material.isActive),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              if (hasUrl)
                                AdminOutlineButton(
                                  label: material.materialType.toUpperCase() ==
                                      'VIDEO'
                                      ? 'Play Video'
                                      : material.materialType.toUpperCase() ==
                                      'LINK'
                                      ? 'Open Link'
                                      : 'Open Material',
                                  icon: material.materialType.toUpperCase() ==
                                      'VIDEO'
                                      ? Icons.play_circle_outline
                                      : Icons.open_in_new_outlined,
                                  onPressed: busy
                                      ? null
                                      : () => openMaterial(material),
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
                          if (busy) ...[
                            const SizedBox(height: 12),
                            const LinearProgressIndicator(
                              color: _MaterialUi.primary,
                              backgroundColor: _MaterialUi.mint,
                            ),
                          ],
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: _MaterialUi.cardDecoration,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: _MaterialUi.mint,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.info_outline_rounded,
                                        color: _MaterialUi.primary,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Expanded(
                                      child: Text(
                                        'Material information',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: _MaterialUi.navy,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const Divider(
                                  height: 1,
                                  color: _MaterialUi.border,
                                ),
                                const SizedBox(height: 4),
                                _InfoRow(
                                  label: 'Course',
                                  value: material.courseName,
                                ),
                                _InfoRow(
                                  label: 'Subject',
                                  value: material.subjectName,
                                ),
                                _InfoRow(
                                  label: 'Chapter',
                                  value: material.chapterTitle,
                                ),
                                _InfoRow(
                                  label: 'Lesson',
                                  value: material.lessonTitle,
                                ),
                                _InfoRow(
                                  label: 'Type',
                                  value: material.materialType,
                                ),
                                _InfoRow(
                                  label: 'Teacher',
                                  value: material.teacherName,
                                ),
                                _InfoRow(
                                  label: 'Source',
                                  value: material.source,
                                ),
                                _InfoRow(
                                  label: 'File key',
                                  value: material.fileKey,
                                ),
                                _InfoRow(
                                  label: 'External URL',
                                  value: material.externalUrl,
                                ),
                                _InfoRow(
                                  label: 'Duration',
                                  value: material.durationSeconds == null
                                      ? null
                                      : '${material.durationSeconds} seconds',
                                ),
                                _InfoRow(
                                  label: 'Sequence',
                                  value: '${material.sequence}',
                                ),
                                _InfoRow(
                                  label: 'Available from',
                                  value: _formatDate(material.availableFrom),
                                ),
                                _InfoRow(
                                  label: 'Available until',
                                  value: _formatDate(material.availableUntil),
                                ),
                                _InfoRow(
                                  label: 'Required',
                                  value: material.isRequired ? 'Yes' : 'No',
                                ),
                                _InfoRow(
                                  label: 'Counts toward progress',
                                  value: material.countsTowardProgress
                                      ? 'Yes'
                                      : 'No',
                                ),
                                _InfoRow(
                                  label: 'Description',
                                  value: material.description,
                                  isLast: true,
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
          ),
        ),
      ),
    );
  }
}

class _MaterialUi {
  static const deep = Color(0xFF007D69);
  static const primary = Color(0xFF009E87);
  static const aqua = Color(0xFF25C4A4);
  static const mint = Color(0xFFDDF8EB);
  static const navy = Color(0xFF173D36);
  static const muted = Color(0xFF58786F);
  static const background = Color(0xFFF0FAF5);
  static const border = Color(0xFFCBE8DC);

  static BoxDecoration cardDecoration = BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Colors.white, Color(0xFFF3FCF7)],
    ),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: deep.withValues(alpha: 0.05),
        blurRadius: 16,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

// Side-by-side label & value row (eka samore ek)
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    this.value,
    this.isLast = false,
  });

  final String label;
  final String? value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final displayValue = value?.trim().isNotEmpty == true ? value!.trim() : '—';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: _MaterialUi.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _MaterialUi.muted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: SelectableText(
              displayValue,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _MaterialUi.navy,
              ),
            ),
          ),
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

class _EditMaterialDialogState extends ConsumerState<_EditMaterialDialog> {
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
  bool saving = false;
  bool picking = false;
  String? error;
  bool get locked => saving || picking;

  static const _inputStyle = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    color: _MaterialUi.navy,
  );

  static const _hintStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Color(0xFF7B938D),
  );

  InputDecoration _fieldDeco({String? hint}) =>
      adminFieldDecoration(context, hint: hint).copyWith(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        hintStyle: _hintStyle,
      );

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
        firstDate: day.isBefore(DateTime(2000)) ? day : DateTime(2000),
        lastDate:
        day.isAfter(DateTime(2100, 12, 31)) ? day : DateTime(2100, 12, 31),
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

  Widget dateField(String label, DateTime? value, bool from) => FieldLabel(
    label: label,
    child: InputDecorator(
      decoration: _fieldDeco(),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(_formatDate(value), style: _inputStyle),
          IconButton(
            tooltip: 'Choose $label',
            onPressed: locked ? null : () => pick(from),
            icon: const Icon(Icons.calendar_month_outlined, size: 19),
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
              icon: const Icon(Icons.close, size: 19),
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
      onClose: locked ? null : () => Navigator.of(context).pop(),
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
                style: _inputStyle,
                decoration: _fieldDeco(hint: 'Material title'),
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
                style: _inputStyle,
                decoration: _fieldDeco(hint: 'Optional description'),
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
                  style: _inputStyle,
                  decoration: _fieldDeco(hint: 'https://...'),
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
                  style: _inputStyle,
                  decoration: _fieldDeco(hint: 'Optional'),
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
                  style: _inputStyle,
                  decoration: _fieldDeco(hint: '1'),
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
              style: TextStyle(fontSize: 11.5, color: _MaterialUi.muted),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'Required',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
              value: isRequired,
              onChanged: locked
                  ? null
                  : (v) => setState(() => isRequired = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'Counts toward progress',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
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
          onPressed: locked ? null : () => Navigator.of(context).pop(),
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
  final period = d.hour >= 12 ? 'PM' : 'AM';
  final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} '
      '${two(hour12)}:${two(d.minute)} $period';
}
