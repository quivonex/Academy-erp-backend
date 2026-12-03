import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../data/teacher.dart';
import '../data/teacher_repository.dart';

// Rolex Academy | Teal · Aqua · Mint design system
class _TeachersTheme {
  static const navy = Color(0xFF173D36);
  static const teal = Color(0xFF009E87);
  static const deep = Color(0xFF007D69);
  static const aqua = Color(0xFF25C4A4);
  static const background = Color(0xFFF0FAF5);
  static const mint = Color(0xFFDDF8EB);
  static const border = Color(0xFFCFEADF);
  static const muted = Color(0xFF58786F);
}

class TeachersListScreen extends ConsumerStatefulWidget {
  const TeachersListScreen({super.key});

  @override
  ConsumerState<TeachersListScreen> createState() => _TeachersListScreenState();
}

class _TeachersListScreenState extends ConsumerState<TeachersListScreen> {
  final searchController = TextEditingController();
  late Future<TeacherPage> result;
  String search = '';
  bool? activeFilter;
  String selectedDepartment = 'ALL';
  int page = 1;
  bool creating = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    result = ref.read(teacherRepositoryProvider).list(
      search: search,
      isActive: activeFilter,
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

  void changePage(int value) {
    setState(() {
      page = value;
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
    final repository = ref.read(teacherRepositoryProvider);
    setState(() => creating = true);
    try {
      final created = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _CreateTeacherDialog(repository),
      );
      if (!mounted || created != true) return;
      setState(() {
        searchController.clear();
        search = '';
        activeFilter = null;
        selectedDepartment = 'ALL';
        page = 1;
        reload();
      });
      AppToast.success('Teacher created successfully.');
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  void _setFilter(bool? value) {
    setState(() {
      activeFilter = value;
      page = 1;
      reload();
    });
  }

  void _resetFilters() {
    setState(() {
      searchController.clear();
      search = '';
      activeFilter = null;
      selectedDepartment = 'ALL';
      page = 1;
      reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _TeachersTheme.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: FutureBuilder<TeacherPage>(
              future: result,
              builder: (context, snapshot) {
                final state = adminFutureState(
                  snapshot,
                  noun: 'teachers',
                  onRetry: refresh,
                );
                final data = snapshot.connectionState == ConnectionState.done &&
                    !snapshot.hasError
                    ? snapshot.data
                    : null;
                final rows = data?.results ?? const <Teacher>[];
                final activeHere = rows.where((t) => t.isActive).length;
                final subjectsSet = rows
                    .map((t) => t.specialization.trim())
                    .where((v) => v.isNotEmpty)
                    .toSet();
                final subjects = subjectsSet.length;
                final avgExp = rows.isEmpty
                    ? 0
                    : (rows.fold<int>(0, (a, t) => a + t.experienceYears) /
                    rows.length)
                    .round();

                final departments = <String>[
                  'ALL',
                  ...subjectsSet.toList()..sort(),
                ];
                final activeDept = departments.contains(selectedDepartment)
                    ? selectedDepartment
                    : 'ALL';

                final filteredRows = activeDept == 'ALL'
                    ? rows
                    : rows
                    .where((t) => t.specialization.trim() == activeDept)
                    .toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 22),
                  children: [
                    // 1. HERO CARD
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _TeachersTheme.deep,
                              _TeachersTheme.teal,
                              _TeachersTheme.aqua,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color:
                              _TeachersTheme.teal.withValues(alpha: 0.17),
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
                                        'Teachers',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Manage your faculty directory',
                                        style: TextStyle(
                                            color: Color(0xFFE2FAF8),
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: refresh,
                                  tooltip: 'Refresh',
                                  icon: const Icon(Icons.refresh_rounded,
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
                                    borderRadius: BorderRadius.circular(999),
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
                                  icon: const Icon(
                                      Icons.person_add_alt_1_rounded,
                                      size: 17),
                                  label: const Text('Add Teacher'),
                                  style: FilledButton.styleFrom(
                                    foregroundColor: _TeachersTheme.deep,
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
                    ),

                    // 2. KPI GRID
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
                              child: _TeacherStatCard(
                                label: search.isEmpty && activeFilter == null
                                    ? 'Total Teachers'
                                    : 'Matching',
                                value: data == null ? '…' : '${data.count}',
                                caption: activeFilter == null
                                    ? 'All Registered'
                                    : activeFilter!
                                    ? 'Active filter'
                                    : 'Inactive filter',
                                icon: Icons.assignment_ind_outlined,
                                iconColor: const Color(0xFF009E87),
                                iconBg: const Color(0xFFDDF8EB),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _TeacherStatCard(
                                label: 'Active On Page',
                                value: data == null ? '…' : '$activeHere',
                                caption: 'Live filter',
                                showLiveDot: true,
                                icon: Icons.verified_user_outlined,
                                iconColor: const Color(0xFF059669),
                                iconBg: const Color(0xFFDCFCE7),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _TeacherStatCard(
                                label: 'Specializations',
                                value: data == null ? '…' : '$subjects',
                                caption: 'On this page',
                                icon: Icons.menu_book_outlined,
                                iconColor: const Color(0xFF9333EA),
                                iconBg: const Color(0xFFF3E8FF),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _TeacherStatCard(
                                label: 'Avg. experience',
                                value: data == null ? '…' : '$avgExp',
                                valueSuffix: 'yrs',
                                caption: 'On This Page',
                                icon: Icons.workspace_premium_outlined,
                                iconColor: const Color(0xFF2563EB),
                                iconBg: const Color(0xFFDBEAFE),
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    // 3. SEARCH BAR
                    _TeacherSearchBar(
                      controller: searchController,
                      onSearch: applySearch,
                      onClear: search.isEmpty && searchController.text.isEmpty
                          ? null
                          : () {
                        searchController.clear();
                        applySearch();
                      },
                    ),
                    const SizedBox(height: 14),

                    // 4. FILTERS
                    if (data != null) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterPill(
                              label: 'ALL',
                              selected: activeFilter == null,
                              onTap: () => _setFilter(null),
                            ),
                            const SizedBox(width: 8),
                            _FilterPill(
                              label: 'ACTIVE',
                              selected: activeFilter == true,
                              onTap: () => _setFilter(true),
                            ),
                            const SizedBox(width: 8),
                            _FilterPill(
                              label: 'INACTIVE',
                              selected: activeFilter == false,
                              onTap: () => _setFilter(false),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final dept in departments) ...[
                              _DepartmentPill(
                                label: dept == 'ALL' ? 'All Departments' : dept,
                                selected: activeDept == dept,
                                onTap: () => setState(
                                      () => selectedDepartment = dept,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 5. LIST
                    if (state != null)
                      state
                    else if (filteredRows.isEmpty)
                      _EmptyTeachersCard(
                        creating: creating,
                        onOnboard: _openCreate,
                        onReset: _resetFilters,
                      )
                    else ...[
                        LayoutBuilder(
                          builder: (context, constraints) {
                            // Mobile var 1, Tablet var 2, Desktop var 4 columns
                            final columns = constraints.maxWidth < 600
                                ? 1
                                : constraints.maxWidth >= 1000
                                    ? 4
                                    : 2;

                            const gap = 10.0;
                            final width =
                                (constraints.maxWidth - gap * (columns - 1)) /
                                    columns;

                            return Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                for (final teacher in filteredRows)
                                  SizedBox(
                                    width: width,
                                    child: _TeacherDirectoryCard(
                                      teacher: teacher,
                                      onTap: () async {
                                        await context
                                            .push('/teachers/${teacher.uuid}');
                                        if (mounted) refresh();
                                      },
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        AdminPager(
                          page: page,
                          pageSize: 20,
                          total: data!.count,
                          noun: 'teachers',
                          onPage: changePage,
                        ),
                      ],

                    const SizedBox(height: 14),

                    // 6. BOTTOM TIP CARD
                    const _SchedulingTipCard(),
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

// ----------------------------------------------------------------------------
// STAT CARD
// ----------------------------------------------------------------------------
class _TeacherStatCard extends StatelessWidget {
  const _TeacherStatCard({
    required this.label,
    required this.value,
    this.valueSuffix,
    required this.caption,
    this.showLiveDot = false,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final String label, value, caption;
  final String? valueSuffix;
  final bool showLiveDot;
  final IconData icon;
  final Color iconColor, iconBg;

  @override
  Widget build(BuildContext context) {
    final Color accent;
    final Color tint;
    if (label == 'Active On Page') {
      accent = const Color(0xFF059669);
      tint = const Color(0xFFDCFCE7);
    } else if (label == 'Specializations') {
      accent = const Color(0xFF9333EA);
      tint = const Color(0xFFF3E8FF);
    } else if (label == 'Avg. experience') {
      accent = const Color(0xFF2563EB);
      tint = const Color(0xFFDBEAFE);
    } else {
      accent = _TeachersTheme.teal;
      tint = _TeachersTheme.mint;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 170;

        return Container(
          height: 145,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: _TeachersTheme.border),
            boxShadow: [
              BoxShadow(
                color: _TeachersTheme.deep.withValues(alpha: 0.07),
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
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Flexible(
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
                                  if (valueSuffix != null) ...[
                                    const SizedBox(width: 3),
                                    Text(
                                      valueSuffix!,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ],
                                ],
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
                              color: _TeachersTheme.navy,
                              fontSize: compact ? 13 : 14,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        constraints: const BoxConstraints(minHeight: 29),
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
                                color:
                                showLiveDot ? const Color(0xFF059669) : accent,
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
                                  color: _TeachersTheme.navy,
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

// ----------------------------------------------------------------------------
// SEARCH BAR & FILTERS
// ----------------------------------------------------------------------------
class _TeacherSearchBar extends StatelessWidget {
  const _TeacherSearchBar({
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
      padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _TeachersTheme.border),
        boxShadow: [
          BoxShadow(
              color: _TeachersTheme.teal.withValues(alpha: .04),
              blurRadius: 12,
              offset: const Offset(0, 3))
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: _TeachersTheme.teal,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
              style: const TextStyle(fontSize: 13, color: _TeachersTheme.navy),
              decoration: const InputDecoration(
                hintText: 'Search by name, employee ID or phone…',
                hintStyle: TextStyle(color: _TeachersTheme.muted, fontSize: 12),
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
                size: 17,
                color: _TeachersTheme.muted,
              ),
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              padding: EdgeInsets.zero,
            ),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: onSearch,
            style: FilledButton.styleFrom(
              backgroundColor: _TeachersTheme.teal,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: const Text(
              'Search',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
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
    color: selected ? _TeachersTheme.teal : Colors.white,
    borderRadius: BorderRadius.circular(999),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: selected ? _TeachersTheme.teal : _TeachersTheme.border),
        ),
        child: Text(
          label,
          style: TextStyle(
              fontSize: 11,
              color: selected ? Colors.white : _TeachersTheme.navy,
              fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
}

class _DepartmentPill extends StatelessWidget {
  const _DepartmentPill({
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
      color: selected ? _TeachersTheme.teal : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? _TeachersTheme.teal : _TeachersTheme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? Colors.white : _TeachersTheme.navy,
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

// ----------------------------------------------------------------------------
// TEACHER CARD (UPDATED TO MATCH COURSE CARD)
// ----------------------------------------------------------------------------
class _TeacherDirectoryCard extends StatelessWidget {
  const _TeacherDirectoryCard({required this.teacher, required this.onTap});
  final Teacher teacher;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = teacher.fullName.trim().isEmpty
        ? teacher.employeeId
        : teacher.fullName;
    final avatarText = adminInitials(name);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10), // Compact padding
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _TeachersTheme.border),
            boxShadow: [
              BoxShadow(
                color: _TeachersTheme.deep.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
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
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _TeachersTheme.teal,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      avatarText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            height: 1.2,
                            color: _TeachersTheme.navy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          teacher.employeeId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _TeachersTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: teacher.isActive
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFF2FBF6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: teacher.isActive
                            ? const Color(0xFF16A34A)
                            : _TeachersTheme.muted,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: _TeachersTheme.mint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.workspace_premium_outlined,
                      size: 14,
                      color: _TeachersTheme.deep,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${teacher.experienceYears} yrs exp',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _TeachersTheme.deep,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: Color(0xFF7C999B),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
// EMPTY STATE & TIP CARD
// ----------------------------------------------------------------------------
class _EmptyTeachersCard extends StatelessWidget {
  const _EmptyTeachersCard({
    required this.creating,
    required this.onOnboard,
    required this.onReset,
  });

  final bool creating;
  final VoidCallback onOnboard;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _TeachersTheme.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: _TeachersTheme.mint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              size: 36,
              color: _TeachersTheme.teal,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No teachers found',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: _TeachersTheme.navy,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              'Try another search or status filter, or onboard your first teacher to assign courses and timetables.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: _TeachersTheme.muted,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: creating ? null : onOnboard,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: const Text('Onboard New Faculty'),
              style: FilledButton.styleFrom(
                backgroundColor: _TeachersTheme.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          TextButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Reset active filters'),
            style: TextButton.styleFrom(
              foregroundColor: _TeachersTheme.muted,
              textStyle: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SchedulingTipCard extends StatelessWidget {
  const _SchedulingTipCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2FBF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _TeachersTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _TeachersTheme.mint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              size: 18,
              color: _TeachersTheme.teal,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Scheduling Tip',
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: _TeachersTheme.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    text: 'Assign teachers to courses in the ',
                    style: textTheme.bodySmall?.copyWith(
                      color: _TeachersTheme.muted,
                      height: 1.4,
                    ),
                    children: const [
                      TextSpan(
                        text: 'Courses',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _TeachersTheme.muted,
                        ),
                      ),
                      TextSpan(
                        text:
                        ' tab to automate attendance sheets and timetable synchronization.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------------------
// DIALOGS
// ----------------------------------------------------------------------------
class _CreateTeacherDialog extends StatefulWidget {
  const _CreateTeacherDialog(this.repository);
  final TeacherRepository repository;

  @override
  State<_CreateTeacherDialog> createState() => _CreateTeacherDialogState();
}

class _CreateTeacherDialogState extends State<_CreateTeacherDialog> {
  final formKey = GlobalKey<FormState>();
  final employeeId = TextEditingController();
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final qualification = TextEditingController();
  final specialization = TextEditingController();
  final experience = TextEditingController(text: '0');
  final address = TextEditingController();

  String gender = '';
  DateTime? joinedDate;

  String? get joinedDateValue => joinedDate == null
      ? null
      : '${joinedDate!.year.toString().padLeft(4, '0')}-'
      '${joinedDate!.month.toString().padLeft(2, '0')}-'
      '${joinedDate!.day.toString().padLeft(2, '0')}';

  Future<void> pickJoinedDate() async {
    if (saving) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: joinedDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );
    if (mounted && picked != null) setState(() => joinedDate = picked);
  }

  bool saving = false;
  String? error;

  @override
  void dispose() {
    employeeId.dispose();
    firstName.dispose();
    lastName.dispose();
    email.dispose();
    phone.dispose();
    qualification.dispose();
    specialization.dispose();
    experience.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final years = int.parse(experience.text.trim());
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.repository.create(
        employeeId: employeeId.text,
        firstName: firstName.text,
        lastName: lastName.text,
        email: email.text,
        phone: phone.text,
        gender: gender,
        joinedDate: joinedDateValue,
        qualification: qualification.text,
        specialization: specialization.text,
        experienceYears: years,
        address: address.text,
      );
      if (!mounted) return;
      setState(() => saving = false);
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not create teacher. Please try again.');
      }
    } finally {
      if (mounted && saving) setState(() => saving = false);
    }
  }

  Widget field({
    required String label,
    required TextEditingController controller,
    bool mandatory = false,
    int? maxLength,
    int maxLines = 1,
    TextInputType? keyboardType,
    FormFieldValidator<String>? validator,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    return FieldLabel(
      label: label,
      required: mandatory,
      child: TextFormField(
        controller: controller,
        enabled: !saving,
        maxLength: maxLength,
        maxLines: maxLines,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autocorrect: keyboardType != TextInputType.emailAddress,
        decoration: adminFieldDecoration(
          context,
          hint: mandatory ? 'Enter ${label.toLowerCase()}' : 'Optional',
        ),
        validator: validator ?? (mandatory ? requiredField : null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AdminFormDialog(
      icon: Icons.person_add_alt_1_rounded,
      title: 'Add Teacher',
      subtitle: 'Create a teacher record for your academy.',
      onClose: saving ? null : () => Navigator.of(context).pop(),
      body: Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            field(
              label: 'Employee ID',
              controller: employeeId,
              mandatory: true,
              maxLength: 50,
            ),
            const SizedBox(height: 12),
            FormRow(
              left: field(
                label: 'First name',
                controller: firstName,
                mandatory: true,
                maxLength: 100,
              ),
              right: field(
                label: 'Last name',
                controller: lastName,
                maxLength: 100,
              ),
            ),
            const SizedBox(height: 12),
            field(
              label: 'Email',
              controller: email,
              maxLength: 254,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return null;
                return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                    .hasMatch(text)
                    ? null
                    : 'Enter a valid email';
              },
            ),
            const SizedBox(height: 12),
            field(
              label: 'Phone',
              controller: phone,
              maxLength: 20,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 12),
            FieldLabel(
              label: 'Joined Date',
              child: InputDecorator(
                decoration: adminFieldDecoration(context),
                child: Row(children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: saving ? null : pickJoinedDate,
                      icon: const Icon(Icons.calendar_today_outlined,
                          size: 18),
                      label: Text(joinedDate == null
                          ? 'Select date (optional)'
                          : MaterialLocalizations.of(context)
                          .formatMediumDate(joinedDate!)),
                    ),
                  ),
                  if (joinedDate != null)
                    IconButton(
                      tooltip: 'Clear date',
                      onPressed: saving
                          ? null
                          : () => setState(() => joinedDate = null),
                      icon: const Icon(Icons.close_rounded),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            field(
              label: 'Qualification',
              controller: qualification,
              maxLength: 255,
            ),
            const SizedBox(height: 12),
            field(
              label: 'Specialization',
              controller: specialization,
              maxLength: 255,
            ),
            const SizedBox(height: 12),
            field(
              label: 'Experience years',
              controller: experience,
              mandatory: true,
              keyboardType: TextInputType.number,
              validator: (value) {
                final years = int.tryParse((value ?? '').trim());
                return years == null || years < 0
                    ? 'Enter a whole number, 0 or greater'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            field(
              label: 'Address',
              controller: address,
              maxLines: 3,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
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
          label: 'Save Teacher',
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