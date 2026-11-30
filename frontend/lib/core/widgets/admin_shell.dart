import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../network/api_exception.dart';
import '../session/session_controller.dart';
import '../session/user_role.dart';
import '../theme/breakpoints.dart';
import '../utils/brand_utils.dart';
import 'admin_ui.dart';
import 'nav_item.dart';

DateTime? _lastBackPressedAt;

class _ShellTheme {
  static const navy = Color(0xFF173B40);
  static const primary = Color(0xFF008C95);
  static const darkTeal = Color(0xFF006D77);
  static const aqua = Color(0xFF20BDB5);
  static const mint = Color(0xFFDFF6F3);
  static const background = Color(0xFFEFF9F9);
  static const border = Color(0xFFD8ECEB);
  static const muted = Color(0xFF57747A);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [darkTeal, primary, aqua],
  );
}

class AdminShell extends ConsumerWidget {
  const AdminShell({
    super.key,
    required this.child,
    required this.currentRoute,
  });

  final Widget child;
  final String currentRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    if (session.role == null) return const SizedBox.shrink();

    final width = MediaQuery.sizeOf(context).width;
    final role = session.role!;
    final isCompact = AppBreakpoints.isCompact(width);
    final isRailOnly = AppBreakpoints.isLaptopOrTabletLandscape(width);
    final navItems = kAllNavItems.where((item) => item.visibleTo(role)).toList();
    final brandSubtitle =
        role == UserRole.superAdmin ? 'Multi-Academy SaaS' : cleanFirmName(session.firmName);

    Widget sidebar(bool expanded) => _Sidebar(
          items: navItems,
          currentRoute: currentRoute,
          expanded: expanded,
          subtitle: brandSubtitle,
          roleLabel: _roleLabel(role),
        );

    final isDashboard = currentRoute == '/dashboard';
    final hasPreviousPage = context.canPop();

    return PopScope<Object?>(
      canPop: !isDashboard && hasPreviousPage,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!isDashboard) {
          context.go('/dashboard');
          return;
        }
        if (Theme.of(context).platform != TargetPlatform.android) return;

        final now = DateTime.now();
        if (_lastBackPressedAt == null ||
            now.difference(_lastBackPressedAt!) > const Duration(seconds: 2)) {
          _lastBackPressedAt = now;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  'Press back again to exit',
                  textAlign: TextAlign.center,
                ),
                duration: Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Color(0xFF007D69),
              ),
            );
          return;
        }

        _lastBackPressedAt = null;
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: _ShellTheme.background,
        drawer: isCompact ? Drawer(width: 264, child: sidebar(true)) : null,
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              if (!isCompact) sidebar(!isRailOnly),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(
                      showMenuButton: isCompact,
                      currentRoute: currentRoute,
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 1600),
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: isCompact ? 8 : 32,
                            vertical: isCompact ? 16 : 28,
                          ),
                          child: child,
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
    );
  }
}

String _roleLabel(UserRole? role) {
  return switch (role) {
    UserRole.superAdmin => 'Super Admin',
    UserRole.academyAdmin => 'Academy Admin',
    UserRole.teacher => 'Teacher',
    UserRole.student => 'Student',
    UserRole.firmStaff => 'Firm Staff',
    null => 'User',
  };
}

bool _isSelected(String itemRoute, String current) =>
    current == itemRoute || current.startsWith('$itemRoute/');

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    const size = 38.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: _ShellTheme.gradient,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: _ShellTheme.primary.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: Image.asset(
          'assets/images/rolex_academy_logo.jpg',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.school_rounded,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.currentRoute,
    required this.expanded,
    required this.subtitle,
    required this.roleLabel,
  });

  final List<NavItem> items;
  final String currentRoute;
  final bool expanded;
  final String subtitle;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final width = expanded ? 264.0 : 72.0;

    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: _ShellTheme.border)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 72,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: expanded ? 20 : 0),
                child: expanded
                    ? Row(
                        children: [
                          const _BrandMark(),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'THE ROLEX ACADEMY',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: jakarta(
                                    textTheme.titleMedium?.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                      color: _ShellTheme.navy,
                                    ),
                                  ),
                                ),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: _ShellTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : const Center(child: _BrandMark()),
              ),
            ),
            const Divider(height: 1, color: _ShellTheme.border),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: Text(
                  'Main menu',
                  style: textTheme.labelMedium?.copyWith(
                    color: _ShellTheme.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 10),
                children: [
                  for (final item in items)
                    _NavTile(
                      item: item,
                      expanded: expanded,
                      selected: _isSelected(item.route, currentRoute),
                    ),
                ],
              ),
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: _ShellTheme.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _ShellTheme.border),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 8,
                        height: 8,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xFF13B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Signed in as $roleLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelMedium?.copyWith(
                            color: _ShellTheme.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.expanded,
    required this.selected,
  });

  final NavItem item;
  final bool expanded;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fg = selected ? _ShellTheme.darkTeal : _ShellTheme.muted;

    final tile = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? _ShellTheme.mint : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(
            color: selected ? _ShellTheme.border : Colors.transparent,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          hoverColor: _ShellTheme.background,
          onTap: () {
            if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
              Navigator.of(context).pop();
            }
            context.go(item.route);
          },
          child: SizedBox(
            height: 44,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Icon(item.icon, size: 20, color: fg),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.label,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: selected ? _ShellTheme.darkTeal : _ShellTheme.navy,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (selected)
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: _ShellTheme.primary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      _ShellTheme.primary.withValues(alpha: 0.35),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  )
                : Center(child: Icon(item.icon, size: 22, color: fg)),
          ),
        ),
      ),
    );

    if (!expanded) return Tooltip(message: item.label, child: tile);
    return tile;
  }
}

