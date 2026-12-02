import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../../courses/data/course_repository.dart';
import '../../live_classes/data/live_class_repository.dart';
import '../../subjects/data/chapter_repository.dart';
import '../../subjects/data/lesson_repository.dart';
import '../../subjects/data/subject_repository.dart';
import '../../teachers/data/teacher_repository.dart';
// Learning material model and repository imports.
import '../data/material.dart';
import '../data/material_repository.dart';

class MaterialsListScreen extends ConsumerStatefulWidget {
  const MaterialsListScreen({super.key});

  @override
  ConsumerState<MaterialsListScreen> createState() =>
      _MaterialsListScreenState();
}

class _MaterialsListScreenState extends ConsumerState<MaterialsListScreen> {
  final searchController = TextEditingController();

  late Future<LearningMaterialPage> result;

  String search = '';
  String? typeFilter;
  int page = 1;
  bool creating = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void reload() {
    result = ref.read(materialRepositoryProvider).list(
      page: page,
      search: search,
      materialType: typeFilter,
    );
  }

  void refresh() => setState(reload);

  void applySearch() => setState(() {
    search = searchController.text.trim();
    page = 1;
    reload();
  });

  void setType(String? value) => setState(() {
    typeFilter = value;
    page = 1;
    reload();
  });

  Future<void> openCreate() async {
    if (creating) return;

    setState(() => creating = true);

    try {
      final created = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _CreateMaterialDialog(),
      );

      if (!mounted || created != true) return;

      setState(() {
        searchController.clear();
        search = '';
        typeFilter = null;
        page = 1;
        reload();
      });

      AppToast.success('Material created successfully.');
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      color: const Color(0xFFF0FAF5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: FutureBuilder<LearningMaterialPage>(
              future: result,
              builder: (context, snapshot) {
                final state = adminFutureState(
                  snapshot,
                  noun: 'materials',
                  onRetry: refresh,
                );

                final data = state == null ? snapshot.data : null;
                final rows = data?.results ?? const <LearningMaterial>[];

                int countOf(String type) => rows
                    .where((m) => m.materialType.toUpperCase() == type)
                    .length;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                    _MaterialsHero(onRefresh: refresh, onAdd: creating ? null : openCreate),
                    const SizedBox(height: 9),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final columns = width < 600
                            ? 2
                            : width < 1000
                            ? 2
                            : 4;
                        const gap = 9.0;
                        final cardWidth =
                            (width - gap * (columns - 1)) / columns;

                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            SizedBox(
                              width: cardWidth,
                              child: _MaterialStatCard(
                                label: 'Matching materials',
                                value: data == null ? '…' : '${data.count}',
                                caption: search.isEmpty && typeFilter == null
                                    ? 'All items'
                                    : 'Filtered view',
                                icon: Icons.folder_outlined,
                                iconColor: const Color(0xFF009E87),
                                iconBg: const Color(0xFFDDF8EB),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _MaterialStatCard(
                                label: 'Videos',
                                value: data == null ? '…' : '${countOf('VIDEO')}',
                                caption: 'On page',
                                icon: Icons.play_circle_outline_rounded,
                                iconColor: const Color(0xFF009E87),
                                iconBg: const Color(0xFFDDF8EB),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _MaterialStatCard(
                                label: 'PDFs & docs',
                                value: data == null
                                    ? '…'
                                    : '${countOf('PDF') + countOf('DOCUMENT')}',
                                caption: 'On page',
                                icon: Icons.description_outlined,
                                iconColor: const Color(0xFF007D69),
                                iconBg: const Color(0xFFE9F8F5),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _MaterialStatCard(
                                label: 'Links',
                                value: data == null ? '…' : '${countOf('LINK')}',
                                caption: 'On page',
                                icon: Icons.link_rounded,
                                iconColor: const Color(0xFF009E87),
                                iconBg: const Color(0xFFE9F8F5),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 11),
                    _MaterialSearchBar(
                      controller: searchController,
                      onSearch: applySearch,
                      onClear: search.isEmpty && searchController.text.isEmpty
                          ? null
                          : () {
                        searchController.clear();
                        applySearch();
                      },
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final type in const [
                            null,
                            'VIDEO',
                            'PDF',
                            'DOCUMENT',
                            'LINK',
                          ]) ...[
                            if (type != null) const SizedBox(width: 8),
                            _MaterialFilterPill(
                              label: type ?? 'ALL',
                              selected: typeFilter == type,
                              onTap: () => setType(type),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    if (state != null)
                      state
                    else ...[
                      if (rows.isEmpty)
                        AdminStateMessage(
                          icon: Icons.upload_file_rounded,
                          title: 'No materials found',
                          message:
                          'Add a material or change the filters/page.',
                          actionLabel: 'Add material',
                          onAction: creating ? null : openCreate,
                        ),
                      for (var index = 0; index < rows.length; index++) ...[
                        _MaterialCard(
                          material: rows[index],
                          onTap: () async {
                            await context.push('/materials/${rows[index].uuid}');
                            if (mounted) refresh();
                          },
                        ),
                        const SizedBox(height: 9),
                      ],
                      if (data!.count > 0 || page > 1)
                        AdminPager(
                          page: page,
                          pageSize: 20,
                          total: data.count,
                          noun: 'materials',
                          onPage: (next) => setState(() {
                            page = next;
                            reload();
                          }),
                        ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MaterialStatCard extends StatelessWidget {
  const _MaterialStatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 126),
      padding: const EdgeInsets.all(10),      decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFD6ECE2)),
      boxShadow: [BoxShadow(
        color: const Color(0xFF007D69).withValues(alpha: 0.045),
        blurRadius: 14,
        offset: const Offset(0, 5),
      )],
    ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(height: 6),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(value, maxLines: 1,
              style: jakarta(const TextStyle(
                color: Color(0xFF173D36), fontSize: 25,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              )),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            softWrap: true,
            style: const TextStyle(
              color: Color(0xFF173D36),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF58756E),
              fontSize: 10,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _MaterialsHero extends StatelessWidget {
  const _MaterialsHero({required this.onRefresh, required this.onAdd});

  final VoidCallback onRefresh;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)],
        ),
        boxShadow: [BoxShadow(
          color: const Color(0xFF009E87).withValues(alpha: 0.14),
          blurRadius: 22,
          offset: const Offset(0, 9),
        )],
      ),
      child: Stack(children: [
        Positioned(
          right: -70, top: -95,
          child: Container(
            width: 205, height: 205,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text('ACADEMY RESOURCES',
                    style: TextStyle(color: Colors.white, fontSize: 10,
                        fontWeight: FontWeight.w800, letterSpacing: 0.7)),
              ),
              const Spacer(),
              IconButton.filledTonal(
                onPressed: onRefresh,
                tooltip: 'Refresh materials',
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.16)),
              ),
            ]),
            const SizedBox(height: 13),
            const Text('Learning Materials',
                style: TextStyle(color: Colors.white, fontSize: 22,
                    fontWeight: FontWeight.w800, height: 1.15)),
            const SizedBox(height: 8),
            Text('Organize videos, notes, documents and learning links.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12, height: 1.45)),
            const SizedBox(height: 9),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Material'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF007D69),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13)),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ]),
    );
  }
}

class _MaterialSearchBar extends StatelessWidget {
  const _MaterialSearchBar({
    required this.controller,
    required this.onSearch,
    this.onClear,
  });

  final TextEditingController controller;
  final VoidCallback onSearch;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6ECE2)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: Color(0xFF7C9D9E),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
              decoration: const InputDecoration(
                hintText: 'Search materials...',
                hintStyle: TextStyle(color: Color(0xFF7C9D9E), fontSize: 14),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          if (onClear != null)
            IconButton(
              onPressed: onClear,
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: Color(0xFF7C9D9E),
              ),
              visualDensity: VisualDensity.compact,
            ),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: onSearch,
            child: const Text(
              'Search',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF009E87),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MaterialFilterPill extends StatelessWidget {
  const _MaterialFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF009E87) : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color:
              selected ? const Color(0xFF009E87) : const Color(0xFFD6ECE2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? Colors.white : const Color(0xFF173D36),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Remove leading lesson numbering from the list display only.
String _displayMaterialTitle(String title) {
  return title.replaceFirst(RegExp(r'^\s*\d{1,2}(?!\d)[.)_-]?\s*(?=[A-Za-z])'), '').trimLeft();
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({
    required this.material,
    required this.onTap,
  });

  final LearningMaterial material;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF173D36);
    const teal = Color(0xFF009E87);
    const mint = Color(0xFFDDF8EB);
    const muted = Color(0xFF58756E);
    final type = material.materialType.toUpperCase();    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD6ECE2)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF007D69).withValues(alpha: 0.055),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: mint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_icon(type), color: teal, size: 19),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _displayMaterialTitle(material.title),
                          softWrap: true,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: navy,
                            fontSize: 14,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (material.description.trim().isNotEmpty) ...[
                          const SizedBox(height: 7),
                          Text(
                            material.description,
                            softWrap: true,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: muted,
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 7,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _MaterialTagPill(
                    icon: _icon(type),
                    label: type,
                    highlight: true,
                  ),
                  if (material.isRequired)
                    const _MaterialTagPill(
                      icon: Icons.priority_high_rounded,
                      label: 'Required',
                      highlight: true,
                    ),
                  _MaterialTagPill(
                    icon: Icons.menu_book_outlined,
                    label: material.courseName,
                  ),
                  if ((material.teacherName ?? '').trim().isNotEmpty)
                    _MaterialTagPill(
                      icon: Icons.person_outline_rounded,
                      label: material.teacherName!,
                    ),
                  if ((material.subjectName ?? '').trim().isNotEmpty)
                    _MaterialTagPill(
                      icon: Icons.label_outline_rounded,
                      label: material.subjectName!,
                    ),
                  if ((material.chapterTitle ?? '').trim().isNotEmpty)
                    _MaterialTagPill(
                      icon: Icons.book_outlined,
                      label: material.chapterTitle!,
                    ),
                  if ((material.lessonTitle ?? '').trim().isNotEmpty)
                    _MaterialTagPill(
                      icon: Icons.bookmark_outline_rounded,
                      label: material.lessonTitle!,
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5FBF7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 9,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          material.isActive
                              ? Icons.check_circle_rounded
                              : Icons.pause_circle_outline_rounded,
                          size: 16,
                          color: material.isActive
                              ? const Color(0xFF078568)
                              : muted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          material.isActive ? 'Active' : 'Inactive',
                          style: TextStyle(
                            color: material.isActive
                                ? const Color(0xFF078568)
                                : muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_upload_outlined,
                            color: teal, size: 15),
                        const SizedBox(width: 5),
                        Text(
                          material.source.replaceAll('_', ' '),
                          style: const TextStyle(
                            color: navy,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: const [
                  Text('View material', style: TextStyle(
                    color: teal, fontSize: 12, fontWeight: FontWeight.w700,
                  )),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward_ios_rounded, size: 12, color: teal),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MaterialTagPill extends StatelessWidget {
  const _MaterialTagPill({
    this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData? icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFDDF8EB) : const Color(0xFFF5FBF7),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: highlight ? const Color(0xFFB7E5E0) : const Color(0xFFD6ECE2),
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: const Color(0xFF009E87)),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                softWrap: true,
                style: TextStyle(
                  color: highlight ? const Color(0xFF007D69) : const Color(0xFF173D36),
                  fontSize: 11,
                  height: 1.3,
                  fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice {
  const _Choice(this.uuid, this.label);

  final String uuid;
  final String label;
}

class _ChoicePage {
  const _ChoicePage(this.count, this.items);

  final int count;
  final List<_Choice> items;
}

class _CreateMaterialDialog extends ConsumerStatefulWidget {
  const _CreateMaterialDialog();

  @override
  ConsumerState<_CreateMaterialDialog> createState() =>
      _CreateMaterialDialogState();
}

class _CreateMaterialDialogState extends ConsumerState<_CreateMaterialDialog> {
  static const _teal = Color(0xFF009E87);
  static const _navy = Color(0xFF173D36);
  static const _muted = Color(0xFF58756E);
  static const _border = Color(0xFFD6ECE2);
  static const _mint = Color(0xFFF7FCF9);

  InputDecoration _formDecoration(String hint, {IconData? icon}) => InputDecoration(
    hintText: hint, hintStyle: const TextStyle(color: Color(0xFF849D9F), fontSize: 13),
    prefixIcon: icon == null ? null : Icon(icon, size: 19, color: _teal),
    filled: true, fillColor: _mint, isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _teal, width: 1.5)),
    disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _border)),
    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.redAccent)),
    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
  );

  Widget _formLabel(String text, {bool required = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text('$text${required ? ' *' : ''}', style: const TextStyle(color: _navy, fontSize: 12.5, fontWeight: FontWeight.w700)),
  );


  static const hierarchy = [
    'course',
    'subject',
    'chapter',
    'lesson',
  ];

  final formKey = GlobalKey<FormState>();

  final title = TextEditingController();
  final description = TextEditingController();
  final courseSearch = TextEditingController();
  final externalUrl = TextEditingController();
  final duration = TextEditingController();
  final sequence = TextEditingController(text: '1');
  final selected = <String, String?>{};
  final options = <String, List<_Choice>>{};
  final loading = <String, bool>{};
  final errors = <String, String?>{};
  final tickets = <String, int>{};

  String materialType = 'VIDEO';
  String source = 'DIRECT_UPLOAD';

  PlatformFile? selectedFile;
  DateTime? availableFrom;
  DateTime? availableUntil;

  bool isRequired = true;
  bool countsTowardProgress = true;
  bool saving = false;
  bool picking = false;

  String? error;

  bool get waiting => loading.values.any((value) => value);

  int get maximumBytes => (materialType == 'VIDEO' ? 100 : 25) * 1024 * 1024;

  List<String> get extensions => switch (materialType) {
    'VIDEO' => ['mp4', 'webm', 'mov'],
    'PDF' => ['pdf'],
    'DOCUMENT' => ['pdf', 'doc', 'docx'],
    _ => <String>[],
  };

  @override
  void initState() {
    super.initState();
    loadOptions('course');
    loadOptions('teacher');
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    courseSearch.dispose();
    externalUrl.dispose();
    duration.dispose();
    sequence.dispose();
    super.dispose();
  }

  String? parentOf(String kind) => switch (kind) {
    'teacher' => null,
    'subject' => selected['course'],
    'chapter' => selected['subject'],
    'lesson' => selected['chapter'],
    'live' => selected['course'],
    _ => null,
  };

  Future<_ChoicePage> fetchOptions(
      String kind,
      String? parent,
      int page,
      ) async {
    switch (kind) {
      case 'course':
        {
          final data =
          await ref.read(courseRepositoryProvider).list(page: page);

          return _ChoicePage(data.count, [
            for (final c in data.results.where((c) => c.isActive))
              _Choice(c.uuid, '${c.name} (${c.code})'),
          ]);
        }

      case 'teacher':
        {
          final data = await ref.read(teacherRepositoryProvider).list(
            isActive: true,
            page: page,
          );

          return _ChoicePage(data.count, [
            for (final teacher in data.results.where((item) => item.isActive))
              _Choice(
                teacher.uuid,
                teacher.specialization.trim().isEmpty
                    ? teacher.fullName
                    : '\${teacher.fullName} • \${teacher.specialization}',
              ),
          ]);
        }

      case 'subject':
        {
          final data = await ref.read(subjectRepositoryProvider).list(
            courseUuid: parent!,
            page: page,
          );

          return _ChoicePage(data.count, [
            for (final s in data.results.where((s) => s.isActive))
              _Choice(s.uuid, s.name),
          ]);
        }

      case 'chapter':
        {
          final data = await ref.read(chapterRepositoryProvider).list(
            subjectUuid: parent!,
            page: page,
          );

          return _ChoicePage(data.count, [
            for (final c in data.results.where((c) => c.isActive))
              _Choice(c.uuid, c.title),
          ]);
        }

      case 'lesson':
        {
          final data = await ref.read(lessonRepositoryProvider).list(
            chapterUuid: parent!,
            page: page,
          );

          return _ChoicePage(data.count, [
            for (final l in data.results.where((l) => l.isActive))
              _Choice(l.uuid, l.title),
          ]);
        }

      case 'live':
        {
          final data = await ref.read(liveClassRepositoryProvider).list(
            courseUuid: parent!,
            page: page,
          );

          return _ChoicePage(data.count, [
            for (final c in data.results.where((c) => c.isActive))
              _Choice(c.uuid, '${c.title} • ${c.status}'),
          ]);
        }

      default:
        throw StateError('Unknown dropdown');
    }
  }

  Future<void> loadOptions(String kind) async {
    if (saving || picking) return;

    final parent = parentOf(kind);

    if (kind != 'course' && kind != 'teacher' && parent == null) return;

    final ticket = (tickets[kind] ?? 0) + 1;
    tickets[kind] = ticket;

    setState(() {
      loading[kind] = true;
      errors[kind] = null;
    });

    try {
      final all = <String, _Choice>{};
      var page = 1;

      while (true) {
        final data = await fetchOptions(kind, parent, page);

        if (!mounted || tickets[kind] != ticket) return;

        for (final item in data.items) {
          all[item.uuid] = item;
        }

        if (page * 20 >= data.count) break;

        page++;
      }

      setState(() => options[kind] = all.values.toList());
    } on ApiException catch (e) {
      if (mounted && tickets[kind] == ticket) {
        setState(() => errors[kind] = e.message);
      }
    } catch (_) {
      if (mounted && tickets[kind] == ticket) {
        setState(() {
          errors[kind] = 'Could not load $kind options. Please retry.';
        });
      }
    } finally {
      if (mounted && tickets[kind] == ticket) {
        setState(() => loading[kind] = false);
      }
    }
  }

  void resetOption(String kind) {
    tickets[kind] = (tickets[kind] ?? 0) + 1;
    selected[kind] = null;
    options[kind] = [];
    errors[kind] = null;
    loading[kind] = false;
  }

  void select(String kind, String? value) {
    if (saving || picking) return;

    final index = hierarchy.indexOf(kind);

    setState(() {
      selected[kind] = value;
      error = null;

      if (index >= 0) {
        for (final child in hierarchy.skip(index + 1)) {
          resetOption(child);
        }
      }

      if (kind == 'course') resetOption('live');
    });

    if (value != null && index >= 0 && index < hierarchy.length - 1) {
      loadOptions(hierarchy[index + 1]);
    }

    if (kind == 'course' && value != null && source == 'LIVE_CLASS_RECORDING') {
      loadOptions('live');
    }
  }

  String? validateFile(PlatformFile file) {
    final bytes = file.bytes;

    if (bytes == null || bytes.isEmpty) {
      return 'Could not read the file. Select it again.';
    }

    final extension = file.name.split('.').last.toLowerCase();

    if (!extensions.contains(extension)) {
      return 'Allowed files: ${extensions.join(', ')}.';
    }

    if (file.size > maximumBytes || bytes.lengthInBytes > maximumBytes) {
      return 'Maximum file size is '
          '${maximumBytes ~/ (1024 * 1024)} MB.';
    }

    if (extension == 'pdf' &&
        (bytes.length < 5 ||
            bytes[0] != 37 ||
            bytes[1] != 80 ||
            bytes[2] != 68 ||
            bytes[3] != 70 ||
            bytes[4] != 45)) {
      return 'Selected file is not a valid PDF.';
    }

    return null;
  }

  Future<void> chooseFile() async {
    if (saving || picking || materialType == 'LINK') return;

    setState(() => picking = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: extensions,
        withData: true,
        allowMultiple: false,
      );

      if (!mounted || result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.first;
      final issue = validateFile(file);

      setState(() {
        if (issue == null) selectedFile = file;
        error = issue;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not select the file. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> pickDate(bool start) async {
    if (saving || picking) return;

    setState(() => picking = true);

    try {
      final initial =
          (start ? availableFrom : availableUntil ?? availableFrom) ??
              DateTime.now();

      final day = DateTime(
        initial.year,
        initial.month,
        initial.day,
      );

      final date = await showDatePicker(
        context: context,        initialDate: day,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100, 12, 31),
      );

      if (!mounted || date == null) return;

      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
      );

      if (!mounted || time == null) return;

      setState(() {
        final value = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );

        if (start) {
          availableFrom = value;
        } else {
          availableUntil = value;
        }

        error = null;
      });
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  String? integer(String? value, {bool optional = false}) {
    final text = (value ?? '').trim();

    if (optional && text.isEmpty) return null;

    final number = int.tryParse(text);

    if (!RegExp(r'^\d+$').hasMatch(text) ||
        number == null ||
        number > 2147483647) {
      return 'Enter a whole number from 0 to 2147483647.';
    }

    return null;
  }

  Future<void> save() async {
    if (saving || picking || waiting || !formKey.currentState!.validate()) {
      return;
    }

    if (availableFrom != null &&
        availableUntil != null &&
        !availableUntil!.isAfter(availableFrom!)) {
      setState(() {
        error = 'Availability end must be after availability start.';
      });
      return;
    }

    if (materialType != 'LINK') {
      final issue = selectedFile == null
          ? 'Please select a file.'
          : validateFile(selectedFile!);

      if (issue != null) {
        setState(() => error = issue);
        return;
      }
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await ref.read(materialRepositoryProvider).create(
        courseUuid: selected['course']!,
        subjectUuid: selected['subject'],
        chapterUuid: selected['chapter'],
        lessonUuid: selected['lesson'],
        teacherUuid: selected['teacher'],
        liveClassUuid:
        source == 'LIVE_CLASS_RECORDING' ? selected['live'] : null,
        title: title.text,
        description: description.text,
        materialType: materialType,
        source: source,
        externalUrl: materialType == 'LINK' ? externalUrl.text : '',
        fileBytes: materialType == 'LINK' ? null : selectedFile!.bytes,
        fileName: materialType == 'LINK' ? null : selectedFile!.name,
        durationSeconds: duration.text.trim().isEmpty
            ? null
            : int.parse(duration.text.trim()),
        sequence: int.parse(sequence.text.trim()),
        availableFrom: availableFrom,
        availableUntil: availableUntil,
        isRequired: isRequired,
        countsTowardProgress: countsTowardProgress,
      );

      if (mounted) Navigator.of(context).pop(true);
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

  Widget dropdown(
      String kind,
      String label, {
        bool required = false,
      }) {
    final query = courseSearch.text.trim().toLowerCase();

    final items = (options[kind] ?? const <_Choice>[])
        .where(
          (item) =>
      kind != 'course' ||
          query.isEmpty ||
          item.label.toLowerCase().contains(query) ||
          item.uuid == selected[kind],
    )
        .toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _formLabel(label, required: required),
          DropdownButtonFormField<String>(
            key: ValueKey(
              '$kind-${parentOf(kind)}-${selected[kind]}',
            ),
            value: selected[kind],
            isExpanded: true,
            decoration: _formDecoration('Select $label').copyWith(
              suffixIcon: !required && selected[kind] != null
                  ? IconButton(
                tooltip: 'Clear $label',
                onPressed: saving || picking
                    ? null
                    : () => select(kind, null),
                icon: const Icon(Icons.clear),
              )
                  : null,
            ),
            items: [
              for (final item in items)
                DropdownMenuItem(
                  value: item.uuid,
                  child: Text(
                    item.label,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: saving ||
                picking ||
                loading[kind] == true ||
                errors[kind] != null ||
                items.isEmpty
                ? null
                : (value) => select(kind, value),
            validator: (value) =>
            required && value == null ? 'Please select $kind.' : null,
          ),
          if (loading[kind] == true) const LinearProgressIndicator(),
          if (errors[kind] != null) ...[
            Text(
              errors[kind]!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed:
                saving || picking ? null : () => loadOptions(kind),
                child: Text('Retry $kind'),
              ),
            ),
          ] else if (loading[kind] != true && items.isEmpty)
            const Text('No matching active options available.'),
        ],
      ),
    );
  }

  Widget field(TextEditingController controller, String label, {
    int? maxLength, int lines = 1, bool numeric = false,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _formLabel(label, required: label == 'Title'),
      TextFormField(
        controller: controller, enabled: !saving && !picking,
        maxLength: maxLength, maxLines: lines, validator: validator,
        keyboardType: numeric ? TextInputType.number : null,
        decoration: _formDecoration(label == 'Title' ? 'Enter material title' : label == 'Description' ? 'Enter description (optional)' : label),
      ),
    ]),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving && !picking,
    child: AdminFormDialog(
      icon: Icons.upload_file_rounded,
      title: 'Add material',
      subtitle: 'Enter learning material details',
      onClose: saving || picking ? null : () => Navigator.of(context).pop(),
      body: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            field(
              title,
              'Title',
              maxLength: 255,
              validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Title is required.' : null,
            ),
            field(description, 'Description', lines: 3),
            _formLabel('Search course'),
            TextFormField(
              controller: courseSearch, enabled: !saving && !picking,
              decoration: _formDecoration('Filter loaded courses', icon: Icons.search_rounded),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 9),
            dropdown('course', 'Course', required: true),
            dropdown('teacher', 'Teacher (optional)'),
            if (selected['course'] != null)
              dropdown('subject', 'Subject (optional)'),
            if (selected['subject'] != null)
              dropdown('chapter', 'Chapter (optional)'),
            if (selected['chapter'] != null)
              dropdown('lesson', 'Lesson (optional)'),
            _formLabel('Material type'),
            DropdownButtonFormField<String>(
              value: materialType,
              decoration: _formDecoration('Select material type'),
              items: [
                for (final type in [
                  'VIDEO',
                  'PDF',
                  'DOCUMENT',
                  'LINK',
                ])
                  DropdownMenuItem(
                    value: type,
                    child: Text(type),
                  ),
              ],
              onChanged: saving || picking
                  ? null
                  : (value) {
                if (value == null) return;

                setState(() {
                  materialType = value;
                  selectedFile = null;
                  error = null;
                });
              },
            ),
            const SizedBox(height: 9),
            _formLabel('Source'),
            DropdownButtonFormField<String>(
              value: source,
              isExpanded: true,
              decoration: _formDecoration('Select source'),
              items: const [
                DropdownMenuItem(
                  value: 'DIRECT_UPLOAD',
                  child: Text('Direct upload'),
                ),
                DropdownMenuItem(
                  value: 'LIVE_CLASS_RECORDING',
                  child: Text('Live class recording'),
                ),
              ],
              onChanged: saving || picking
                  ? null
                  : (value) {
                if (value == null) return;

                setState(() {
                  source = value;
                  resetOption('live');
                  error = null;
                });

                if (source == 'LIVE_CLASS_RECORDING' &&
                    selected['course'] != null) {
                  loadOptions('live');
                }
              },
            ),
            const SizedBox(height: 10),
            if (source == 'LIVE_CLASS_RECORDING' &&
                selected['course'] != null)
              dropdown('live', 'Related live class (optional)'),
            if (materialType == 'LINK')
              field(
                externalUrl,
                'External URL',
                maxLength: 1000,
                validator: (value) {
                  final uri = Uri.tryParse(
                    (value ?? '').trim(),
                  );

                  if (uri == null ||
                      !['http', 'https'].contains(uri.scheme) ||
                      uri.host.isEmpty) {
                    return 'Enter a valid http/https URL.';
                  }

                  return null;
                },
              )
            else ...[
              _formLabel(materialType == 'VIDEO' ? 'Upload video' : 'Upload file'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: _mint, borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFBBDCD9)),
                ),
                child: Column(children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(color: const Color(0xFFDDF8EB), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.cloud_upload_outlined, color: _teal, size: 23),
                  ),
                  const SizedBox(height: 9),
                  Text(selectedFile == null ? 'Choose your file' : selectedFile!.name,
                      textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: _navy, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 5),
                  Text('Allowed: ${extensions.join(', ')} • Max ${maximumBytes ~/ (1024 * 1024)} MB',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: _muted)),
                  const SizedBox(height: 9),
                  Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                    OutlinedButton.icon(
                      onPressed: saving || picking ? null : chooseFile,
                      icon: const Icon(Icons.attach_file_rounded, size: 17),
                      label: const Text('Select file'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _teal, backgroundColor: Colors.white,
                        side: const BorderSide(color: _border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                      ),
                    ),
                    if (selectedFile != null)
                      TextButton(
                        onPressed: saving || picking ? null : () => setState(() { selectedFile = null; error = null; }),
                        child: const Text('Remove file'),
                      ),
                  ]),
                ]),
              ),
              const SizedBox(height: 10),
            ],
            field(
              duration,
              'Duration seconds (optional)',
              numeric: true,
              validator: (value) => integer(value, optional: true),
            ),
            field(
              sequence,
              'Sequence',
              numeric: true,
              validator: integer,
            ),
            for (final start in [true, false]) ...[
              _formLabel(start ? 'Available from (local time)' : 'Available until (local time)'),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(                  color: _mint, borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: _border)),
                    title: Text(_date(start ? availableFrom : availableUntil), style: const TextStyle(color: _navy, fontSize: 13)),
                    onTap: saving || picking ? null : () => pickDate(start),
                    trailing: (start ? availableFrom : availableUntil) == null
                        ? const Icon(Icons.calendar_month_outlined, color: _teal)
                        : IconButton(
                      tooltip: 'Clear date', icon: const Icon(Icons.clear, color: _teal),
                      onPressed: saving || picking ? null : () => setState(() {
                        if (start) { availableFrom = null; } else { availableUntil = null; }
                        error = null;
                      }),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 3),
            _formLabel('Material settings'),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Required'),
              value: isRequired,
              onChanged: saving || picking
                  ? null
                  : (value) => setState(() => isRequired = value),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Counts toward progress'),
              value: countsTowardProgress,
              onChanged: saving || picking
                  ? null
                  : (value) =>
                  setState(() => countsTowardProgress = value),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
          ],
        ),
      ),
      actions: [
        AdminOutlineButton(
          label: 'Cancel',
          onPressed:
          saving || picking ? null : () => Navigator.of(context).pop(),
        ),
        GradientButton(
          label: 'Save material',
          loading: saving,
          onPressed: saving || picking || waiting ? null : save,
        ),
      ],
    ),
  );
}

IconData _icon(String type) => switch (type.toUpperCase()) {
  'VIDEO' => Icons.videocam_outlined,
  'PDF' => Icons.picture_as_pdf_outlined,
  'DOCUMENT' => Icons.description_outlined,
  'LINK' => Icons.link_rounded,
  _ => Icons.insert_drive_file_outlined,
};

String _date(DateTime? value) {
  if (value == null) return 'Not set';

  final local = value.toLocal();

  String two(int number) => number.toString().padLeft(2, '0');

  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}




