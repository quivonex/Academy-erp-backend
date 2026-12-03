import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../data/student.dart';
import '../data/student_repository.dart';

class StudentsDirectoryScreen extends ConsumerStatefulWidget {
  const StudentsDirectoryScreen({super.key});

  @override
  ConsumerState<StudentsDirectoryScreen> createState() =>
      _StudentsDirectoryScreenState();
}

class _StudentsDirectoryScreenState
    extends ConsumerState<StudentsDirectoryScreen> {
  final searchController = TextEditingController();
  late Future<StudentPage> result;
  String search = '';
  String statusFilter = 'ALL'; // ALL | ACTIVE | INACTIVE
  int page = 1;
  bool creating = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    result = ref
        .read(studentRepositoryProvider)
        .list(search: search, page: page);
  }

  void goToPage(int next) {
    setState(() {
      page = next;
      reload();
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreate() async {
    if (creating) return;
    final repository = ref.read(studentRepositoryProvider);
    setState(() => creating = true);
    try {
      final created = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _CreateStudentDialog(repository),
      );
      if (!mounted || created != true) return;
      setState(() {
        searchController.clear();
        search = '';
        statusFilter = 'ALL';
        page = 1;
        reload();
      });
      AppToast.success('Student created successfully.');
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  void applySearch() {
    setState(() {
      search = searchController.text.trim();
      page = 1;
      reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    const background = _StudentsStyle.background;
    return ColoredBox(
      color: background,
      child: FutureBuilder<StudentPage>(
        future: result,
        builder: (context, snapshot) {
          final state = adminFutureState(
            snapshot,
            noun: 'Students',
            onRetry: () => setState(reload),
          );
          final data = snapshot.connectionState == ConnectionState.done &&
              !snapshot.hasError
              ? snapshot.data
              : null;
          final onPage = data?.results ?? const <Student>[];
          final activeHere = onPage.where((s) => s.isActive).length;
          final inactiveHere = onPage.length - activeHere;
          final totalPages = data == null || data.count == 0
              ? 1
              : ((data.count - 1) ~/ 20) + 1;
          final visibleStudents = switch (statusFilter) {
            'ACTIVE' => onPage.where((s) => s.isActive).toList(),
            'INACTIVE' => onPage.where((s) => !s.isActive).toList(),
            _ => onPage,
          };
          final pct = data == null || onPage.isEmpty
              ? null
              : '${(activeHere * 100 / onPage.length).round()}%';

          return RefreshIndicator(
            color: _StudentsStyle.teal,
            onRefresh: () async {
              setState(reload);
              try {
                await result;
              } catch (_) {
// The FutureBuilder displays request errors.
              }
            },
            child: LayoutBuilder(
              builder: (context, outer) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                    MediaQuery.sizeOf(context).width < 600 ? 12 : 16,
                    12,
                    MediaQuery.sizeOf(context).width < 600 ? 12 : 16,
                    22),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // New Hero Card matching Course screen style
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  _StudentsStyle.darkTeal,
                                  _StudentsStyle.teal,
                                  _StudentsStyle.aqua,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: _StudentsStyle.teal
                                      .withValues(alpha: 0.17),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                )
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Students',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            'Manage your student directory',
                                            style: TextStyle(
                                                color: Color(0xFFE2FAF8),
                                                fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => setState(reload),
                                      tooltip: 'Refresh',
                                      icon: const Icon(
                                          Icons.refresh_rounded,
                                          color: Colors.white),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 11, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.15),
                                        borderRadius:
                                        BorderRadius.circular(999),
                                        border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.20)),
                                      ),
                                      child: Text(
                                        '${data != null ? activeHere.toString() : '…'} active',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12),
                                      ),
                                    ),
                                    const Spacer(),
                                    FilledButton.icon(
                                      onPressed: creating ? null : _openCreate,
                                      icon: const Icon(Icons.add_rounded,
                                          size: 17),
                                      label: const Text('Add Student'),
                                      style: FilledButton.styleFrom(
                                        foregroundColor:
                                        _StudentsStyle.darkTeal,
                                        backgroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 11),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(12)),
                                        textStyle: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          // KPI Grid
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final columns = width < 1000 ? 2 : 4;
                              const gap = 10.0;
                              final cardWidth =
                                  (width - gap * (columns - 1)) / columns - 0.1;

                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  SizedBox(
                                    width: cardWidth,
                                    child: _StudentStatCard(
                                      label: search.isEmpty
                                          ? 'Total Students'
                                          : 'Matching',
                                      value: data == null
                                          ? '…'
                                          : '${data.count}',
                                      caption: search.isEmpty
                                          ? 'All registered'
                                          : 'Search results',
                                      icon: Icons.groups_rounded,
                                      accent: _StudentsStyle.teal,
                                      tint: _StudentsStyle.mint,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _StudentStatCard(
                                      label: 'Active on Page',
                                      value:
                                      data == null ? '…' : '$activeHere',
                                      caption: pct == null
                                          ? 'Currently active'
                                          : '$pct of this page',
                                      icon: Icons.verified_user_rounded,
                                      accent: _StudentsStyle.green,
                                      tint: _StudentsStyle.greenTint,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _StudentStatCard(
                                      label: 'Inactive on Page',
                                      value:
                                      data == null ? '…' : '$inactiveHere',
                                      caption: 'Needs attention',
                                      icon: Icons.person_off_rounded,
                                      accent: _StudentsStyle.coral,
                                      tint: _StudentsStyle.coralTint,
                                    ),
                                  ),
                                  SizedBox(
                                    width: cardWidth,
                                    child: _StudentStatCard(
                                      label: 'Current Page',
                                      value: '$page',
                                      caption: 'Of $totalPages pages',
                                      icon: Icons.layers_outlined,
                                      accent: _StudentsStyle.aqua,
                                      tint: _StudentsStyle.mint,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),

                          const SizedBox(height: 12),

                          // Search bar
                          _SearchBarCard(
                            controller: searchController,
                            onSearch: applySearch,
                            onClear: () {
                              searchController.clear();
                              applySearch();
                            },
                          ),

                          const SizedBox(height: 14),

                          // Filter pills
                          if (data != null) ...[
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _FilterPill(
                                    label: 'All (${onPage.length})',
                                    selected: statusFilter == 'ALL',
                                    onTap: () => setState(
                                            () => statusFilter = 'ALL'),
                                  ),
                                  const SizedBox(width: 8),
                                  _FilterPill(
                                    label: 'Active ($activeHere)',
                                    selected: statusFilter == 'ACTIVE',
                                    onTap: () => setState(
                                            () => statusFilter = 'ACTIVE'),
                                  ),
                                  const SizedBox(width: 8),
                                  _FilterPill(
                                    label: 'Inactive ($inactiveHere)',
                                    selected: statusFilter == 'INACTIVE',
                                    onTap: () => setState(
                                            () => statusFilter = 'INACTIVE'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],

                          if (state != null)
                            state
                          else if (visibleStudents.isEmpty)
                            AdminStateMessage(
                              icon: Icons.person_search_rounded,
                              title: 'No students found',
                              message: search.isEmpty
                                  ? 'Add your first student to get started.'
                                  : 'Try a different search or filter.',
                            )
                          else ...[
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final twoColumns =
                                      constraints.maxWidth >= 850;
                                  if (!twoColumns) {
                                    return Column(
                                      children: [
                                        for (final student in visibleStudents)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 12),
                                            child: _StudentDirectoryCard(
                                              student: student,
                                              onTap: () async {
                                                await context.push(
                                                    '/students/${student.uuid}');
                                                if (mounted) setState(reload);
                                              },
                                            ),
                                          ),
                                      ],
                                    );
                                  }
                                  return Wrap(
                                    spacing: 14,
                                    runSpacing: 14,
                                    children: [
                                      for (final student in visibleStudents)
                                        SizedBox(
                                          width:
                                          (constraints.maxWidth - 14) / 2,
                                          child: _StudentDirectoryCard(
                                            student: student,
                                            onTap: () async {
                                              await context.push(
                                                  '/students/${student.uuid}');
                                              if (mounted) setState(reload);
                                            },
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              AdminPager(
                                page: page,
                                pageSize: 20,
                                total: data!.count,
                                noun: 'students',
                                onPage: goToPage,
                              ),
                            ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StudentsStyle {
  static const navy = Color(0xFF173D36);
  static const teal = Color(0xFF009E87);
  static const darkTeal = Color(0xFF007D69);
  static const aqua = Color(0xFF25C4A4);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const white = Colors.white;
  static const muted = Color(0xFF58786F);
  static const border = Color(0xFFCFEADF);
  static const green = Color(0xFF0A8C6B);
  static const greenTint = Color(0xFFE7F9EE);
  static const coral = Color(0xFFE15B5B);
  static const coralTint = Color(0xFFFFE8E8);
}

// Changed to match the compact height of the course stat cards
class _StudentStatCard extends StatelessWidget {
  const _StudentStatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.accent,
    required this.tint,
  });

  final String label, value, caption;
  final IconData icon;
  final Color accent, tint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 170;

        return Container(
          height: 145,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: _StudentsStyle.border),
            boxShadow: [
              BoxShadow(
                color: _StudentsStyle.darkTeal.withValues(alpha: 0.07),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 10 : 15,
                    10,
                    compact ? 10 : 15,
                    8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 40,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: compact ? 27 : 31,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                  letterSpacing: -0.8,
                                  color: accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              width: compact ? 36 : 40,
                              height: compact ? 36 : 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tint,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                icon,
                                color: accent,
                                size: compact ? 20 : 23,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      SizedBox(
                        height: 36,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _StudentsStyle.navy,
                              fontSize: compact ? 13 : 14,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        constraints: const BoxConstraints(
                          minHeight: 29,
                        ),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                caption,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: compact ? 10 : 11,
                                  height: 1.15,
                                  color: _StudentsStyle.navy,
                                  fontWeight: FontWeight.w600,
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
              Container(
                height: 5,
                color: accent,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SearchBarCard extends StatelessWidget {
  const _SearchBarCard({
    required this.controller,
    required this.onSearch,
    required this.onClear,
  });
  final TextEditingController controller;
  final VoidCallback onSearch, onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _StudentsStyle.border),
        boxShadow: [
          BoxShadow(
              color: _StudentsStyle.teal.withValues(alpha: .04),
              blurRadius: 12,
              offset: const Offset(0, 3))
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded,
              color: _StudentsStyle.teal, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
              style: const TextStyle(fontSize: 13, color: _StudentsStyle.navy),
              decoration: const InputDecoration(
                hintText: 'Search student, admission, email...',
                hintStyle: TextStyle(color: _StudentsStyle.muted, fontSize: 12),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
              onPressed: onClear,
              tooltip: 'Clear search',
              constraints:
              const BoxConstraints(minWidth: 30, minHeight: 30),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.close_rounded,
                  color: _StudentsStyle.muted, size: 17),
            ),
          ),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: onSearch,
            style: FilledButton.styleFrom(
              backgroundColor: _StudentsStyle.teal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              minimumSize: const Size(0, 38),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11)),
              textStyle:
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? _StudentsStyle.teal : Colors.white,
    borderRadius: BorderRadius.circular(999),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: selected
                  ? _StudentsStyle.teal
                  : _StudentsStyle.border),
        ),
        child: Text(
          label,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color:
              selected ? Colors.white : _StudentsStyle.muted),
        ),
      ),
    ),
  );
}

class _StudentDirectoryCard extends StatelessWidget {
  const _StudentDirectoryCard({required this.student, required this.onTap});
  final Student student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name =
    student.fullName.isEmpty ? student.admissionNumber : student.fullName;
    final initials = adminInitials(name);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFF5FCF8)]),
            border: Border.all(color: _StudentsStyle.border),
            boxShadow: [
              BoxShadow(
                  color: _StudentsStyle.teal.withValues(alpha: .05),
                  blurRadius: 15,
                  offset: const Offset(0, 5))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _StudentsStyle.darkTeal,
                        _StudentsStyle.teal
                      ]),
                      borderRadius: BorderRadius.all(Radius.circular(13)),
                    ),
                    child: Text(
                      initials,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14,
                              color: _StudentsStyle.navy,
                              fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: _StudentsStyle.mint,
                              borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            student.admissionNumber,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _StudentsStyle.darkTeal),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: student.isActive
                          ? _StudentsStyle.greenTint
                          : _StudentsStyle.coralTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: student.isActive
                                  ? _StudentsStyle.green
                                  : _StudentsStyle.coral)),
                      const SizedBox(width: 4),
                      Text(
                        student.isActive ? 'Active' : 'Inactive',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: student.isActive
                                ? _StudentsStyle.green
                                : _StudentsStyle.coral),
                      ),
                    ]),
                  ),
                ],
              ),
              if (student.email.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(children: [
                  const Icon(Icons.mail_outline_rounded,
                      size: 14, color: _StudentsStyle.muted),
                  const SizedBox(width: 5),
                  Expanded(
                      child: Text(student.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11,
                              color: _StudentsStyle.muted))),
                ]),
              ],
              const SizedBox(height: 12),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                    color: _StudentsStyle.background,
                    borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Expanded(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (student.phone.isNotEmpty)
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.call_outlined,
                                  size: 14, color: _StudentsStyle.teal),
                              const SizedBox(width: 4),
                              Flexible(
                                  child: Text(student.phone,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: _StudentsStyle.navy,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700))),
                            ]),
                          if ((student.joinedDate ?? '').isNotEmpty)
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.calendar_today_outlined,
                                  size: 13, color: _StudentsStyle.muted),
                              const SizedBox(width: 4),
                              Flexible(
                                  child: Text(student.joinedDate!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: _StudentsStyle.muted,
                                          fontSize: 11))),
                            ]),
                        ],
                      )),
                  const SizedBox(width: 8),
                  Container(
                      width: 29,
                      height: 29,
                      decoration: BoxDecoration(
                          color: _StudentsStyle.mint,
                          borderRadius: BorderRadius.circular(9)),
                      child: const Icon(Icons.chevron_right_rounded,
                          size: 19, color: _StudentsStyle.darkTeal)),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateStudentDialog extends StatefulWidget {
  const _CreateStudentDialog(this.repository);
  final StudentRepository repository;

  @override
  State<_CreateStudentDialog> createState() => _CreateStudentDialogState();
}

