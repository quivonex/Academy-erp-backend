import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/admin_ui.dart';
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
  static const subtle = Color(0xFF78978D);
}


class TeachersListScreen extends ConsumerStatefulWidget {
  const TeachersListScreen({
    super.key,
  });

  @override
  ConsumerState<TeachersListScreen> createState() =>
      _TeachersListScreenState();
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Teacher created successfully.')),
      );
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
    final textTheme = Theme.of(context).textTheme;

    return Container(
      color: const Color(0xFFF0FAF5),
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
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [_TeachersTheme.deep, _TeachersTheme.teal, _TeachersTheme.aqua],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(
                            color: _TeachersTheme.teal.withValues(alpha: 0.14),
                            blurRadius: 18,
                            offset: const Offset(0, 7),
                          )],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.co_present_rounded, color: Colors.white, size: 27),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Teachers', style: textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800, color: Colors.white,
                                    letterSpacing: -0.4,
                                  )),
                                  const SizedBox(height: 3),
                                  const Text('Faculty management', style: TextStyle(
                                    color: Color(0xFFE0FAF7), fontSize: 11,
                                  )),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Refresh',
                              onPressed: refresh,
                              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                            ),
                            const SizedBox(width: 3),
                            FilledButton.icon(
                              onPressed: creating ? null : _openCreate,
                              icon: const Icon(Icons.person_add_alt_1_rounded, size: 15),
                              label: const Text('Add'),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: _TeachersTheme.deep,
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

// 2x2 / Responsive KPI grid matching screenshot
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final columns = width < 600
                            ? 2
                            : width < 1000
                            ? 2
                            : 4;
                        const gap = 12.0;
                        final cardWidth =
                            (width - gap * (columns - 1)) / columns;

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
                                iconBg: const Color(0xFFDDF8EB),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _TeacherStatCard(
                                label: 'Specializations',
                                value: data == null ? '…' : '$subjects',
                                caption: 'On this page',
                                icon: Icons.menu_book_outlined,
                                iconColor: const Color(0xFF009E87),
                                iconBg: const Color(0xFFDDF8EB),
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
                                iconColor: const Color(0xFF009E87),
                                iconBg: const Color(0xFFE4F9F7),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),

// Search bar with blue "Search" button matching screenshot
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


// Status filter pills (ALL | ACTIVE | INACTIVE)
                    SizedBox(
                      width: double.infinity,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _StatusPill(
                            label: 'ALL',
                            selected: activeFilter == null,
                            onTap: () => _setFilter(null),
                          ),
                          const SizedBox(width: 10),
                          _StatusPill(
                            label: 'ACTIVE',
                            selected: activeFilter == true,
                            onTap: () => _setFilter(true),
                          ),
                          const SizedBox(width: 10),
                          _StatusPill(
                            label: 'INACTIVE',
                            selected: activeFilter == false,
                            onTap: () => _setFilter(false),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

// Department filter - Center aligned
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: constraints.maxWidth,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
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
                        );
                      },
                    ),

                    const SizedBox(height: 12),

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
                            final columns = constraints.maxWidth >= 1000 ? 4 : 2;
                            const gap = 10.0;
                            final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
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
                                        await context.push('/teachers/${teacher.uuid}');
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

                    const SizedBox(height: 12),

