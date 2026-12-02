import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

enum AppToastType { success, error, warning, info }

class AppToastItem {
  final String id;
  final String message;
  final AppToastType type;
  final Duration duration;

  const AppToastItem({
    required this.id,
    required this.message,
    required this.type,
    this.duration = const Duration(seconds: 4),
  });
}

class AppToast {
  static final ValueNotifier<List<AppToastItem>> _notifier =
      ValueNotifier<List<AppToastItem>>([]);

  static ValueListenable<List<AppToastItem>> get listenable => _notifier;

  static void show(
    String message, {
    AppToastType type = AppToastType.info,
    Duration duration = const Duration(seconds: 4),
  }) {
    if (message.trim().isEmpty) return;

    final item = AppToastItem(
      id: '${DateTime.now().microsecondsSinceEpoch}_${_notifier.value.length}',
      message: message,
      type: type,
      duration: duration,
    );

    _notifier.value = [..._notifier.value, item];

    Future.delayed(duration, () {
      dismiss(item.id);
    });
  }

  static void success(
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(message, type: AppToastType.success, duration: duration);
  }

  static void error(
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(message, type: AppToastType.error, duration: duration);
  }

  static void warning(
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(message, type: AppToastType.warning, duration: duration);
  }

  static void info(
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(message, type: AppToastType.info, duration: duration);
  }

  static void dismiss(String id) {
    _notifier.value =
        _notifier.value.where((item) => item.id != id).toList();
  }

  static void clear() {
    _notifier.value = [];
  }
}

class AppToastHost extends StatelessWidget {
  const AppToastHost({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        ValueListenableBuilder<List<AppToastItem>>(
          valueListenable: AppToast.listenable,
          builder: (context, toasts, _) {
            if (toasts.isEmpty) return const SizedBox.shrink();

            final media = MediaQuery.of(context);
            final isSmallScreen = media.size.width < 500;

            return Positioned(
              top: media.padding.top + 16,
              right: 16,
              left: isSmallScreen ? 16 : null,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: toasts.map((toast) {
                    return Padding(
                      key: ValueKey(toast.id),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _ToastCard(
                        toast: toast,
                        isSmallScreen: isSmallScreen,
                      ),
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({
    required this.toast,
    required this.isSmallScreen,
  });

  final AppToastItem toast;
  final bool isSmallScreen;

  @override
  Widget build(BuildContext context) {
    final config = _getToastConfig(toast.type);

    return Container(
      width: isSmallScreen ? double.infinity : 340,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: config.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            config.icon,
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              toast.message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => AppToast.dismiss(toast.id),
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(
                Icons.close,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  _ToastConfig _getToastConfig(AppToastType type) {
    switch (type) {
      case AppToastType.success:
        return const _ToastConfig(
          backgroundColor: Color(0xFF027A48),
          icon: Icons.check_circle_outline_rounded,
        );
      case AppToastType.error:
        return const _ToastConfig(
          backgroundColor: Color(0xFFB42318),
          icon: Icons.error_outline_rounded,
        );
      case AppToastType.warning:
        return const _ToastConfig(
          backgroundColor: Color(0xFFB54708),
          icon: Icons.warning_amber_rounded,
        );
      case AppToastType.info:
        return const _ToastConfig(
          backgroundColor: Color(0xFF007D69),
          icon: Icons.info_outline_rounded,
        );
    }
  }
}

class _ToastConfig {
  final Color backgroundColor;
  final IconData icon;

  const _ToastConfig({
    required this.backgroundColor,
    required this.icon,
  });
}
