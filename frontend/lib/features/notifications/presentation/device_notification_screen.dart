import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/device_notification_repository.dart';

class DeviceNotificationScreen extends ConsumerWidget {
  const DeviceNotificationScreen({super.key});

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
        title: 'Device registration unavailable',
        message:
        'Sign in with an academy account to manage device registration.',
      );
    }

    return _DeviceForm(
      key: ValueKey('${session.userUuid}_${session.firmUuid}'),
    );
  }
}

class _DeviceForm extends ConsumerStatefulWidget {
  const _DeviceForm({super.key});

  @override
  ConsumerState<_DeviceForm> createState() =>
      _DeviceFormState();
}

class _DeviceFormState extends ConsumerState<_DeviceForm> {
  final token = TextEditingController();
  final deviceId = TextEditingController();

  String platform = 'WEB';
  bool working = false;
  bool revealToken = false;
  String? error;
  String? outcome;
  DeviceRegistration? registration;

  @override
  void dispose() {
    token.dispose();
    deviceId.dispose();
    super.dispose();
  }

  void edited() => setState(() {
    error = outcome = null;
    registration = null;
  });

  Future<void> submit(bool register) async {
    if (working) return;

    late String selectedToken;
    final selectedPlatform = platform;
    final selectedId = deviceId.text.trim();

    try {
      selectedToken =
          DeviceNotificationRepository.validatedToken(
            token.text,
          );

      if (register && selectedId.runes.length > 255) {
        throw const ApiException(
          'Device ID must be at most 255 characters.',
        );
      }
    } on ApiException catch (e) {
      setState(() => error = e.message);
      return;
    }

    setState(() {
      working = true;
      error = outcome = null;
      registration = null;
    });

    try {
      if (!register) {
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
            title: const Text('Unregister device token?'),
            content: const Text(
              'This deactivates the entered token for your '
                  'current account. Your inbox messages remain available.',
            ),
            actions: [
              TextButton(
                onPressed: () => close(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => close(dialogContext, true),
                child: const Text('Unregister'),
              ),
            ],
          ),
        );

        if (!mounted || confirmed != true) return;
      }

      final repo = ref.read(
        deviceNotificationRepositoryProvider,
      );

      if (register) {
        final value = await repo.register(
          token: selectedToken,
          platform: selectedPlatform,
          deviceId: selectedId,
        );

        if (!mounted) return;

        setState(() {
          registration = value;
          outcome = 'Device token registered for your account.';
        });
      } else {
        final count = await repo.unregister(selectedToken);

        if (!mounted) return;

        setState(() {
          outcome = count == 0
              ? 'No active registration for this token '
              'was found in your account.'
              : '$count device registration deactivated.';
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          error =
          'Could not confirm the result. You can retry '
              'the same action with the same token.';
        });
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  static const Color _primary = Color(0xFF009E87);
  static const Color _darkTeal = Color(0xFF007D69);
  static const Color _navy = Color(0xFF173D36);
  static const Color _mint = Color(0xFFDDF8EB);
  static const Color _canvas = Color(0xFFF0FAF5);
  static const Color _border = Color(0xFFCFEADF);
  static const Color _muted = Color(0xFF58756E);

  InputDecoration _inputDecoration({
    required String hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder outline(Color color, double width) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _muted, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFF8FCF9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, size: 19, color: _primary),
      suffixIcon: suffixIcon,
      enabledBorder: outline(_border, 1),
      focusedBorder: outline(_primary, 1.5),
      disabledBorder: outline(_border, 1),
      border: outline(_border, 1),
    );
  }

  Widget _fieldLabel(String label, {bool isRequired = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text.rich(
      TextSpan(children: [
        TextSpan(text: label),
        if (isRequired)
          const TextSpan(
            text: ' *',
            style: TextStyle(color: _primary),
          ),
      ]),
      style: const TextStyle(
        color: _navy,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    bool primary = false,
  }) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
    );
    return SizedBox(
      height: 46,
      child: primary
          ? FilledButton.icon(
        onPressed: onPressed,
        icon: working
            ? const SizedBox(
          width: 17,
          height: 17,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        )
            : Icon(icon, size: 17),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _mint,
          disabledForegroundColor: _muted,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      )
          : OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _darkTeal,
          side: const BorderSide(color: _border),
          backgroundColor: Colors.white,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !working,
    child: Container(
      color: _canvas,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
// Compact security banner with a distinct horizontal layout.
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _darkTeal,
                          _primary,
                          Color(0xFF25C4A4),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _primary.withValues(alpha: 0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -40,
                          top: -55,
                          child: Container(
                            width: 155,
                            height: 155,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.09),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 55,
                          bottom: -42,
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                                width: 16,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 16,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.17),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.28),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.phonelink_lock_rounded,
                                  size: 23,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'DEVICE SECURITY',
                                      style: TextStyle(
                                        color: Color(0xFFE5FFF2),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    Text(
                                      'Device Registration',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        height: 1.15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    Text(
                                      'Manage push notification devices',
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
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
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
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE9F9F2),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: _border),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 20,
                                color: _primary,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Paste a valid Firebase Messaging device token. Registration alone does not enable push delivery.',
                                  style: TextStyle(
                                    color: _navy,
                                    fontSize: 12,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),
                        _fieldLabel('Device token', isRequired: true),
                        TextField(
                          controller: token,
                          enabled: !working,
                          obscureText: !revealToken,
                          autocorrect: false,
                          enableSuggestions: false,
                          onChanged: (_) => edited(),
                          decoration: _inputDecoration(
                            hint: 'Paste FCM device token',
                            prefixIcon: Icons.key_outlined,
                            suffixIcon: IconButton(
                              tooltip: revealToken ? 'Hide token' : 'Show token',
                              onPressed: working
                                  ? null
                                  : () => setState(
                                    () => revealToken = !revealToken,
                              ),
                              icon: Icon(
                                revealToken
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: _darkTeal,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _fieldLabel('Platform', isRequired: true),
                        DropdownButtonFormField<String>(
                          value: platform,
                          isExpanded: true,
                          decoration: _inputDecoration(
                            hint: 'Choose platform',
                            prefixIcon: Icons.devices_outlined,
                          ),
                          items: [
                            for (final value
                            in DeviceNotificationRepository.platforms)
                              DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                          ],
                          onChanged: working
                              ? null
                              : (value) {
                            if (value != null) {
                              setState(() {
                                platform = value;
                                error = outcome = null;
                                registration = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        _fieldLabel('Device ID (optional)'),
                        TextField(
                          controller: deviceId,
                          enabled: !working,
                          maxLength: 255,
                          onChanged: (_) => edited(),
                          decoration: _inputDecoration(
                            hint: 'Enter device identifier',
                            prefixIcon: Icons.fingerprint_rounded,
                          ),
                        ),
                        const SizedBox(height: 10),
// Keep both actions on one horizontal row on mobile.
                        Row(
                          children: [
                            Expanded(
                              child: _actionButton(
                                label: 'Register token',
                                icon: Icons.devices_outlined,
                                primary: true,
                                onPressed: working
                                    ? null
                                    : () => submit(true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _actionButton(
                                label: 'Unregister',
                                icon: Icons.link_off_outlined,
                                onPressed: working
                                    ? null
                                    : () => submit(false),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    AdminErrorBanner(message: error!),
                  ],
                  if (outcome != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.check_circle_outline_rounded,
                                  color: _primary),
                              SizedBox(width: 9),
                              Text(
                                'Last action',
                                style: TextStyle(
                                  color: _navy,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Text(outcome!),
                          if (registration != null) ...[
                            const SizedBox(height: 8),
                            Text('Platform: ${registration!.platform}'),
                            Text(
                              'Updated: '
                                  '${registration!.lastSeenAt?.toLocal().toString() ?? 'Unavailable'}',
                            ),
                          ],
                          const SizedBox(height: 8),
                          const Text(
                            'This shows the result of your last action on this screen.',
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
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
