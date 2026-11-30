import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/admin_ui.dart';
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Fee account created for ${created.studentName}')),
    );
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
    final textTheme = Theme.of(context).textTheme;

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
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 22),
                  children: [
                    _FeesHero(onRefresh: refresh, onCreate: _create),
                    const SizedBox(height: 14),
                    // 2x2 / Responsive KPI grid matching screenshot
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final columns = width >= 1000 ? 4 : 2;
                        const gap = 9.0;
                        final cardWidth =
                            (width - gap * (columns - 1)) / columns;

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

                    const SizedBox(height: 11),

                    // Filter chips ("All", "Unpaid", "Partially paid", "Paid")
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final entry in const [
                            ['All', null],
                            ['Unpaid', FeeAccountStatus.unpaid],
                            ['Partially paid', FeeAccountStatus.partiallyPaid],
                            ['Paid', FeeAccountStatus.paid],
                          ]) ...[
                            if (entry[0] != 'All') const SizedBox(width: 8),
                            _FeeFilterPill(
                              label: entry[0]!,
                              selected: statusFilter == entry[1],
                              onTap: () => _setStatus(entry[1]),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Search bar matching screenshot
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFDDEFE7)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: Color(0xFF6F9184),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: searchController,
                              onChanged: (value) =>
                                  setState(() => search = value),
                              decoration: const InputDecoration(
                                hintText:
                                'Search fee account, student name, receipt...',
                                hintStyle: TextStyle(
                                  color: Color(0xFF6F9184),
                                  fontSize: 13,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding:
                                EdgeInsets.symmetric(vertical: 11),
                              ),
                            ),
                          ),
                          if (search.isNotEmpty)
                            IconButton(
                              onPressed: () {
                                searchController.clear();
                                setState(() => search = '');
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Color(0xFF6F9184),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    if (state != null)
                      state
                    else if (rows.isEmpty)
                      _EmptyFeeAccountsCard(
                        isFiltered: statusFilter != null,
                        filterLabel: statusFilter == null
                            ? ''
                            : FeeAccountStatus.label(statusFilter!).toLowerCase(),
                        onPrimaryAction: statusFilter == null
                            ? _create
                            : () => _setStatus(null),
                      )
                    else if (visibleRows.isEmpty)
                        AdminStateMessage(
                          icon: Icons.search_off_rounded,
                          title: 'No matching fee accounts',
                          message: 'Try a different student name, admission ID, or course.',
                          actionLabel: 'Clear search',
                          onAction: () {
                            searchController.clear();
                            setState(() => search = '');
                          },
                        )
                      else ...[
                          for (final account in visibleRows) ...[
                            _FeeAccountCard(
                              account: account,
                              onTap: () async {
                                await context.push('/fees/${account.enrollmentUuid}');
                                if (mounted) refresh();
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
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


class _FeesHero extends StatelessWidget {
  const _FeesHero({required this.onRefresh, required this.onCreate});

  final VoidCallback onRefresh;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 560;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)],
          stops: [0, 0.55, 1],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(
          color: const Color(0xFF009E87).withValues(alpha: 0.17),
          blurRadius: 22, offset: const Offset(0, 9),
        )],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -58, top: -70,
            child: Container(
              width: 190, height: 190,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: -20, bottom: -70,
            child: Container(
              width: 150, height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10), width: 23,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(narrow ? 15 : 21),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.account_balance_wallet_outlined,
                          size: 15, color: Colors.white),
                      SizedBox(width: 7),
                      Flexible(child: Text('ACADEMY FINANCE',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white,
                              fontWeight: FontWeight.w700, fontSize: 11,
                              letterSpacing: 0.5))),
                    ]),
                  )),
                  const Spacer(),
                  IconButton.filled(
                    onPressed: onRefresh,
                    tooltip: 'Refresh fee accounts',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ]),
                const SizedBox(height: 13),
                Text('Fees & Payments', style: TextStyle(
                    fontSize: narrow ? 22 : 27, fontWeight: FontWeight.w800,
                    letterSpacing: -0.6, color: Colors.white)),
                const SizedBox(height: 8),
                Text('Manage fee accounts, collections and installments in one place.',
                    style: TextStyle(fontSize: 13, height: 1.45,
                        color: Colors.white.withValues(alpha: 0.88))),
                const SizedBox(height: 13),
                FilledButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text('Create Fee Account'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF007D69),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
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
    // Keep number, title and status aligned across every statistics card.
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
      final compact = constraints.maxWidth < 165;
      final inset = compact ? 10.0 : 14.0;

      return Container(
        height: 142, width: double.infinity, clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFDDEFE7)),
          boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: 0.06),
              blurRadius: 15, offset: const Offset(0, 4))],
        ),
        child: Column(children: [
          Expanded(child: Padding(
            padding: EdgeInsets.fromLTRB(inset, 10, inset, 7),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(height: 35, child: Row(children: [
                Expanded(child: Align(alignment: Alignment.centerLeft,
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                    child: Text(value, maxLines: 1, style: TextStyle(
                      fontSize: compact ? 24 : 30, fontWeight: FontWeight.w800,
                      letterSpacing: -0.6, height: 1, color: accent,
                    )),
                  ),
                )),
                const SizedBox(width: 5),
                Container(width: compact ? 31 : 37, height: compact ? 31 : 37,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, size: compact ? 18 : 21, color: accent)),
              ])),
              const SizedBox(height: 6),
              SizedBox(height: 31, child: Align(alignment: Alignment.topLeft,
                child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: compact ? 11.5 : 13, height: 1.18,
                        fontWeight: FontWeight.w800, color: const Color(0xFF173D36))),
              )),
              const SizedBox(height: 5),
              Expanded(child: Container(
                width: double.infinity, alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  Container(width: 6, height: 6,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(caption, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: compact ? 10 : 11, height: 1.15,
                          fontWeight: FontWeight.w600, color: const Color(0xFF173D36)))),
                ]),
              )),
            ]),
          )),
          Container(height: 4, color: accent),
        ]),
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color:
              selected ? const Color(0xFF009E87) : const Color(0xFFDDEFE7),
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
        border: Border.all(color: const Color(0xFFDDEFE7)),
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFDDEFE7)),
            boxShadow: [BoxShadow(
              color: const Color(0xFF007D69).withValues(alpha: 0.055),
              blurRadius: 14, offset: const Offset(0, 5),
            )],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFF009E87),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              account.studentName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF173D36),
                              ),
                            ),
                            if (account.admissionNumber.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDDF8EB),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  account.admissionNumber,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF009E87),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          course,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF58786F),
                            fontWeight: FontWeight.w600,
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
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5FCF8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.payments_outlined,
                          size: 14,
                          color: Color(0xFF059669),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Paid ${formatInr(account.paidAmount)} of ${formatInr(account.netPayable)}',
                          softWrap: true,
                          style: textTheme.labelMedium?.copyWith(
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
                            'Balance ${formatInr(account.balanceAmount)}',
                            softWrap: true,
                            style: textTheme.labelMedium?.copyWith(
                              color: const Color(0xFF58786F),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    if (account.dueDate != null && !account.isPaid)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            account.isOverdue
                                ? Icons.event_busy_outlined
                                : Icons.event_outlined,
                            size: 14,
                            color: account.isOverdue
                                ? const Color(0xFFE11D48)
                                : const Color(0xFF58786F),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            account.isOverdue
                                ? 'Overdue since ${formatDate(account.dueDate!)}'
                                : 'Due ${formatDate(account.dueDate!)}',
                            style: textTheme.labelMedium?.copyWith(
                              color: account.isOverdue
                                  ? const Color(0xFFE11D48)
                                  : const Color(0xFF58786F),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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
