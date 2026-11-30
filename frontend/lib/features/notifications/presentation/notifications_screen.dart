import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/user_role.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/notification_repository.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);

    if (session.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!session.isAuthenticated ||
        (session.firmUuid ?? '').isEmpty) {
      return const AdminStateMessage(
        icon: Icons.lock_outline,
        title: 'Inbox unavailable',
        message:
        'Sign in with an academy account to view your inbox.',
      );
    }

    return _Inbox(
      key: ValueKey('${session.userUuid}_${session.firmUuid}'),
    );
  }
}

class _Inbox extends ConsumerStatefulWidget {
  const _Inbox({super.key});

  @override
  ConsumerState<_Inbox> createState() => _InboxState();
}

class _InboxState extends ConsumerState<_Inbox> {
  static const types = <String, String>{
    'GENERAL': 'General',
    'COURSE_ACCESS': 'Course access',
    'ASSIGNMENT': 'Assignment',
    'LIVE_CLASS': 'Live class',
    'MATERIAL': 'Material',
    'PAYMENT': 'Payment',
    'RESULT': 'Result',
  };

  NotificationPage? result;
  int? unreadCount;

  int page = 1;
  int revision = 0;
  bool unreadOnly = true;
  String type = 'ALL';

  bool loading = false;
  bool working = false;

  String? listError;
  String? countError;
  String? actionError;

  bool get busy => loading || working;

  NotificationRepository get repo =>
      ref.read(notificationRepositoryProvider);

  @override
  void initState() {
    super.initState();
    load();
  }

  String message(Object error) => error is ApiException
      ? error.message
      : 'Could not complete this request. Please retry.';

  Future<void> load() async {
    final ticket = ++revision;
    final requestedPage = page;
    final requestedType = type;
    final requestedUnread = unreadOnly;

    bool current() => mounted && revision == ticket;

    setState(() {
      loading = true;
      listError = countError = null;
      result = null;
      unreadCount = null;
    });

    Future<void> rows() async {
      try {
        final value = await repo.list(
          page: requestedPage,
          unread: requestedUnread,
          type: requestedType == 'ALL' ? null : requestedType,
        );

        if (current()) {
          setState(() {
            result = value;
            page = value.page;
          });
        }
      } catch (e) {
        if (current()) setState(() => listError = message(e));
      }
    }

    Future<void> counter() async {
      try {
        final value = await repo.unreadCount();
        if (current()) setState(() => unreadCount = value);
      } catch (e) {
        if (current()) setState(() => countError = message(e));
      }
    }

    await Future.wait([rows(), counter()]);

    if (current()) setState(() => loading = false);
  }

  Future<void> markRead(InboxNotification item) async {
    if (busy || item.isRead) return;

    setState(() {
      working = true;
      actionError = null;
    });

    try {
      await repo.markRead(item.uuid);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification marked as read.'),
        ),
      );

