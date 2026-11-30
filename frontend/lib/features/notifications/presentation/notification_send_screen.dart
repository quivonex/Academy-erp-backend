import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/user_role.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/notification_send_repository.dart';

class NotificationSendScreen extends ConsumerWidget {
  const NotificationSendScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);

    if (session.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!session.isAuthenticated ||
        (session.firmUuid ?? '').isEmpty ||
        (session.role != UserRole.academyAdmin &&
            session.role != UserRole.firmStaff)) {
      return const AdminStateMessage(
        icon: Icons.lock_outline,
        title: 'Sending unavailable',
        message:
        'Sign in as an academy admin or staff member linked to a firm.',
      );
    }

    return _SendForm(
      key: ValueKey('${session.userUuid}_${session.firmUuid}'),
    );
  }
}

class _SendForm extends ConsumerStatefulWidget {
  const _SendForm({super.key});

  @override
  ConsumerState<_SendForm> createState() => _SendFormState();
}

class _SendFormState extends ConsumerState<_SendForm> {
  final recipients = TextEditingController();
  final title = TextEditingController();
  final body = TextEditingController();

  String type = 'GENERAL';
  String? error;
  bool working = false;
  bool uncertain = false;
  int? sentCount;

  bool get editable =>
      !working && !uncertain && sentCount == null;

  @override
  void dispose() {
    recipients.dispose();
    title.dispose();
    body.dispose();
    super.dispose();
  }

  void reset() {
    if (working) return;

    setState(() {
      recipients.clear();
      title.clear();
      body.clear();
      type = 'GENERAL';
      error = null;
      sentCount = null;
      uncertain = false;
    });
  }