// Bottom Scheduling Tip card matching screenshot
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
// Keep the existing API values, labels, and responsive grid unchanged.
// Give each metric its own accent while retaining the Rolex Academy theme.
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
        final compact = constraints.maxWidth < 165;
        return Container(
          constraints: const BoxConstraints(minHeight: 137),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: _TeachersTheme.border),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 9 : 12,
                  11,
                  compact ? 9 : 12,
                  15,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                                    color: accent,
                                    fontSize: compact ? 23 : 29,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1,
                                    height: 1.12,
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
                        const SizedBox(width: 6),
                        Container(
                          width: compact ? 30 : 36,
                          height: compact ? 30 : 36,
                          decoration: BoxDecoration(
                            color: tint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            icon,
                            color: accent,
                            size: compact ? 17 : 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 12 : 14,
                        fontWeight: FontWeight.w800,
                        color: _TeachersTheme.navy,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: showLiveDot
                                  ? const Color(0xFF059669)
                                  : accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: _TeachersTheme.navy,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accent.withValues(alpha: 0.72), accent],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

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
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCFEADF)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: Color(0xFF78978D),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
              decoration: const InputDecoration(
                hintText: 'Search by name, employee ID or phone…',
                hintStyle: TextStyle(color: Color(0xFF78978D), fontSize: 14),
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
                color: Color(0xFF78978D),
              ),
              visualDensity: VisualDensity.compact,
            ),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: onSearch,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF009E87),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Search',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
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
      color: selected ? const Color(0xFF009E87) : const Color(0xFFDDF8EB),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: selected ? Colors.white : const Color(0xFF58786F),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ),
    );
  }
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
      color: selected ? const Color(0xFFDDF8EB) : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color:
              selected ? const Color(0xFFBCE9E6) : const Color(0xFFCFEADF),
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
                    color: Color(0xFF009E87),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected
                      ? const Color(0xFF009E87)
                      : const Color(0xFF58786F),
                  fontWeight:
                  selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
        border: Border.all(color: const Color(0xFFCFEADF)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFDDF8EB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 36,
                  color: Color(0xFF009E87),
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: const Color(0xFF009E87),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.search_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'No teachers found',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF173D36),
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              'Try another search or status filter, or onboard your first teacher to assign courses and timetables.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: const Color(0xFF58786F),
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
                backgroundColor: const Color(0xFF009E87),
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
              foregroundColor: const Color(0xFF58786F),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCFEADF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFDDF8EB),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              size: 17,
              color: Color(0xFF009E87),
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
                    color: const Color(0xFF173D36),
                  ),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    text: 'Assign teachers to courses in the ',
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF58786F),
                      height: 1.4,
                    ),
                    children: const [
                      TextSpan(
                        text: 'Courses',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF58786F),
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

class _TeacherDirectoryCard extends StatelessWidget {
  const _TeacherDirectoryCard({required this.teacher, required this.onTap});
  final Teacher teacher;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = teacher.fullName.trim().isEmpty ? teacher.employeeId : teacher.fullName;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          constraints: const BoxConstraints(minHeight: 175),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: _TeachersTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 34, height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _TeachersTheme.mint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(adminInitials(name), style: const TextStyle(
                    color: _TeachersTheme.teal,
                    fontWeight: FontWeight.w800, fontSize: 12,
                  )),
                ),
                const Spacer(),
                Icon(teacher.isActive ? Icons.check_circle_rounded : Icons.pause_circle_outline_rounded,
                    color: teacher.isActive ? _TeachersTheme.teal : _TeachersTheme.muted, size: 18),
              ]),
              const SizedBox(height: 8),
              Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _TeachersTheme.navy, fontSize: 13,
                      fontWeight: FontWeight.w800, height: 1.2)),
              const SizedBox(height: 4),
              Text(teacher.employeeId, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _TeachersTheme.teal, fontSize: 11,
                      fontWeight: FontWeight.w700)),
              if (teacher.specialization.trim().isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(teacher.specialization, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _TeachersTheme.muted, fontSize: 11)),
              ],
              const SizedBox(height: 7),
              Row(children: [
                const Icon(Icons.workspace_premium_outlined, size: 13, color: _TeachersTheme.teal),
                const SizedBox(width: 4),
                Expanded(child: Text('${teacher.experienceYears} yrs', maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _TeachersTheme.navy, fontSize: 11))),
                const Icon(Icons.chevron_right_rounded, size: 17, color: _TeachersTheme.teal),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateTeacherDialog extends StatefulWidget {
  const _CreateTeacherDialog(
      this.repository,
      );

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
