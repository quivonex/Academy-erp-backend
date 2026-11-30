import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/brand_utils.dart';
import 'widgets/student_ui.dart';

class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({
    super.key,
    required this.child,
    required this.location,
  });

  final Widget child;
  final String location;

  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  DateTime? _lastExitBackPress;
  String? _lastLocation;

  void _handleExitBack(BuildContext context) {
    final now = DateTime.now();
    final previous = _lastExitBackPress;
    final messenger = ScaffoldMessenger.of(context);

    if (previous != null &&
        now.difference(previous) < const Duration(seconds: 2)) {
      _lastExitBackPress = null;
      messenger.hideCurrentSnackBar();
      SystemNavigator.pop();
      return;
    }

    _lastExitBackPress = now;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text(
          'Press back again to exit',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 14),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF303030),
        elevation: 2,
        width: 240,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
      ),
    );
  }


  Widget _quickAccessTile(BuildContext context, String value, String label,
      IconData icon, Color background, Color foreground) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pop(context, value),
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: foreground, size: 22),
              ),
              const SizedBox(height: 5),
              Flexible(child: Text(label, textAlign: TextAlign.center, maxLines: 2,
                  overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF12343D), fontSize: 12, fontWeight: FontWeight.w600))),
            ],
          ),
        ),
      ),
    );
  }

  String? _backFallbackFor(String route) {
    if (route.startsWith('/student/course-payment/')) {
      return '/student/courses';
    }

    if (route.startsWith('/student/courses/')) {
      return '/student/courses';
    }

    if (route.startsWith('/student/live-classes/')) {
      return '/student/live-classes';
    }

    if (route.startsWith('/student/assignments/') &&
        route.endsWith('/result')) {
      return route.substring(
        0,
        route.length - '/result'.length,
      );
    }

    if (route.startsWith('/student/materials/') ||
        route.startsWith('/student/assignments/')) {
      return '/student/courses';
    }

    if (route.startsWith('/student/fees') ||
        route.startsWith('/student/notifications') ||
        route.startsWith('/student/certificates')) {
      return '/student/courses';
    }

    return null;
  }

  String _titleFor(String route) {
    if (route.startsWith('/student/certificates')) {
      return 'Certificates';
    }

    if (route.startsWith('/student/notifications')) {
      return 'Notifications';
    }

    if (route.startsWith('/student/fees')) {
      return 'My Fees';
    }

    if (route.startsWith('/student/course-payment/')) {
      return 'Fees & Enrollment';
    }

    if (route.startsWith('/student/profile')) {
      return 'Profile';
    }

    if (route.startsWith('/student/live-classes/')) {
      return 'Live Class';
    }

    if (route.startsWith('/student/live-classes')) {
      return 'Live Classes';
    }

    if (route.startsWith('/student/materials/')) {
      return 'Study Material';
    }

    if (route.startsWith('/student/assignments/') &&
        route.endsWith('/result')) {
      return 'Result';
    }

    if (route.startsWith('/student/assignments/')) {
      return 'Assignment';
    }

    if (route.startsWith('/student/courses/')) {
      return 'Course';
    }

    return 'My Courses';
  }
  //

  @override
  Widget build(BuildContext context) {

    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);

    final router = GoRouter.of(context);

    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) {
        // Read the active route from the navigation stack.
        final configuration = router.routerDelegate.currentConfiguration;
        final currentLocation = configuration.matches.isNotEmpty
            ? configuration.last.matchedLocation
            : Uri.parse(widget.location).path;

        if (_lastLocation != currentLocation) {
          _lastExitBackPress = null;
          _lastLocation = currentLocation;
        }

        final backFallback = _backFallbackFor(currentLocation);
        final pageTitle = _titleFor(currentLocation);

        final isCustomHeader =
            currentLocation == '/student/live-classes' ||
                currentLocation == '/student/profile' ||
                currentLocation == '/student/certificates' ||
                currentLocation == '/student/fees' ||
                currentLocation == '/student/notifications' ||
                currentLocation.startsWith('/student/courses/') ||
                currentLocation.startsWith('/student/materials/');


        final selected = currentLocation.startsWith('/student/profile')
            ? 3
            : currentLocation.startsWith('/student/live-classes')
            ? 2
            : 1;

        // Handle system back only on the five student root screens.
        const systemBackToCoursesRoutes = <String>{
          '/student/live-classes',
          '/student/profile',
          '/student/notifications',
          '/student/fees',
          '/student/certificates',
        };
        final shouldReturnToCourses =
            systemBackToCoursesRoutes.contains(currentLocation) &&
                !router.canPop();

        final shouldConfirmExit =
            currentLocation == '/student/courses' && !router.canPop();

        return PopScope<Object?>(
          canPop: !shouldReturnToCourses && !shouldConfirmExit,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (shouldReturnToCourses) {
              _lastExitBackPress = null;
              router.go('/student/courses');
            } else if (shouldConfirmExit) {
              _handleExitBack(context);
            }
          },
          child: Scaffold(
            backgroundColor: colors.canvas,
            appBar: AppBar(
              toolbarHeight: 68,
              // leadingWidth: backFallback == null ? 68 : 56,
              // change by akanksha
              leadingWidth: isCustomHeader
                  ? (currentLocation == '/student/courses' ? 68: 125)
                  : backFallback == null
                  ? 68
                  : 56,
              //titleSpacing: backFallback == null ? 4 : 0,
              titleSpacing: isCustomHeader
                  ? 0
                  : backFallback == null
                  ? 10
                  : 0,


              leading: isCustomHeader
                  ? Row(
                children: [
                  if (currentLocation != '/student/courses') ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 3),
                      child: Container(
                        width: 42,
                        height: 42,


                        decoration: BoxDecoration(
                          color: colors.primaryTonal,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: colors.primary.withValues(alpha: 0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),

                        child: InkWell(
                          borderRadius: BorderRadius.circular(50),

                          onTap: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(backFallback ?? '/student/courses');
                            }
                          },

                          child:  Align(
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.chevron_left_rounded,
                                size: 42,

                                color: colors.primary,
                              )
                          ),

                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Container(
                      width: 1,
                      height: 48,
                      color: colors.borderSubtle,
                    ),

                    const SizedBox(width: 11),
                  ],

                  const AcademyMark(size: 42),

                  const SizedBox(width: 10),
                ],
              )
                  : backFallback == null
                  ? const Padding(
                padding: EdgeInsets.only(left: 16),
                child: Center(
                  child: AcademyMark(size: 40),
                ),
              )

                  : IconButton(
                tooltip: 'Back',
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: colors.primary,
                ),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(backFallback);
                  }
                },
              ),

              title: isCustomHeader
                  ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    cleanFirmName(session.firmName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  Text(
                    pageTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
                  : StudentBarTitle(
                eyebrow: cleanFirmName(session.firmName),
                title: pageTitle,
              ),
              //
              actions: [
                IconButton(
                  tooltip: 'Notifications',
                  icon: Icon(
                    currentLocation.startsWith('/student/notifications')
                        ? Icons.notifications_rounded
                        : Icons.notifications_outlined,
                    color:
                    currentLocation.startsWith('/student/notifications')
                        ? colors.primary
                        : colors.textPrimary,
                  ),
                  onPressed: () {
                    if (!currentLocation.startsWith('/student/notifications')) {
                      context.go('/student/notifications');
                    }
                  },
                ),
                IconButton(
                  tooltip: 'Quick Access',
                  icon: Icon(Icons.layers_outlined, color: colors.primary),
                  onPressed: () async {
                    final value = await showGeneralDialog<String>(
                      context: context,
                      barrierDismissible: true,
                      barrierLabel: 'Close quick access',
                      barrierColor: Colors.black38,
                      transitionDuration: const Duration(milliseconds: 250),
                      transitionBuilder: (context, animation, secondary, child) =>
                          SlideTransition(
                            position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
                                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                            child: child,
                          ),
                      pageBuilder: (dialogContext, _, __) => SafeArea(
                        child: Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 68, 12, 12),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 340),
                              child: Material(
                                color: const Color(0xFFC5E8E5),
                                borderRadius: BorderRadius.circular(22),
                                clipBehavior: Clip.antiAlias,
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Row(children: [
                                        const Expanded(child: Text('Quick Access', style: TextStyle(color: Color(0xFF006D77), fontSize: 20, fontWeight: FontWeight.bold))),
                                        IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(dialogContext), icon: const Icon(Icons.close, color: Color(0xFF006D77))),
                                      ]),
                                      Text(cleanFirmName(session.firmName), style: const TextStyle(color: Color(0xFF527478))),
                                      const SizedBox(height: 14),
                                      GridView.count(
                                        crossAxisCount: 2,
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        mainAxisSpacing: 10,
                                        crossAxisSpacing: 10,
                                        childAspectRatio: 1.35,
                                        children: [
                                          _quickAccessTile(dialogContext, 'courses', 'My Courses', Icons.menu_book_outlined, const Color(0xFFDFF6F3), const Color(0xFF008C95)),
                                          _quickAccessTile(dialogContext, 'fees', 'My Fees', Icons.receipt_long_outlined, const Color(0xFFFFF1D9), const Color(0xFFB7791F)),
                                          _quickAccessTile(dialogContext, 'certificates', 'Certificates', Icons.workspace_premium_outlined, const Color(0xFFEDE9FE), const Color(0xFF7C3AED)),
                                          _quickAccessTile(dialogContext, 'notifications', 'Notifications', Icons.notifications_outlined, const Color(0xFFFFE4E6), const Color(0xFFE11D48)),
                                          _quickAccessTile(dialogContext, 'live-classes', 'Live Classes', Icons.video_camera_front_outlined, const Color(0xFFE0F2FE), const Color(0xFF0284C7)),
                                          _quickAccessTile(dialogContext, 'profile', 'Profile', Icons.person_outline_rounded, const Color(0xFFDFF6F3), const Color(0xFF006D77)),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      TextButton.icon(
                                        onPressed: () => Navigator.pop(dialogContext, 'logout'),
                                        icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
                                        label: const Text('Log out', style: TextStyle(color: Color(0xFFDC2626))),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                    if (value == null || !context.mounted) return;
                    switch (value) {
                      case 'courses':
                        context.go('/student/courses');
                        return;
                      case 'fees':
                        context.go('/student/fees');
                        return;
                      case 'certificates':
                        context.go('/student/certificates');
                        return;
                      case 'notifications':
                        context.go('/student/notifications');
                        return;
                      case 'live-classes':
                        context.go('/student/live-classes');
                        return;
                      case 'profile':
                        context.go('/student/profile');
                        return;
                      case 'logout':
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Log out?'),
                            content: const Text(
                              'Are you sure you want to log out of THE ROLEX ACADEMY?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.danger,
                                ),
                                onPressed: () => Navigator.pop(dialogContext, true),
                                child: const Text('Log out'),
                              ),
                            ],
                          ),
                        );

                        if (confirm != true || !context.mounted) return;

                        try {
                          await ref
                              .read(sessionControllerProvider.notifier)
                              .logout();
                        } catch (error) {
                          if (!context.mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                error is ApiException
                                    ? error.message
                                    : 'Could not log out. Please retry.',
                              ),
                            ),
                          );
                        }
                        return;
                    }
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    right: 16,
                    left: 2,
                  ),
                  child: Center(
                    child: Tooltip(
                      message: 'Profile',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          context.go('/student/profile');
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: selected == 3
                                ? colors.primaryTonal
                                : colors.primaryDeep,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            size: 22,
                            color: selected == 3
                                ? colors.primary
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: widget.child ,
            bottomNavigationBar: StudentBottomNav(
              selectedIndex: selected,
            ),
          ),
        );
      },
    );
  }
}
