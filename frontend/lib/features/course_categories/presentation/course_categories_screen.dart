import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';

import '../data/course_category.dart';
import '../data/course_category_repository.dart';

class CourseCategoriesScreen extends ConsumerStatefulWidget {
  const CourseCategoriesScreen({
    super.key,
  });

  @override
  ConsumerState<CourseCategoriesScreen> createState() =>
      _CourseCategoriesScreenState();
}

class _CourseCategoriesScreenState
    extends ConsumerState<CourseCategoriesScreen> {
  final searchController = TextEditingController();

  late Future<AdminCourseCategoryPage> result;

  String search = '';
  int page = 1;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    result = ref
        .read(
      courseCategoryRepositoryProvider,
    )
        .list(
      search: search,
      page: page,
    );
  }

  void refresh() {
    setState(reload);
  }

  void applySearch() {
    setState(() {
      search = searchController.text.trim();

      page = 1;

      reload();
    });
  }

  Future<void> openForm([AdminCourseCategory? category]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final changed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _CategoryFormDialog(category: category),
      );
      if (!mounted || changed != true) return;
      setState(() {
        if (category == null) {
          searchController.clear();
          search = '';
          page = 1;
        }
        reload();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(category == null
            ? 'Category created successfully.'
            : 'Category updated successfully.')),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> toggleStatus(AdminCourseCategory category) async {
    if (busy) return;
    final repository = ref.read(courseCategoryRepositoryProvider);
    setState(() => busy = true);
    try {
      final updated = await repository.update(
        uuid: category.uuid,
        isActive: !category.isActive,
      );
      if (!mounted) return;
      refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(updated.isActive
            ? 'Category activated successfully.'
            : 'Category deactivated successfully.')),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(
              'Could not update category status. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _goToPage(int value) {
    setState(() {
      page = value;
      reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)]), borderRadius: BorderRadius.circular(19),
          boxShadow: [BoxShadow(color: const Color(0xFF009E87).withValues(alpha: .14), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 480;
          final heading = Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.category_outlined, color: Colors.white, size: 25)),
            const SizedBox(width: 11),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('CURRICULUM MANAGEMENT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1, color: Color(0xFFE2FFF5))),
              SizedBox(height: 4),
              Text('Course Categories', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white)),
              SizedBox(height: 3),
              Text('Organise courses into discoverable categories', style: TextStyle(fontSize: 12.5, color: Color(0xFFECFFF9))),
            ])),
          ]);
          final actions = Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: busy ? null : refresh, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded, color: Colors.white)),
            const SizedBox(width: 6),
            Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: TextButton.icon(
              onPressed: busy ? null : () => openForm(), icon: const Icon(Icons.add_rounded, color: Color(0xFF007D69), size: 19),
              label: const Text('Add Category', style: TextStyle(color: Color(0xFF007D69), fontWeight: FontWeight.w800)),
            )),
          ]);
          if (compact) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [heading, const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: actions)]);
          return Row(children: [Expanded(child: heading), const SizedBox(width: 16), actions]);
        }),
      ),
      if (busy) ...[const SizedBox(height: 8), const LinearProgressIndicator(color: Color(0xFF009E87))],
      const SizedBox(height: 12),
      Expanded(child: FutureBuilder<AdminCourseCategoryPage>(
        future: result,
        builder: (context, snapshot) {
          final state = adminFutureState(snapshot, noun: 'categories', onRetry: refresh);
          final data = snapshot.connectionState == ConnectionState.done && !snapshot.hasError ? snapshot.data : null;
          final rows = data?.results ?? const <AdminCourseCategory>[];
          final active = rows.where((c) => c.isActive).length;
          return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
            LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900 ? 3 : constraints.maxWidth >= 430 ? 2 : 1;
              const gap = 10.0;
              final itemWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(spacing: gap, runSpacing: gap, children: [
                SizedBox(width: itemWidth, child: _CategoryStatCard(value: data == null ? '…' : '${data.count}', label: search.isEmpty ? 'Total Categories' : 'Matching Categories', caption: 'Category overview', icon: Icons.category_outlined, color: const Color(0xFF009E87), tint: const Color(0xFFDDF8EB))),
                SizedBox(width: itemWidth, child: _CategoryStatCard(value: data == null ? '…' : '$active', label: 'Active Categories', caption: 'On this page', icon: Icons.verified_outlined, color: const Color(0xFF059669), tint: const Color(0xFFDCFCE7))),
                SizedBox(width: itemWidth, child: _CategoryStatCard(value: data == null ? '…' : '${rows.length - active}', label: 'Inactive Categories', caption: 'On this page', icon: Icons.visibility_off_outlined, color: const Color(0xFF9867B2), tint: const Color(0xFFF6EEFA))),
              ]);
            }),
            const SizedBox(height: 14),
            AdminToolbar(controller: searchController, hint: 'Search categories by name…', onSearch: applySearch),
            const SizedBox(height: 14),
            if (state != null) state
            else if (rows.isEmpty)
              AdminStateMessage(
                icon: Icons.category_outlined, title: 'No course categories found',
                message: search.isEmpty ? 'Create a category to organise your courses.' : 'Try a different search.',
                actionLabel: search.isEmpty ? 'Add category' : null,
                onAction: search.isEmpty && !busy ? () => openForm() : null,
              )
            else ...[
                for (final category in rows)
                  AdminListRow(
                    title: category.name,
                    icon: Icons.category_outlined,
                    subtitle: category.description.isEmpty ? 'No description' : category.description,
                    trailing: [
                      ActiveBadge(active: category.isActive),
                      PopupMenuButton<String>(
                        enabled: !busy, tooltip: 'Actions', icon: const Icon(Icons.more_vert_rounded),
                        onSelected: (value) {
                          if (value == 'edit') openForm(category);
                          if (value == 'status') toggleStatus(category);
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: Icon(Icons.edit_outlined, color: Color(0xFF009E87)), title: Text('Edit'), contentPadding: EdgeInsets.zero)),
                          PopupMenuItem(value: 'status', child: ListTile(dense: true, leading: Icon(category.isActive ? Icons.visibility_off_outlined : Icons.check_circle_outline, color: const Color(0xFF009E87)), title: Text(category.isActive ? 'Deactivate' : 'Activate'), contentPadding: EdgeInsets.zero)),
                        ],
                      ),
                    ],
                    onTap: busy ? null : () => openForm(category),
                  ),
                AdminPager(page: page, pageSize: 20, total: data!.count, noun: 'categories', onPage: _goToPage),
              ],
          ]);
        },
      )),
    ]);
  }

}