class _CreateStudentDialogState extends State<_CreateStudentDialog> {
  final key = GlobalKey<FormState>();
  final admission = TextEditingController();
  final first = TextEditingController();
  final last = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  DateTime? dateOfBirth;
  DateTime? joinedDate;
  String gender = '';

  Future<void> pickDate({required bool birth}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (birth ? dateOfBirth : joinedDate) ?? now,
      firstDate: DateTime(1900),
      lastDate: birth ? now : DateTime(2100, 12, 31),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (birth) {
        dateOfBirth = picked;
      } else {
        joinedDate = picked;
      }
    });
  }

  String? apiDate(DateTime? date) {
    if (date == null) return null;
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Widget dateField(String label, {required bool birth}) {
    final date = birth ? dateOfBirth : joinedDate;
    return FieldLabel(
      label: label,
      child: InputDecorator(
        decoration: adminFieldDecoration(context),
        child: Row(children: [
          Expanded(
            child: TextButton(
              onPressed: saving ? null : () => pickDate(birth: birth),
              child: Text(date == null
                  ? (birth ? 'Select date' : 'Default: today')
                  : MaterialLocalizations.of(context).formatMediumDate(date)),
            ),
          ),
          if (date != null)
            IconButton(
              tooltip: 'Clear date',
              onPressed: saving
                  ? null
                  : () => setState(() {
                if (birth) {
                  dateOfBirth = null;
                } else {
                  joinedDate = null;
                }
              }),
              icon: const Icon(Icons.close_rounded),
            ),
        ]),
      ),
    );
  }

  bool saving = false;
  String? error;

  @override
  void dispose() {
    admission.dispose();
    first.dispose();
    last.dispose();
    email.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    if (!(key.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.repository.create(
        admissionNumber: admission.text,
        firstName: first.text,
        lastName: last.text,
        email: email.text,
        phone: phone.text,
        gender: gender,
        address: address.text,
        dateOfBirth: apiDate(dateOfBirth),
        joinedDate: apiDate(joinedDate),
      );
      if (!mounted) return;
      setState(() => saving = false);
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not create student. Please try again.');
      }
    } finally {
      if (mounted && saving) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AdminFormDialog(
      icon: Icons.person_add_alt_1_rounded,
      title: 'Add Student',
      subtitle: 'Create a student record for your academy.',
      onClose: saving ? null : () => Navigator.of(context).pop(),
      body: Form(
        key: key,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel(
              label: 'Admission Number',
              required: true,
              child: TextFormField(
                controller: admission,
                enabled: !saving,
                maxLength: 50,
                textInputAction: TextInputAction.next,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Enter Admission Number',
                  icon: Icons.badge_outlined,
                ),
                validator: requiredField,
              ),
            ),
            const SizedBox(height: 16),
            FormRow(
              left: FieldLabel(
                label: 'First Name',
                required: true,
                child: TextFormField(
                  controller: first,
                  enabled: !saving,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'First Name',
                    icon: Icons.person_outline_rounded,
                  ),
                  validator: requiredField,
                ),
              ),
              right: FieldLabel(
                label: 'Last Name',
                child: TextFormField(
                  controller: last,
                  enabled: !saving,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'Optional',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FieldLabel(
              label: 'Email',
              child: TextFormField(
                controller: email,
                enabled: !saving,
                maxLength: 254,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Optional',
                  icon: Icons.mail_outline_rounded,
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return null;
                  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                      .hasMatch(text)
                      ? null
                      : 'Enter a valid email';
                },
              ),
            ),
            const SizedBox(height: 16),
            FieldLabel(
              label: 'Phone',
              child: TextFormField(
                controller: phone,
                enabled: !saving,
                maxLength: 20,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Optional',
                  icon: Icons.call_outlined,
                ),
                onFieldSubmitted: (_) =>
                    FocusScope.of(context).nextFocus(),
              ),
            ),
            const SizedBox(height: 16),
            FieldLabel(
              label: 'Gender',
              child: DropdownButtonFormField<String>(
                value: gender,
                isExpanded: true,
                decoration: adminFieldDecoration(context),
                items: const [
                  DropdownMenuItem(value: '', child: Text('Not specified')),
                  DropdownMenuItem(value: 'MALE', child: Text('Male')),
                  DropdownMenuItem(value: 'FEMALE', child: Text('Female')),
                  DropdownMenuItem(value: 'OTHER', child: Text('Other')),
                ],
                onChanged: saving
                    ? null
                    : (value) => setState(() => gender = value ?? ''),
              ),
            ),
            const SizedBox(height: 16),
            FormRow(
              left: dateField('Date of Birth', birth: true),
              right: dateField('Joined Date', birth: false),
            ),
            const SizedBox(height: 16),
            FieldLabel(
              label: 'Address',
              child: TextFormField(
                controller: address,
                enabled: !saving,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Optional',
                  icon: Icons.location_on_outlined,
                ),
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
        TextButton(
          onPressed: saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        GradientButton(
          label: 'Save Student',
          icon: Icons.check_rounded,
          loading: saving,
          onPressed: saving ? null : save,
        ),
      ],
    ),
  );
}

String? requiredField(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;