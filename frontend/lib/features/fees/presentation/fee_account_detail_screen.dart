import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/app_toast.dart';
import '../../enrollments/data/enrollment.dart';
import '../../enrollments/data/enrollment_repository.dart';
import '../data/fee_models.dart';
import '../data/fee_repository.dart';

class FeeAccountDetailScreen extends ConsumerStatefulWidget {
  const FeeAccountDetailScreen({
    super.key,
    required this.enrollmentUuid,
  });

  final String enrollmentUuid;

  @override
  ConsumerState<FeeAccountDetailScreen> createState() =>
      _FeeAccountDetailScreenState();
}

class _FeeAccountDetailScreenState
    extends ConsumerState<FeeAccountDetailScreen> {
  late Future<FeeAccount?> accountFuture;
  Future<Paged<Installment>>? paymentsFuture;

  FeeAccount? account;
  int page = 1;
  int revision = 0;
  bool busy = false;
  bool changed = false;
  String? error;

  FeeRepository get repo => ref.read(feeRepositoryProvider);

  bool current(int ticket) => mounted && ticket == revision;

  @override
  void initState() {
    super.initState();
    loadAccount();
  }

  @override
  void didUpdateWidget(
      covariant FeeAccountDetailScreen oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.enrollmentUuid != widget.enrollmentUuid) {
      revision++;
      busy = changed = false;
      error = null;
      page = 1;
      account = null;
      paymentsFuture = null;
      loadAccount();
    }
  }

  void loadAccount() {
    final ticket = revision;

    accountFuture = repo
        .feeAccountForEnrollment(widget.enrollmentUuid)
        .then((value) {
      if (current(ticket)) {
        account = value;
        paymentsFuture = value == null
            ? null
            : repo.installments(
          feeAccountUuid: value.uuid,
          page: page,
        );
      }

      return value;
    });
  }

  void refresh() {
    if (busy) return;

    setState(() {
      revision++;
      page = 1;
      error = null;
      account = null;
      paymentsFuture = null;
      loadAccount();
    });
  }

  void loadPayments(int next) {
    if (busy || account == null || next < 1) return;

    setState(() {
      page = next;
      paymentsFuture = repo.installments(
        feeAccountUuid: account!.uuid,
        page: page,
      );
    });
  }

  void applyAccount(
      FeeAccount value, {
        bool resetPayments = false,
      }) {
    account = value;
    accountFuture = Future.value(value);

    if (resetPayments) {
      page = 1;
      paymentsFuture = repo.installments(
        feeAccountUuid: value.uuid,
        page: page,
      );
    }
  }

  Future<void> openAction(
      _FeeAction action, [
        Installment? installment,
      ]) async {
    if (busy) return;

    if (action == _FeeAction.voidPayment &&
        (installment == null ||
            installment.status.toUpperCase() !=
                InstallmentStatus.recorded)) {
      return;
    }

    final ticket = revision;
    final enrollmentUuid = widget.enrollmentUuid;

    setState(() {
      busy = true;
      error = null;
    });

    try {
      final latest =
      await repo.feeAccountForEnrollment(enrollmentUuid);

      if (!current(ticket)) return;

      if (latest != null) {
        setState(() => applyAccount(latest));
      }

      if (action == _FeeAction.create && latest != null) {
        setState(() {
          applyAccount(latest, resetPayments: true);
        });

        AppToast.warning(
          'This enrollment already has a fee account.',
        );
        return;
      }

      if (action != _FeeAction.create && latest == null) {
        setState(() {
          account = null;
          accountFuture = Future.value(null);
          paymentsFuture = null;
        });
        return;
      }

      if (action == _FeeAction.record &&
          (latest!.isPaid || latest.balanceAmount <= 0)) {
        AppToast.info('This fee account is fully paid.');
        return;
      }

      final result = await showDialog<_FeeResult>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _FeeActionDialog(
          action: action,
          enrollmentUuid: enrollmentUuid,
          account: latest,
          installment: installment,
        ),
      );

      if (!current(ticket) || result == null) return;

      setState(() {
        applyAccount(result.account, resetPayments: true);
        changed = true;
      });

      final message = switch (action) {
        _FeeAction.create => 'Fee account created.',
        _FeeAction.record => 'Payment recorded successfully.',
        _FeeAction.voidPayment => 'Payment voided. Balance updated.',
      };

      AppToast.success(message);
    } on ApiException catch (e) {
      if (current(ticket)) {
        setState(() => error = e.message);
      }
    } catch (_) {
      if (current(ticket)) {
        setState(() {
          error = 'Could not open the fee action. Please retry.';
        });
      }
    } finally {
      if (current(ticket)) {
        setState(() => busy = false);
      }
    }
  }

  void back() {
    if (busy) return;

    if (context.canPop()) {
      context.pop(changed);
    } else {
      context.go('/fees');
    }
  }

  Widget _heroCard(FeeAccount a) {
    final name = a.studentName.trim().isEmpty
        ? (a.admissionNumber.isEmpty ? 'Fee Account' : a.admissionNumber)
        : a.studentName;

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _FeeUi.deep,
            _FeeUi.primary,
            _FeeUi.aqua,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _FeeUi.primary.withValues(alpha: 0.18),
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
                color: Colors.white.withValues(alpha: 0.08),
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
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'FEE ACCOUNT',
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
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      onTap: busy ? null : refresh,
                      borderRadius: BorderRadius.circular(9),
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
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.32),
                      ),
                    ),
                    child: Text(
                      adminInitials(name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _FeeHeroPill(
                              label: FeeAccountStatus.label(a.status),
                            ),
                            if (a.isOverdue)
                              const _FeeHeroPill(label: 'Overdue'),
                            if (a.admissionNumber.isNotEmpty)
                              _FeeHeroPill(label: a.admissionNumber),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    size: 14,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      a.courseCode.isEmpty
                          ? a.courseName
                          : '${a.courseName} (${a.courseCode})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBar(FeeAccount a) {
    final canRecord = !busy && !a.isPaid && a.balanceAmount > 0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final halfWidth = (constraints.maxWidth - 10) / 2;

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (a.studentUuid.isNotEmpty)
              SizedBox(
                width: narrow ? halfWidth : null,
                child: AdminOutlineButton(
                  label: 'Student profile',
                  icon: Icons.person_outline,
                  onPressed: busy
                      ? null
                      : () => context.push('/students/${a.studentUuid}'),
                ),
              ),
            SizedBox(
              width: narrow ? (a.studentUuid.isNotEmpty ? halfWidth : constraints.maxWidth) : null,
              child: GradientButton(
                label: a.isPaid ? 'Fully paid' : 'Record payment',
                icon: Icons.payments_outlined,
                onPressed:
                canRecord ? () => openAction(_FeeAction.record) : null,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget summary(FeeAccount a) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _FeeUi.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Balance due',
                      style: TextStyle(
                        color: _FeeUi.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatInr(a.balanceAmount),
                      style: const TextStyle(
                        color: _FeeUi.deep,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _FeeUi.mint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${(a.paidFraction * 100).clamp(0, 100).toStringAsFixed(0)}% paid',
                  style: const TextStyle(
                    color: _FeeUi.deep,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: a.paidFraction,
              minHeight: 7,
              color: _FeeUi.primary,
              backgroundColor: _FeeUi.mint,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: _FeeUi.border),
          const SizedBox(height: 4),
          _FeeInlineRow(label: 'Total fee', value: formatInr(a.totalAmount)),
          _FeeInlineRow(label: 'Discount', value: formatInr(a.discountAmount)),
          _FeeInlineRow(label: 'Net payable', value: formatInr(a.netPayable)),
          _FeeInlineRow(label: 'Paid amount', value: formatInr(a.paidAmount)),
          _FeeInlineRow(
            label: 'Due date',
            value: a.dueDate == null ? 'Not set' : formatDate(a.dueDate!),
          ),
          if (a.notes.trim().isNotEmpty)
            _FeeInlineRow(label: 'Notes', value: a.notes),
          if ((a.createdByName ?? '').isNotEmpty)
            _FeeInlineRow(label: 'Created by', value: a.createdByName!),
          if (a.createdAt != null)
            _FeeInlineRow(
              label: 'Created on',
              value: formatDate(a.createdAt!.toLocal()),
              isLast: true,
            ),
        ],
      ),
    );
  }

  Widget paymentRow(Installment i) {
    final canVoid = i.status.toUpperCase() == InstallmentStatus.recorded;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _FeeUi.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatInr(i.amount),
                      style: const TextStyle(
                        color: _FeeUi.navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SoftBadge(label: i.status),
                  ],
                ),
              ),
              if (canVoid)
                AdminOutlineButton(
                  label: 'Void',
                  icon: Icons.block,
                  danger: true,
                  onPressed: busy
                      ? null
                      : () => openAction(
                    _FeeAction.voidPayment,
                    i,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: _FeeUi.border),
          const SizedBox(height: 4),
          _FeeInlineRow(
            label: 'Method',
            value: PaymentMethod.label(i.paymentMethod),
          ),
          if (i.paymentDate != null)
            _FeeInlineRow(
              label: 'Payment date',
              value: formatDate(i.paymentDate!),
            ),
          if (i.transactionReference.isNotEmpty)
            _FeeInlineRow(
              label: 'Reference',
              value: i.transactionReference,
            ),
          if ((i.recordedByName ?? '').isNotEmpty)
            _FeeInlineRow(
              label: 'Recorded by',
              value: i.recordedByName!,
            ),
          if (i.notes.isNotEmpty)
            _FeeInlineRow(label: 'Notes', value: i.notes),
          if (i.isVoided) ...[
            _FeeInlineRow(
              label: 'Void reason',
              value: i.voidReason ?? '—',
            ),
            if ((i.voidedByName ?? '').isNotEmpty)
              _FeeInlineRow(
                label: 'Voided by',
                value: i.voidedByName!,
              ),
            if (i.voidedAt != null)
              _FeeInlineRow(
                label: 'Voided on',
                value: formatDate(i.voidedAt!.toLocal()),
                isLast: true,
              ),
          ],
        ],
      ),
    );
  }

  Widget paymentHistory() {
    return FutureBuilder<Paged<Installment>>(
      future: paymentsFuture,
      builder: (context, snapshot) {
        final state = adminFutureState(
          snapshot,
          noun: 'payments',
          onRetry: () => loadPayments(page),
        );

        if (state != null) return state;

        final data = snapshot.data;

        if (data == null) {
          return const Text('Payment history unavailable.');
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.results.isEmpty)
              AdminStateMessage(
                icon: Icons.receipt_long_outlined,
                title: data.count == 0
                    ? 'No payments recorded'
                    : 'No payments on this page',
                message: data.count == 0
                    ? 'Record a payment when the student pays.'
                    : 'Go to a previous page or refresh.',
              ),
            for (final installment in data.results) ...[
              paymentRow(installment),
              const SizedBox(height: 9),
            ],
            IgnorePointer(
              ignoring: busy,
              child: AdminPager(
                page: page,
                pageSize: FeeRepository.pageSize,
                total: data.count,
                noun: 'payments',
                onPage: loadPayments,
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !busy,
      child: Container(
        color: _FeeUi.background,
        child: FutureBuilder<FeeAccount?>(
          future: accountFuture,
          builder: (context, snapshot) {
            final state = adminFutureState(
              snapshot,
              noun: 'fee account',
              onRetry: refresh,
            );

            final a = snapshot.data;

            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (busy)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: LinearProgressIndicator(
                              color: _FeeUi.primary,
                              backgroundColor: _FeeUi.mint,
                            ),
                          ),
                        if (error != null) ...[
                          AdminErrorBanner(message: error!),
                          const SizedBox(height: 10),
                        ],
                        if (state != null)
                          state
                        else if (a == null)
                          AdminStateMessage(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'No fee account for this enrollment',
                            message:
                            'Set the course fee before recording payments.',
                            actionLabel: busy ? null : 'Create fee account',
                            onAction: busy
                                ? null
                                : () => openAction(_FeeAction.create),
                          )
                        else ...[
                            _heroCard(a),
                            const SizedBox(height: 12),
                            _actionBar(a),
                            const SizedBox(height: 12),
                            summary(a),
                            const SizedBox(height: 16),
                            const Text(
                              'Payment history',
                              style: TextStyle(
                                color: _FeeUi.navy,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 9),
                            paymentHistory(),
                          ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FeeUi {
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

class _FeeHeroPill extends StatelessWidget {
  const _FeeHeroPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _FeeInlineRow extends StatelessWidget {
  const _FeeInlineRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final displayValue = value.trim().isEmpty ? '—' : value.trim();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: _FeeUi.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                color: _FeeUi.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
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
                color: _FeeUi.navy,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _FeeAction { create, record, voidPayment }

class _FeeResult {
  const _FeeResult(this.account);
  final FeeAccount account;
}

int? _paise(
    String? value, {
      bool blankIsZero = false,
    }) {
  final text = value?.trim() ?? '';

  if (text.isEmpty && blankIsZero) return 0;

  if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(text)) {
    return null;
  }

  final parts = text.split('.');

  return int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0')));
}

String? _positiveAmount(String? value) {
  final paise = _paise(value);

  if (paise == null) {
    return 'Enter up to 8 whole digits and 2 decimal places.';
  }

  return paise > 0 ? null : 'Amount must be greater than zero.';
}

class _FeeActionDialog extends ConsumerStatefulWidget {
  const _FeeActionDialog({
    required this.action,
    required this.enrollmentUuid,
    this.account,
    this.installment,
  });

  final _FeeAction action;
  final String enrollmentUuid;
  final FeeAccount? account;
  final Installment? installment;

  @override
  ConsumerState<_FeeActionDialog> createState() => _FeeActionDialogState();
}

class _FeeActionDialogState extends ConsumerState<_FeeActionDialog> {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final discount = TextEditingController(text: '0');
  final reference = TextEditingController();
  final notes = TextEditingController();
  final reason = TextEditingController();

  Future<Enrollment>? enrollmentFuture;
  DateTime? date;
  String method = 'CASH';

  bool saving = false;
  bool picking = false;
  String? error;
  _FeeResult? savedResult;

  bool get create => widget.action == _FeeAction.create;
  bool get record => widget.action == _FeeAction.record;
  bool get locked => saving || picking;
  bool get editable => !locked && savedResult == null;

  @override
  void initState() {
    super.initState();

    if (create) loadEnrollment();

    if (record) {
      final now = DateTime.now();
      date = DateTime(now.year, now.month, now.day);
    }
  }

  void loadEnrollment() {
    enrollmentFuture = ref
        .read(enrollmentManagementRepositoryProvider)
        .detail(widget.enrollmentUuid);
  }

  @override
  void dispose() {
    for (final c in [
      amount,
      discount,
      reference,
      notes,
      reason,
    ]) {
      c.dispose();
    }

    super.dispose();
  }

  void close() {
    if (!locked) {
      Navigator.of(context).pop(savedResult);
    }
  }

  Future<void> pickDate() async {
    if (!editable) return;

    setState(() => picking = true);

    try {
      final initial = date ?? DateTime.now();
      final day = DateTime(
        initial.year,
        initial.month,
        initial.day,
      );

      final picked = await showDatePicker(
        context: context,
        initialDate: day,
        firstDate: day.isBefore(DateTime(2000)) ? day : DateTime(2000),
        lastDate:
        day.isAfter(DateTime(2100, 12, 31)) ? day : DateTime(2100, 12, 31),
      );

      if (mounted && picked != null) {
        setState(() => date = picked);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not open the date picker. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => picking = false);
      }
    }
  }

  Future<void> save() async {
    if (!editable || form.currentState?.validate() != true) {
      return;
    }

    if (record &&
        (widget.account!.isPaid || widget.account!.balanceAmount <= 0)) {
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      final repo = ref.read(feeRepositoryProvider);
      FeeAccount updated;

      if (create) {
        updated = await repo.createFeeAccount(
          enrollmentUuid: widget.enrollmentUuid,
          totalAmount: _paise(amount.text)! / 100,
          discountAmount: _paise(discount.text, blankIsZero: true)! / 100,
          dueDate: date,
          notes: notes.text.trim(),
        );
      } else if (record) {
        final result = await repo.recordInstallment(
          feeAccountUuid: widget.account!.uuid,
          amount: _paise(amount.text)! / 100,
          paymentMethod: method,
          transactionReference: reference.text.trim(),
          paymentDate: date,
          notes: notes.text.trim(),
        );

        updated = result.feeAccount;
      } else {
        final result = await repo.voidInstallment(
          installmentUuid: widget.installment!.uuid,
          reason: reason.text.trim(),
        );

        updated = result.feeAccount;
      }

      if (!mounted) return;

      setState(() {
        savedResult = _FeeResult(updated);
        saving = false;
      });

      close();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => error = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = savedResult != null
              ? 'Saved successfully. Close this dialog '
              'to view the updated account.'
              : 'Could not save. Please check the details '
              'and retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Widget dateField() {
    return FieldLabel(
      label: create ? 'Due date (optional)' : 'Payment date',
      child: InputDecorator(
        decoration: adminFieldDecoration(context),
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              date == null ? 'No due date' : formatDate(date!),
            ),
            IconButton(
              tooltip: 'Choose date',
              onPressed: editable ? pickDate : null,
              icon: const Icon(Icons.event),
            ),
            if (create && date != null)
              IconButton(
                tooltip: 'Clear date',
                onPressed: editable ? () => setState(() => date = null) : null,
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ),
    );
  }

  Widget fields() {
    return Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (create || record) ...[
            FieldLabel(
              label: create ? 'Total fee (₹)' : 'Amount received (₹)',
              required: true,
              trailing: record
                  ? TextButton(
                onPressed: editable
                    ? () => amount.text = apiAmount(
                  widget.account!.balanceAmount,
                )
                    : null,
                child: const Text('Full balance'),
              )
                  : null,
              child: TextFormField(
                controller: amount,
                enabled: editable,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: adminFieldDecoration(
                  context,
                  hint: '1500.00',
                ),
                validator: (v) {
                  final message = _positiveAmount(v);
                  if (message != null) return message;

                  if (record &&
                      _paise(v)! >
                          (widget.account!.balanceAmount * 100).round()) {
                    return 'Amount exceeds the pending balance.';
                  }

                  return null;
                },
              ),
            ),
            const SizedBox(height: 11),
            if (create) ...[
              FieldLabel(
                label: 'Discount (₹)',
                child: TextFormField(
                  controller: discount,
                  enabled: editable,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: adminFieldDecoration(
                    context,
                    hint: '0.00',
                  ),
                  validator: (v) {
                    final d = _paise(v, blankIsZero: true);
                    final total = _paise(amount.text);

                    if (d == null) {
                      return 'Enter a valid amount with '
                          'at most 2 decimal places.';
                    }

                    if (total != null && d >= total) {
                      return 'Discount must be less '
                          'than the total fee.';
                    }

                    return null;
                  },
                ),
              ),
              const SizedBox(height: 11),
            ],
            if (record) ...[
              FieldLabel(
                label: 'Payment method',
                required: true,
                child: DropdownButtonFormField<String>(
                  value: method,
                  isExpanded: true,
                  decoration: adminFieldDecoration(context),
                  items: [
                    for (final entry in PaymentMethod.values.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: editable
                      ? (v) => setState(
                        () => method = v ?? 'CASH',
                  )
                      : null,
                ),
              ),
              const SizedBox(height: 11),
              FieldLabel(
                label: 'Transaction reference (optional)',
                child: TextFormField(
                  controller: reference,
                  enabled: editable,
                  maxLength: 100,
                  decoration: adminFieldDecoration(
                    context,
                    hint: 'UTR / transaction ID / receipt number',
                  ),
                  validator: (v) => (v?.trim().length ?? 0) > 100
                      ? 'Use at most 100 characters.'
                      : null,
                ),
              ),
              const SizedBox(height: 11),
            ],
            dateField(),
            const SizedBox(height: 11),
            FieldLabel(
              label: 'Notes',
              child: TextFormField(
                controller: notes,
                enabled: editable,
                maxLines: 3,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Optional notes',
                ),
              ),
            ),
          ] else
            FieldLabel(
              label: 'Void reason',
              required: true,
              child: TextFormField(
                controller: reason,
                enabled: editable,
                maxLines: 3,
                maxLength: 1000,
                decoration: adminFieldDecoration(
                  context,
                  hint: 'Explain why this payment should be voided',
                ),
                validator: (v) {
                  final length = v?.trim().length ?? 0;

                  return length < 3 || length > 1000
                      ? 'Enter between 3 and 1000 characters.'
                      : null;
                },
              ),
            ),
          if (error != null) ...[
            const SizedBox(height: 9),
            AdminErrorBanner(message: error!),
          ],
        ],
      ),
    );
  }

  Widget dialog({
    Enrollment? enrollment,
    Widget? state,
  }) {
    final label = create
        ? 'Create fee account'
        : record
        ? 'Record payment'
        : 'Void payment';

    final subtitle = create
        ? enrollment == null
        ? 'Loading enrollment...'
        : '${enrollment.studentName} • ${enrollment.courseName}'
        : record
        ? '${widget.account!.studentName} • '
        '${widget.account!.courseName}\n'
        'Balance: ${formatInr(widget.account!.balanceAmount)}'
        : '${formatInr(widget.installment!.amount)} via '
        '${PaymentMethod.label(widget.installment!.paymentMethod)}. '
        'Voiding adds this amount back to the pending balance.';

    return AdminFormDialog(
      icon: create
          ? Icons.account_balance_wallet_outlined
          : record
          ? Icons.payments_outlined
          : Icons.block,
      title: label,
      subtitle: subtitle,
      onClose: locked ? null : close,
      body: state ?? fields(),
      actions: [
        TextButton(
          onPressed: locked ? null : close,
          child: Text(
            savedResult == null ? 'Cancel' : 'Close',
          ),
        ),
        if (savedResult == null)
          GradientButton(
            label: label,
            loading: saving,
            onPressed: editable &&
                state == null &&
                (!create || enrollment != null)
                ? save
                : null,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !locked,
      child: create
          ? FutureBuilder<Enrollment>(
        future: enrollmentFuture,
        builder: (context, snapshot) {
          final state = adminFutureState(
            snapshot,
            noun: 'enrollment',
            onRetry: () {
              if (editable) {
                setState(loadEnrollment);
              }
            },
          );

          if (state != null) {
            return dialog(state: state);
          }

          if (snapshot.data == null) {
            return dialog(
              state: const Text('Enrollment unavailable.'),
            );
          }

          return dialog(enrollment: snapshot.data);
        },
      )
          : dialog(),
    );
  }
}