String _pageTitleFor(String currentRoute) {
  if (currentRoute == '/dashboard') return 'My Courses';
  for (final item in kAllNavItems) {
    if (_isSelected(item.route, currentRoute)) return item.label;
  }
  return 'Academy';
}

class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.showMenuButton,
    required this.currentRoute,
  });

  final bool showMenuButton;
  final String currentRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final compact = width < 430;
    final roleLabel = _roleLabel(session.role);
    final initial = roleLabel.substring(0, 1).toUpperCase();
    final pageTitle = _pageTitleFor(currentRoute);

    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 20),
      decoration: const BoxDecoration(
        gradient: _ShellTheme.gradient,
        border: Border(bottom: BorderSide(color: Color(0x3300FFFF))),
      ),
      child: Row(
        children: [
          if (showMenuButton) ...[
            Builder(
              builder: (drawerContext) => IconButton(
                tooltip: 'Open navigation menu',
                color: Colors.white,
                icon: const Icon(Icons.menu_rounded),
                onPressed: () => Scaffold.of(drawerContext).openDrawer(),
                visualDensity: VisualDensity.compact,
              ),
            ),
            if (!compact) const SizedBox(width: 4),
          ],
          if (currentRoute != '/dashboard') ...[
            IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
              color: Colors.white,
              visualDensity: VisualDensity.compact,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/dashboard');
                }
              },
            ),
            if (!compact) const SizedBox(width: 2),
          ],
          SizedBox(
            width: compact ? 42 : 50,
            height: compact ? 42 : 50,
            child: const FittedBox(
              fit: BoxFit.contain,
              child: _BrandMark(),
            ),
          ),
          SizedBox(width: compact ? 8 : 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'THE ROLEX ACADEMY',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: jakarta(
                    TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 13 : 16,
                      letterSpacing: -0.15,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  pageTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xDFFFFFFF),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if ((session.firmUuid ?? '').isNotEmpty) ...[
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => context.push('/notifications'),
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.notifications_none_rounded,
                size: compact ? 21 : 23,
              ),
              color: Colors.white,
            ),
            SizedBox(width: compact ? 3 : 10),
          ],
          if (wide)
            Container(
              width: 1,
              height: 28,
              margin: const EdgeInsets.symmetric(horizontal: 14),
              color: Colors.white30,
            )
          else
            SizedBox(width: compact ? 4 : 10),
          PopupMenuButton<String>(
            tooltip: 'Account and logout',
            offset: const Offset(0, 52),
            color: Colors.white,
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: _ShellTheme.border),
            ),
            onSelected: (value) async {
              if (value == 'profile') {
                context.go('/super-admin/profile');
                return;
              }
              if (value != 'logout') return;

              final confirm = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  icon: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF1F2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: Color(0xFFBE123C),
                    ),
                  ),
                  title: const Text(
                    'Log out?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _ShellTheme.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  content: const Text(
                    'Are you sure you want to log out of THE ROLEX ACADEMY?',
                    textAlign: TextAlign.center,
                  ),
                  actionsAlignment: MainAxisAlignment.center,
                  actions: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ShellTheme.darkTeal,
                        side: const BorderSide(color: _ShellTheme.border),
                      ),
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton.icon(
                      icon: const Icon(Icons.logout_rounded, size: 17),
                      label: const Text('Log out'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFBE123C),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(dialogContext, true),
                    ),
                  ],
                ),
              );

              if (confirm != true || !context.mounted) return;
              try {
                await ref.read(sessionControllerProvider.notifier).logout();
              } on ApiException catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error.message)),
                  );
                }
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                height: 60,
                child: Row(
                  children: [
                    _AccountAvatar(initial: initial, size: 36),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            roleLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _ShellTheme.navy,
                            ),
                          ),
                          const Text(
                            'Signed in',
                            style: TextStyle(
                              fontSize: 11,
                              color: _ShellTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 12),
              if (session.role == UserRole.superAdmin)
                const PopupMenuItem<String>(
                  value: 'profile',
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        color: _ShellTheme.primary,
                        size: 19,
                      ),
                      SizedBox(width: 12),
                      Text(
                        'My profile',
                        style: TextStyle(color: _ShellTheme.navy),
                      ),
                    ],
                  ),
                ),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 19,
                      color: Color(0xFFBE123C),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Log out',
                      style: TextStyle(
                        color: Color(0xFFBE123C),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _AccountAvatar(initial: initial),
                  if (wide) ...[
                    const SizedBox(width: 12),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          roleLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: Text(
                            cleanFirmName(session.firmName),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.expand_more_rounded,
                      size: 20,
                      color: Colors.white70,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountAvatar extends StatelessWidget {
  const _AccountAvatar({required this.initial, this.size = 42});

  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF008C95), Color(0xFF20BDB5)],
              ),
              borderRadius: BorderRadius.circular(size * 0.30),
              border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
              boxShadow: [
                BoxShadow(
                  color: _ShellTheme.primary.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Text(
              initial,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.4,
              ),
            ),
          ),
          Positioned(
            bottom: -2,
            right: -2,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFF13B981),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.2),
              ),
            ),
          ),
        ],
      );
}