  Future<void> send() async {
    if (!editable) return;

    late List<String> ids;
    final heading = title.text.trim();
    final content = body.text.trim();
    final selectedType = type;

    try {
      ids = NotificationSendRepository.recipients(
        recipients.text,
      );

      if (heading.isEmpty ||
          heading.runes.length > 255 ||
          content.isEmpty) {
        throw const ApiException(
          'Enter a title of up to 255 characters and a message.',
        );
      }
    } on ApiException catch (e) {
      setState(() => error = e.message);
      return;
    }

    setState(() {
      working = true;
      error = null;
    });

    var submitted = false;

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
          title: const Text('Review notification'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${ids.length} recipients • '
                        '${NotificationSendRepository.types[selectedType]}',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    heading,
                    style:
                    Theme.of(dialogContext).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(content),
                  const SizedBox(height: 12),
                  const Text('Recipient user UUIDs'),
                  for (final id in ids) Text(id),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => close(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => close(dialogContext, true),
              child: const Text('Send'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      submitted = true;

      final count =
      await ref.read(notificationSendRepositoryProvider).send(
        userUuids: ids,
        type: selectedType,
        title: heading,
        body: content,
      );

      if (!mounted) return;
      setState(() => sentCount = count);
    } on NotificationDeliveryUnknown {
      if (mounted) {
        setState(() {
          uncertain = true;
          error =
          'Delivery could not be confirmed. Some recipients may '
              'already have received this message. Check delivery '
              'before starting a new message.';
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          uncertain = submitted;
          error = submitted
              ? 'Delivery could not be confirmed. Check delivery '
              'before starting a new message.'
              : 'Could not open the review. Please retry.';
        });
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  static const Color _primary = Color(0xFF009E87);
  static const Color _darkTeal = Color(0xFF007D69);
  static const Color _aqua = Color(0xFF25C4A4);
  static const Color _navy = Color(0xFF173D36);
  static const Color _muted = Color(0xFF58756E);
  static const Color _mint = Color(0xFFDDF8EB);
  static const Color _border = Color(0xFFCFEADF);

  InputDecoration _inputDecoration({
    required String hint,
    IconData? icon,
    String? helper,
  }) {
    OutlineInputBorder outline(Color color, double width) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF829DA0), fontSize: 13),
      helperText: helper,
      helperMaxLines: 3,
      helperStyle: const TextStyle(color: _muted, fontSize: 11.5),
      prefixIcon: icon == null ? null : Icon(icon, color: _primary, size: 20),
      filled: true,
      fillColor: const Color(0xFFF8FCF9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: outline(_border, 1),
      enabledBorder: outline(_border, 1),
      focusedBorder: outline(_primary, 1.6),
      errorBorder: outline(const Color(0xFFC84A4A), 1),
      focusedErrorBorder: outline(const Color(0xFFC84A4A), 1.6),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: _border),
    boxShadow: [
      BoxShadow(
        color: _darkTeal.withValues(alpha: 0.055),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );

  Widget _sectionLabel(String text, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Icon(icon, color: _darkTeal, size: 17),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
        ),
        const Text(' *', style: TextStyle(color: Color(0xFFB44B4B))),
      ],
    ),
  );

  Widget _header() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_darkTeal, _primary, _aqua],
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: _primary.withValues(alpha: 0.15),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          top: -65,
          right: -58,
          child: Container(
            width: 155,
            height: 155,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 53,
              height: 53,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.17),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: const Icon(Icons.mark_email_unread_outlined,
                  size: 23, color: Colors.white),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SEND NOTIFICATION',
                    style: TextStyle(
                      color: Color(0xFFD9FFFA),
                      fontSize: 10.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Compose a message',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Send an inbox notification to academy users.',
                    style: TextStyle(
                      color: Color(0xFFE5FFF2),
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _formCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Message details',
          style: TextStyle(color: _navy, fontSize: 17,
              fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        const Text(
          'Complete the details below, then review before sending.',
          style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: 12),
        _sectionLabel('Recipient user UUIDs', Icons.groups_2_outlined),
        TextField(
          controller: recipients,
          enabled: editable,
          minLines: 2,
          maxLines: 6,
          autocorrect: false,
          enableSuggestions: false,
          decoration: _inputDecoration(
            hint: 'Paste user UUIDs, one per line',
            helper: '1–500 unique users. Use user UUIDs, not student UUIDs.',
          ),
        ),
        const SizedBox(height: 12),
        _sectionLabel('Notification type', Icons.category_outlined),
        DropdownButtonFormField<String>(
          value: type,
          isExpanded: true,
          dropdownColor: Colors.white,
          decoration: _inputDecoration(hint: 'Select notification type'),
          items: [
            for (final entry in NotificationSendRepository.types.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: editable
              ? (value) {
            if (value != null) setState(() => type = value);
          }
              : null,
        ),
        const SizedBox(height: 12),
        _sectionLabel('Title', Icons.title_rounded),
        TextField(
          controller: title,
          enabled: editable,
          maxLength: 255,
          decoration: _inputDecoration(hint: 'Enter notification title'),
        ),
        const SizedBox(height: 12),
        _sectionLabel('Message', Icons.chat_bubble_outline_rounded),
        TextField(
          controller: body,
          enabled: editable,
          minLines: 3,
          maxLines: 10,
          decoration: _inputDecoration(hint: 'Write your message here...'),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: editable ? send : null,
            icon: working
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2, color: Colors.white,
              ),
            )
                : const Icon(Icons.send_rounded, size: 19),
            label: Text(working ? 'Processing...' : 'Review & send'),
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _mint,
              disabledForegroundColor: _muted,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _successCard() => Container(
    padding: const EdgeInsets.all(15),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle_rounded, color: _primary, size: 52),
        const SizedBox(height: 12),
        Text(
          'Notification created for $sentCount users.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _navy, fontSize: 18, fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Text(title.text.trim(), textAlign: TextAlign.center,
            style: const TextStyle(color: _muted)),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _mint, borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Recipients can view the message in their inbox. '
                'Device push delivery is separate.',
            style: TextStyle(color: _darkTeal, fontSize: 12.5),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: working ? null : reset,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New message'),
          style: FilledButton.styleFrom(
            backgroundColor: _primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !working,
    child: Container(
      color: const Color(0xFFF0FAF5),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  const SizedBox(height: 12),
                  if (sentCount != null) _successCard() else _formCard(),
                  if (error != null) ...[
                    const SizedBox(height: 14),
                    AdminErrorBanner(message: error!),
                  ],
                  if (uncertain) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: working ? null : reset,
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text('Start a new message'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _darkTeal,
                        side: const BorderSide(color: _border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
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
}