class _CategoryStatCard extends StatelessWidget {
  const _CategoryStatCard({
    required this.value,
    required this.label,
    required this.caption,
    required this.icon,
    required this.color,
    required this.tint,
  });

  final String value, label, caption;
  final IconData icon;
  final Color color, tint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 190;
      return Container(
        height: compact ? 130 : 136,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color.lerp(Colors.white, tint, 0.32)!],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFCFEADF)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF007D69).withValues(alpha: 0.045),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: EdgeInsets.all(compact ? 10 : 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: compact ? 26 : 30,
                          fontWeight: FontWeight.w800,
                          color: color,
                        )),
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  width: compact ? 34 : 38,
                  height: compact ? 34 : 38,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: compact ? 19 : 21, color: color),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 12 : 13,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF173D36),
                )),
            const Spacer(),
            Text(caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF58786F),
                  fontWeight: FontWeight.w500,
                )),
          ],
        ),
      );
    },
  );
}

class _CategoryFormDialog extends ConsumerStatefulWidget {
  const _CategoryFormDialog({
    this.category,
  });

  final AdminCourseCategory? category;

  @override
  ConsumerState<_CategoryFormDialog> createState() =>
      _CategoryFormDialogState();
}

class _CategoryFormDialogState extends ConsumerState<_CategoryFormDialog> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();

  final description = TextEditingController();

  bool isActive = true;
  bool saving = false;

  String? error;

  bool get isEdit => widget.category != null;

  @override
  void initState() {
    super.initState();

    final category = widget.category;

    if (category != null) {
      name.text = category.name;

      description.text = category.description;

      isActive = category.isActive;
    }
  }

  Future<void> save() async {
    if (saving) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      error = null;
    });

    try {
      final repository = ref.read(
        courseCategoryRepositoryProvider,
      );

      if (isEdit) {
        await repository.update(
          uuid: widget.category!.uuid,
          name: name.text,
          description: description.text,
          isActive: isActive,
        );
      } else {
        await repository.create(
          name: name.text,
          description: description.text,
          isActive: isActive,
        );
      }

      if (!mounted) return;
      setState(() => saving = false);
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save category. Please try again.');
      }
    } finally {
      if (mounted && saving) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AdminFormDialog(
      icon: Icons.category_outlined,
      title: isEdit ? 'Edit category' : 'Add category',
      subtitle: isEdit ? 'Update category details and visibility.' : 'Create a category to organise courses.',
      onClose: saving ? null : () => Navigator.of(context).pop(),
      body: Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFDDF8EB), borderRadius: BorderRadius.circular(12)), child: const Row(children: [Icon(Icons.info_outline_rounded, color: Color(0xFF009E87), size: 19), SizedBox(width: 8), Expanded(child: Text('Use a clear category name students can recognise.', style: TextStyle(fontSize: 13, color: Color(0xFF007D69))))])),
            const SizedBox(height: 14),
            FieldLabel(
              label: 'Category name',
              required: true,
              child: TextFormField(
                controller: name,
                enabled: !saving,
                maxLength: 150,
                textInputAction: TextInputAction.next,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Enter category name',
                  icon: Icons.category_outlined,
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Category name is required'
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            FieldLabel(
              label: 'Description',
              child: TextFormField(
                controller: description,
                enabled: !saving,
                maxLines: 3,
                keyboardType: TextInputType.multiline,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Optional',
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(color: const Color(0xFFF5FCF8), border: Border.all(color: const Color(0xFFCFEADF)), borderRadius: BorderRadius.circular(13)),
              child: SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                title: const Text('Active category', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF173D36))),
                subtitle: const Text('Visible for course categorisation', style: TextStyle(fontSize: 12.5)),
                activeTrackColor: const Color(0xFF009E87),
                value: isActive,
                onChanged: saving ? null : (value) => setState(() => isActive = value),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 16),
              AdminErrorBanner(message: error!),
            ],
          ],
        ),
      ),
      actions: [
        AdminOutlineButton(label: 'Cancel', onPressed: saving ? null : () => Navigator.of(context).pop()),
        GradientButton(
          label: isEdit ? 'Save changes' : 'Create category',
          icon: Icons.check_rounded,
          loading: saving,
          onPressed: saving ? null : save,
        ),
      ],
    ),
  );
}