      await load();
    } catch (e) {
      if (mounted) setState(() => actionError = message(e));
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> markAll() async {
    if (busy || unreadCount == null || unreadCount == 0) return;

    setState(() {
      working = true;
      actionError = null;
    });

    try {
      var resolved = false;

      void close(BuildContext dialogContext, bool value) {
        if (resolved) return;
        resolved = true;
        Navigator.pop(dialogContext, value);
      }

      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Mark entire inbox as read?'),
          content: const Text(
            'This marks all unread notifications in your inbox '
                'as read, including other pages and types.',
          ),
          actions: [
            TextButton(
              onPressed: () => close(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => close(dialogContext, true),
              child: const Text('Mark all read'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      final count = await repo.markAllRead();
      if (!mounted) return;

      setState(() => page = 1);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count notifications marked as read.'),
        ),
      );

      await load();
    } catch (e) {
      if (mounted) setState(() => actionError = message(e));
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  void filter({String? nextType, bool? nextUnread}) {
    if (working) return;

    setState(() {
      type = nextType ?? type;
      unreadOnly = nextUnread ?? unreadOnly;
      page = 1;
      actionError = null;
    });

    load();
  }

  Future<void> viewNotification(
      InboxNotification item,
      ) async {
    if (busy) return;

    setState(() {
      working = true;
      actionError = null;
    });

    try {
      var closed = false;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(item.title),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    types[item.type] ?? item.type,
                    style: Theme.of(dialogContext)
                        .textTheme
                        .labelLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _notificationDate(item.createdAt),
                    style: Theme.of(dialogContext)
                        .textTheme
                        .bodySmall,
                  ),
                  const SizedBox(height: 10),
                  SelectableText(item.body),
                ],
              ),
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () {
                if (closed) return;
                closed = true;
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Close'),
            ),
          ],
        ),
      );

      if (!mounted || item.isRead) return;

      await repo.markRead(item.uuid);

      if (!mounted) return;

      setState(() => page = 1);

      await load();
    } catch (error) {
      if (mounted) {
        setState(() {
          actionError = message(error);
        });
      }
    } finally {
      if (mounted) {
        setState(() => working = false);
      }
    }
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    bool primary = false,
  }) {
    final style = (primary ? FilledButton.styleFrom(
      backgroundColor: _InboxColors.primary,
      foregroundColor: Colors.white,
      disabledBackgroundColor: const Color(0xFFDCEBEA),
      disabledForegroundColor: _InboxColors.muted,
    ) : OutlinedButton.styleFrom(
      foregroundColor: _InboxColors.dark,
      backgroundColor: Colors.white,
      side: const BorderSide(color: _InboxColors.border),
    )).copyWith(
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      ),
    );

    return SizedBox(
      height: 48,
      child: primary
          ? FilledButton.icon(
        onPressed: onPressed,
        style: style,
        icon: Icon(icon, size: 17),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      )
          : OutlinedButton.icon(
        onPressed: onPressed,
        style: style,
        icon: Icon(icon, size: 17),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget card(InboxNotification item) {
    final unread = !item.isRead;
    return Container(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(12),
      decoration: _InboxColors.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: unread ? _InboxColors.mint : _InboxColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  unread ? Icons.notifications_active_outlined : Icons.notifications_none_rounded,
                  color: _InboxColors.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title,
                      style: const TextStyle(
                        color: _InboxColors.dark,
                        fontSize: 13.5,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text('${types[item.type] ?? item.type} • ${_notificationDate(item.createdAt)}',
                      style: const TextStyle(fontSize: 11.5, color: _InboxColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: unread ? const Color(0xFFD9F8E9) : _InboxColors.background,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(unread ? 'Unread' : 'Read',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: unread ? const Color(0xFF047857) : _InboxColors.muted,
                ),
              ),
            ),
          ),
          if (item.body.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(item.body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _InboxColors.muted, fontSize: 12.5, height: 1.45),
            ),
          ],
          if (item.isRead && item.readAt != null) ...[
            const SizedBox(height: 7),
            Text('Read at ${_notificationDate(item.readAt)}',
                style: const TextStyle(color: _InboxColors.muted, fontSize: 11)),
          ],
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: busy ? null : () => viewNotification(item),
                icon: const Icon(Icons.visibility_outlined, size: 17),
                label: const Text('View details'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _InboxColors.primary,
                  side: const BorderSide(color: _InboxColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
              ),
              if (unread)
                TextButton.icon(
                  onPressed: busy ? null : () => markRead(item),
                  icon: const Icon(Icons.done_all_rounded, size: 17),
                  label: const Text('Mark read'),
                  style: TextButton.styleFrom(foregroundColor: _InboxColors.dark),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionControllerProvider).role;
    final canSend = role == UserRole.academyAdmin || role == UserRole.firmStaff;

    return PopScope(
      canPop: !working,
      child: Container(
        color: _InboxColors.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_InboxColors.dark, _InboxColors.primary, _InboxColors.aqua],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(
                  color: _InboxColors.primary.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                )],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: const Text('ACADEMY INBOX',
                            style: TextStyle(color: Colors.white, fontSize: 10.5,
                                fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        tooltip: 'Refresh notifications',
                        onPressed: busy ? null : () {
                          setState(() => actionError = null);
                          load();
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Notifications',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800,
                          color: Colors.white, letterSpacing: -0.5)),
                  const SizedBox(height: 6),
                  const Text('Stay informed about your academy activities.',
                      style: TextStyle(fontSize: 12.5, color: Colors.white, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 10.0;
                final twoColumns = constraints.maxWidth < 650;
                final count = twoColumns ? 2 : (canSend ? 3 : 2);
                final width = (constraints.maxWidth - gap * (count - 1)) / count;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    SizedBox(width: width, child: _actionButton(
                      label: 'Devices',
                      icon: Icons.devices_outlined,
                      onPressed: busy ? null : () => context.push('/notifications/devices'),
                    )),
                    if (canSend)
                      SizedBox(width: width, child: _actionButton(
                        label: 'Send notification',
                        icon: Icons.send_outlined,
                        onPressed: busy ? null : () async {
                          final sent = await context.push<bool>('/notifications/send');
                          if (sent == true && mounted) load();
                        },
                      )),

                    SizedBox(
                      width: constraints.maxWidth,
                      child: Center(
                        child: SizedBox(
                          width: width,
                          child: _actionButton(
                            label: 'Mark all read',
                            icon: Icons.done_all_rounded,
                            primary: true,
                            onPressed: busy || unreadCount == null || unreadCount == 0
                                ? null
                                : markAll,
                          ),
                        ),
                      ),
                    ),

                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: _InboxColors.card(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: _InboxColors.mint,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.mark_email_unread_outlined,
                            color: _InboxColors.primary, size: 21),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Unread notifications',
                              style: TextStyle(fontSize: 12.5, color: _InboxColors.muted)),
                          Text('${unreadCount ?? '…'}',
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800,
                                  color: _InboxColors.dark)),
                        ],
                      )),
                    ],
                  ),
                  if (countError != null) ...[
                    const SizedBox(height: 10),
                    AdminErrorBanner(message: countError!),
                    TextButton(onPressed: busy ? null : load,
                        child: const Text('Retry unread count')),
                  ],
                  const SizedBox(height: 9),
                  const Text('Notification type', style: TextStyle(
                      color: _InboxColors.dark, fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<String>(
                    value: type,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: _InboxColors.background,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _InboxColors.border)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _InboxColors.primary, width: 1.5)),
                    ),
                    items: [
                      const DropdownMenuItem(value: 'ALL', child: Text('All types')),
                      for (final entry in types.entries)
                        DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                    ],
                    onChanged: working ? null : (value) {
                      if (value != null) filter(nextType: value);
                    },
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: _InboxColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                      title: const Text('Unread only', style: TextStyle(
                          color: _InboxColors.dark, fontWeight: FontWeight.w700, fontSize: 13)),
                      secondary: const Icon(Icons.filter_alt_outlined,
                          color: _InboxColors.primary, size: 19),
                      activeColor: _InboxColors.primary,
                      value: unreadOnly,
                      onChanged: working ? null : (value) => filter(nextUnread: value),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (actionError != null) ...[
              AdminErrorBanner(message: actionError!),
              const SizedBox(height: 10),
            ],
            if (loading) const LinearProgressIndicator(color: _InboxColors.primary),
            if (listError != null)
              AdminStateMessage(
                icon: Icons.error_outline,
                title: 'Could not load notifications',
                message: listError!,
                actionLabel: 'Retry',
                onAction: busy ? null : load,
                isError: true,
              ),
            if (result != null) ...[
              if (result!.items.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 34),
                  decoration: _InboxColors.card(),
                  child: Column(
                    children: [
                      Container(
                        width: 64, height: 64,
                        decoration: BoxDecoration(
                          color: _InboxColors.mint,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.notifications_none_rounded,
                            size: 30, color: _InboxColors.primary),
                      ),
                      const SizedBox(height: 15),
                      const Text('No notifications',
                          style: TextStyle(fontWeight: FontWeight.w800,
                              fontSize: 17, color: _InboxColors.dark)),
                      const SizedBox(height: 7),
                      const Text('There are no notifications matching these filters.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _InboxColors.muted,
                              fontSize: 12.5, height: 1.45)),
                    ],
                  ),
                ),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 10.0;
                  final columns = constraints.maxWidth >= 1000 ? 4 : 2;
                  final cardWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final item in result!.items)
                        SizedBox(width: cardWidth, child: card(item)),
                    ],
                  );
                },
              ),
              if (result!.count > 0)
                IgnorePointer(
                  ignoring: busy,
                  child: AdminPager(
                    page: page,
                    pageSize: 20,
                    total: result!.count,
                    noun: 'notifications',
                    onPage: (value) {
                      if (busy) return;
                      setState(() => page = value);
                      load();
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InboxColors {
  static const background = Color(0xFFF0FAF5);
  static const primary = Color(0xFF009E87);
  static const aqua = Color(0xFF25C4A4);
  static const dark = Color(0xFF007D69);
  static const mint = Color(0xFFDDF8EB);
  static const border = Color(0xFFCFEADF);
  static const muted = Color(0xFF58756E);

  static BoxDecoration card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: border),
    boxShadow: [BoxShadow(
      color: dark.withValues(alpha: 0.045),
      blurRadius: 15,
      offset: const Offset(0, 5),
    )],
  );
}

String _notificationDate(DateTime? value) {
  if (value == null) return 'Date unavailable';

  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');

  return '${two(d.day)}/${two(d.month)}/${d.year} '
      '${two(d.hour)}:${two(d.minute)}';
}
