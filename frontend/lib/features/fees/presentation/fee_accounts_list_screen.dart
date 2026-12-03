import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/status_pill.dart';
import '../data/fee_models.dart';
import '../data/fee_repository.dart';
import 'fee_dialogs.dart';

PillTone feeStatusTone(String status) => switch (status.toUpperCase()) {
  FeeAccountStatus.paid => PillTone.success,
  FeeAccountStatus.partiallyPaid => PillTone.warning,
  FeeAccountStatus.unpaid => PillTone.danger,
  _ => PillTone.neutral,
};

class FeeAccountsListScreen extends ConsumerStatefulWidget {
  const FeeAccountsListScreen({super.key});

  @override
  ConsumerState<FeeAccountsListScreen> createState() =>
      _FeeAccountsListScreenState();
}

class _FeeAccountsListScreenState extends ConsumerState<FeeAccountsListScreen> {
  final searchController = TextEditingController();
  late Future<Paged<FeeAccount>> result;

  int page = 1;
  String? statusFilter;
  String search = '';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    result = ref.read(feeRepositoryProvider).feeAccounts(
      page: page,
      status: statusFilter,
    );
  }

  void refresh() => setState(_reload);

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _setStatus(String? value) {
    setState(() {
      statusFilter = value;
      page = 1;
      _reload();
    });
  }

  void _changePage(int value) {
    setState(() {
      page = value;
      _reload();
    });
  }

  Future<void> _create() async {
    final created = await showDialog<FeeAccount>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CreateFeeAccountDialog(),
    );
    if (created == null || !mounted) return;

    AppToast.success('Fee account created for ${created.studentName}');
    await context.push('/fees/${created.enrollmentUuid}');
    if (mounted) refresh();
  }

  bool _matchesSearch(FeeAccount account, String query) {
    if (query.isEmpty) return true;
    return account.studentName.toLowerCase().contains(query) ||
        account.admissionNumber.toLowerCase().contains(query) ||
        account.courseName.toLowerCase().contains(query) ||
        account.courseCode.toLowerCase().contains(query) ||
        account.enrollmentUuid.toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF0FAF5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: FutureBuilder<Paged<FeeAccount>>(
              future: result,
              builder: (context, snapshot) {
                final state = adminFutureState(
                  snapshot,
                  noun: 'fee accounts',
                  onRetry: refresh,
                );
                final data = snapshot.data;
                final rows = data?.results ?? const <FeeAccount>[];

                final outstanding =
                rows.fold<double>(0, (sum, a) => sum + a.balanceAmount);
                final collected =
                rows.fold<double>(0, (sum, a) => sum + a.paidAmount);
                final overdue = rows.where((a) => a.isOverdue).length;

                final query = search.trim().toLowerCase();
                final visibleRows =
                rows.where((a) => _matchesSearch(a, query)).toList();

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
                              Color(0xFF007D69),
                              Color(0xFF009E87),
                              Color(0xFF25C4A4),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF009E87)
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
                                        'Fees & Payments',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Manage fee accounts and collections',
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
                                    '${data != null ? data.count.toString() : '…'} total',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12),
                                  ),
                                ),
                                const Spacer(),
                                FilledButton.icon(
                                  onPressed: _create,
                                  icon: const Icon(Icons.add_rounded,
                                      size: 17),
                                  label: const Text('Create Account'),
                                  style: FilledButton.styleFrom(
                                    foregroundColor: const Color(0xFF007D69),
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
                              child: _FeeStatCard(
                                label: 'Fee accounts',
                                value: data == null ? '…' : '${data.count}',
                                caption: 'Total registered',
                                icon: Icons.credit_card_outlined,
                                iconColor: const Color(0xFF009E87),
                                iconBg: const Color(0xFFDDF8EB),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _FeeStatCard(
                                label: 'Collected',
                                value: data == null ? '…' : formatInr(collected),
                                valueColor: const Color(0xFF059669),
                                caption: 'On this page',
                                icon: Icons.payments_outlined,
                                iconColor: const Color(0xFF059669),
                                iconBg: const Color(0xFFECFDF5),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _FeeStatCard(
                                label: 'Outstanding',
                                value:
                                data == null ? '…' : formatInr(outstanding),
                                valueColor: const Color(0xFFD97706),
                                caption: 'On this page',
                                icon: Icons.description_outlined,
                                iconColor: const Color(0xFFD97706),
                                iconBg: const Color(0xFFFFFBEB),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _FeeStatCard(
                                label: 'Overdue',
                                value: data == null ? '…' : '$overdue',
                                valueColor: const Color(0xFFE11D48),
                                caption: 'On this page',
                                icon: Icons.calendar_today_outlined,
                                iconColor: const Color(0xFFE11D48),
                                iconBg: const Color(0xFFFFF1F2),
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    // 3. SEARCH BAR
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFFCFEADF)),
                        boxShadow: [
                          BoxShadow(
                              color: const Color(0xFF009E87).withValues(alpha: .04),
                              blurRadius: 12,
                              offset: const Offset(0, 3))
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded, size: 20, color: Color(0xFF009E87)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: searchController,
                              onChanged: (value) => setState(() => search = value),
                              style: const TextStyle(fontSize: 13, color: Color(0xFF173D36)),
                              decoration: const InputDecoration(
                                hintText: 'Search fee account, student name, receipt...',
                                hintStyle: TextStyle(color: Color(0xFF58786F), fontSize: 12),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                          if (search.isNotEmpty)
                            IconButton(
                              onPressed: () {
                                searchController.clear();
                                setState(() => search = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 17, color: Color(0xFF58786F)),
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                              padding: EdgeInsets.zero,
                            ),
                          const SizedBox(width: 4),
                          FilledButton(
                            onPressed: () {},
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF009E87),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                            ),
                            child: const Text('Search', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 4. FILTER PILLS
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FeeFilterPill(
                            label: 'All',
                            selected: statusFilter == null,
                            onTap: () => _setStatus(null),
                          ),
                          const SizedBox(width: 8),
                          _FeeFilterPill(
                            label: 'Unpaid',
                            selected: statusFilter == FeeAccountStatus.unpaid,
                            onTap: () => _setStatus(FeeAccountStatus.unpaid),
                          ),
                          const SizedBox(width: 8),
                          _FeeFilterPill(
                            label: 'Partially paid',
                            selected: statusFilter == FeeAccountStatus.partiallyPaid,
                            onTap: () => _setStatus(FeeAccountStatus.partiallyPaid),
                          ),
                          const SizedBox(width: 8),
                          _FeeFilterPill(
                            label: 'Paid',
                            selected: statusFilter == FeeAccountStatus.paid,
                            onTap: () => _setStatus(FeeAccountStatus.paid),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 5. LIST
                    if (state != null)
                      state
                    else if (visibleRows.isEmpty)
                      _EmptyFeeAccountsCard(
                        isFiltered: statusFilter != null,
                        filterLabel: statusFilter == null
                            ? ''
                            : FeeAccountStatus.label(statusFilter!).toLowerCase(),
                        onPrimaryAction: statusFilter == null
                            ? _create
                            : () => _setStatus(null),
                      )
                    else ...[
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth < 700 ? 1 : 2;
                            const gap = 12.0;
                            final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                            return Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                for (final account in visibleRows)
                                  SizedBox(
                                    width: width,
                                    child: _FeeAccountCard(
                                      account: account,
                                      onTap: () async {
                                        await context.push('/fees/${account.enrollmentUuid}');
                                        if (mounted) refresh();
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
                          pageSize: FeeRepository.pageSize,
                          total: data!.count,
                          noun: 'fee accounts',
                          onPage: _changePage,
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

class _FeeStatCard extends StatelessWidget {
  const _FeeStatCard({
    required this.label, required this.value, required this.caption,
    required this.icon, required this.iconColor, required this.iconBg,
    this.valueColor = const Color(0xFF173D36),
  });

  final String label, value, caption;
  final IconData icon;
  final Color iconColor, iconBg;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final key = label.toLowerCase();
    Color accent = const Color(0xFF009E87);
    Color tint = const Color(0xFFDDF8EB);
    if (key.startsWith('collected')) {
      accent = const Color(0xFF059669);
      tint = const Color(0xFFDCFCE7);
    }
    if (key.startsWith('outstanding')) {
      accent = const Color(0xFFD97706);
      tint = const Color(0xFFFFF3DB);
    }
    if (key.startsWith('overdue')) {
      accent = const Color(0xFFE11D48);
      tint = const Color(0xFFFFE4EC);
    }

    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 170;

      return Container(
        height: 145,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFFCFEADF)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF007D69).withValues(alpha: 0.07),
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
                            color: const Color(0xFF173D36),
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
                                color: const Color(0xFF173D36),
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
    });
  }
}

class _FeeFilterPill extends StatelessWidget {
  const _FeeFilterPill({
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
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? const Color(0xFF009E87) : const Color(0xFFCFEADF),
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
                style: TextStyle(
                  fontSize: 11,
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

class _EmptyFeeAccountsCard extends StatelessWidget {
  const _EmptyFeeAccountsCard({
    required this.isFiltered,
    required this.filterLabel,
    required this.onPrimaryAction,
  });

  final bool isFiltered;
  final String filterLabel;
  final VoidCallback onPrimaryAction;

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
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFDDF8EB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.payments_outlined,
              size: 26,
              color: Color(0xFF009E87),
            ),
          ),
          const SizedBox(height: 11),
          Text(
            isFiltered ? 'No $filterLabel fee accounts' : 'No fee accounts yet',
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
              isFiltered
                  ? 'Choose another filter to see other fee accounts.'
                  : 'Create a fee account for an enrollment to start recording payments, installment plans, and generate GST receipts.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: const Color(0xFF58786F),
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onPrimaryAction,
              icon: Icon(
                isFiltered ? Icons.filter_list_off_rounded : Icons.add_rounded,
                size: 18,
              ),
              label: Text(isFiltered ? 'Show all' : 'Create fee account'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF009E87),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeeAccountCard extends StatelessWidget {
  const _FeeAccountCard({required this.account, required this.onTap});

  final FeeAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final course = account.courseCode.isEmpty
        ? account.courseName
        : '${account.courseName} (${account.courseCode})';
    final initials = adminInitials(account.studentName);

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
            border: Border.all(color: const Color(0xFFCFEADF)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF007D69).withValues(alpha: 0.055),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TOP SECTION
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF009E87),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.studentName,
                          maxLines: 2,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            height: 1.3,
                            color: const Color(0xFF173D36),
                          ),
                        ),
                        if (account.admissionNumber.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDDF8EB),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              account.admissionNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF007D69),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2FBF6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            course,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF58786F),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (account.isOverdue)
                    const StatusPill(
                      label: 'OVERDUE',
                      tone: PillTone.danger,
                      compact: true,
                    )
                  else
                    StatusPill(
                      label: FeeAccountStatus.label(account.status).toUpperCase(),
                      tone: feeStatusTone(account.status),
                      compact: true,
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // BOTTOM INFORMATION STRIP
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF8EB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 7,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.payments_outlined,
                                size: 14,
                                color: Color(0xFF58786F),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Paid ${formatInr(account.paidAmount)}',
                                style: textTheme.labelMedium?.copyWith(
                                  fontSize: 11,
                                  color: const Color(0xFF173D36),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          if (!account.isPaid)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  size: 14,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Bal ${formatInr(account.balanceAmount)}',
                                  style: textTheme.labelMedium?.copyWith(
                                    fontSize: 11,
                                    color: const Color(0xFF173D36),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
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