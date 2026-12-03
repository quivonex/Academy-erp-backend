import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/session_controller.dart';
import '../../../core/session/user_role.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/brand_utils.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/dashboard_repository.dart';

// Rolex Academy Teal + Aqua + Mint palette. Scoped to this screen only.
class _DashboardPalette {
  static const navy = Color(0xFF173D36);
  static const teal = Color(0xFF009E87);
  static const background = Color(0xFFF0FAF5);
  static const white = Color(0xFFFFFFFF);
  static const aqua = Color(0xFF25C4A4);
  static const darkTeal = Color(0xFF007D69);
  static const lightMint = Color(0xFFDDF8EB);

  static ThemeData apply(BuildContext context) {
    final base = Theme.of(context);
    final c = context.colors;
    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(fontSize: 22, fontWeight: FontWeight.w800, color: navy),
        titleLarge: base.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w700, color: navy),
        titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: navy),
        titleSmall: base.textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: navy),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.35, color: navy),
        bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 12, height: 1.35, color: const Color(0xFF58786F)),
        labelMedium: base.textTheme.labelMedium?.copyWith(fontSize: 13, color: navy),
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: teal,
        primary: teal,
        secondary: aqua,
        surface: white,
      ),
      extensions: <ThemeExtension<dynamic>>[
        c.copyWith(
          canvas: background,
          surface: white,
          borderSubtle: const Color(0xFFCBEBDD),
          textPrimary: navy,
          textMuted: const Color(0xFF58786F),
          textSubtle: const Color(0xFF78988C),
          primary: teal,
          primaryHover: const Color(0xFF008874),
          primaryDeep: darkTeal,
          primaryTonal: lightMint,
          primaryTonalBorder: const Color(0xFFB6E8D7),
          secondary: aqua,
          accentPurple: teal,
          info: teal,
          infoBg: const Color(0xFFE6F9EE),
        ),
      ],
    );
  }
}

final superAdminDashboardSummaryProvider =
FutureProvider.autoDispose<SuperAdminDashboardSummary>((ref) {
  return ref.watch(dashboardRepositoryProvider).superAdminSummary();
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);

    if (session.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (session.role == UserRole.superAdmin) {
      return Theme(
        data: _DashboardPalette.apply(context),
        child: const _SuperAdminDashboard(),
      );
    }

    if ((session.role != UserRole.academyAdmin &&
        session.role != UserRole.firmStaff) ||
        (session.firmUuid ?? '').isEmpty) {
      return const _DashboardMessage(
        icon: Icons.lock_outline_rounded,
        title: 'Dashboard unavailable',
        message: 'Please sign in with an academy admin account.',
      );
    }

    return Theme(
      data: _DashboardPalette.apply(context),
      child: _AcademyDashboard(
        key: ValueKey('${session.userUuid}_${session.firmUuid}'),
        academyName: cleanFirmName(session.firmName),
      ),
    );
  }
}

class _AcademyDashboard extends ConsumerStatefulWidget {
  const _AcademyDashboard({super.key, required this.academyName});

  final String academyName;

  @override
  ConsumerState<_AcademyDashboard> createState() => _AcademyDashboardState();
}

class _AcademyDashboardState extends ConsumerState<_AcademyDashboard> {
  late Future<DashboardSummary> _summaryFuture;
  bool _refreshing = false;

  DashboardRepository get _repository =>
      ref.read(dashboardRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _summaryFuture = _repository.summary();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;

    setState(() {
      _refreshing = true;
      _summaryFuture = _repository.summary();
    });

    try {
      await _summaryFuture;
    } catch (_) {
// Error is shown inside FutureBuilder.
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  void _open(String route) {
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<DashboardSummary>(
        future: _summaryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 100),
                _DashboardMessage(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load dashboard',
                  message: 'Check your internet connection and try again.',
                  actionLabel: 'Retry',
                  onAction: _refresh,
                ),
              ],
            );
          }

          final summary = snapshot.data;
          if (summary == null) {
            return const _DashboardMessage(
              icon: Icons.dashboard_outlined,
              title: 'Dashboard unavailable',
              message: 'No dashboard data was received.',
            );
          }

          final students = summary.metricFor('Students');
          final teachers = summary.metricFor('Teachers');
          final courses = summary.metricFor('Courses');
          final enrollments = summary.metricFor('Enrollments');

          final totalPaid = summary.metricFor('Total paid');
          final pendingBalance = summary.metricFor('Pending balance');
          final monthCollection =
          summary.metricFor('Collected since month start');

          final pendingGrading = summary.metricFor('Pending grading');
          final upcomingClasses = summary.metricFor('Upcoming classes');
          final liveNow = summary.metricFor('Live now');

          return _CenteredList(
            maxWidth: 1400,
            children: [
              _HeroSection(
                academyName: widget.academyName,
                students: students.text,
                onRefresh: _refresh,
                refreshing: _refreshing,
              ),
              const SizedBox(height: 24),

// Quick Actions redesigned to match the selected Rolex Academy reference.
              const _QuickActionsHeader(),
              const SizedBox(height: 8),
              _ResponsiveGrid(
                phoneColumns: 2,
                tabletColumns: 2,
                desktopColumns: 3,
                gap: 10,
                children: [
                  _QuickActionChip(
                    label: 'Add Student',
                    subtitle: 'Enroll a new student',
                    icon: Icons.person_add_alt_1_outlined,
                    iconColor: const Color(0xFF009E87),
                    iconBg: const Color(0xFFDDF8EB),
                    waveColor: const Color(0xFF25C4A4),
                    onTap: () => _open('/students'),
                  ),
                  _QuickActionChip(
                    label: 'Register Faculty',
                    subtitle: 'Add faculty member',
                    icon: Icons.badge_outlined,
                    iconColor: const Color(0xFF5360B9),
                    iconBg: const Color(0xFFEEEEFF),
                    waveColor: const Color(0xFF25C4A4),
                    onTap: () => _open('/teachers'),
                  ),
                  _QuickActionChip(
                    label: 'Collect Fee',
                    subtitle: 'Receive & manage fees',
                    icon: Icons.currency_rupee_rounded,
                    iconColor: const Color(0xFFD98914),
                    iconBg: const Color(0xFFFFF0D9),
                    waveColor: const Color(0xFFFFB547),
                    onTap: () => _open('/fees'),
                  ),
                  _QuickActionChip(
                    label: 'Create Course',
                    subtitle: 'Add new course',
                    icon: Icons.menu_book_outlined,
                    iconColor: const Color(0xFF009E87),
                    iconBg: const Color(0xFFDDF8EB),
                    waveColor: const Color(0xFF3ACE9F),
                    onTap: () => _open('/courses'),
                  ),
                  _QuickActionChip(
                    label: 'Schedule Class',
                    subtitle: 'Plan your classes',
                    icon: Icons.calendar_month_outlined,
                    iconColor: const Color(0xFF7058B2),
                    iconBg: const Color(0xFFF0EAFE),
                    waveColor: const Color(0xFFAD9AF1),
                    onTap: () => _open('/live-classes'),
                  ),
                  _QuickActionChip(
                    label: 'Upload Material',
                    subtitle: 'Share study material',
                    icon: Icons.upload_file_outlined,
                    iconColor: const Color(0xFF1474B7),
                    iconBg: const Color(0xFFDFEFFD),
                    waveColor: const Color(0xFF2D9FDE),
                    onTap: () => _open('/materials'),
                  ),
                ],
              ),

              const SizedBox(height: 26),

// Academy overview 2x2 / responsive grid
              const _PremiumSectionHeading(
                title: 'Academy Overview',
                subtitle: 'Your academy at a glance',
                icon: Icons.grid_view_rounded,
                accent: Color(0xFF009E87),
                iconBackground: Color(0xFFDDF8EB),
              ),
              const SizedBox(height: 12),
              _ResponsiveGrid(
                phoneColumns: 2,
                tabletColumns: 2,
                desktopColumns: 4,
                gap: 12,
                children: [
                  _MetricCard(
                    label: 'Students',
                    value: students.text,
                    caption: students.caption ?? 'Registered students',
                    icon: Icons.school_outlined,
                    color: colors.primary,
                    onTap: () => _open('/students'),
                  ),
                  _MetricCard(
                    label: 'Teachers',
                    value: teachers.text,
                    caption: teachers.caption ?? 'Active teaching staff',
                    icon: Icons.badge_outlined,
                    color: colors.secondary,
                    onTap: () => _open('/teachers'),
                  ),
                  _MetricCard(
                    label: 'Courses',
                    value: courses.text,
                    caption: courses.caption ?? 'Active courses',
                    icon: Icons.menu_book_outlined,
                    color: colors.info,
                    onTap: () => _open('/courses'),
                  ),
                  _MetricCard(
                    label: 'Enrollments',
                    value: enrollments.text,
                    caption: 'Course allocations',
                    icon: Icons.how_to_reg_outlined,
                    color: colors.success,
                    onTap: () => _open('/enrollments'),
                  ),
                ],
              ),

              const SizedBox(height: 28),

// Needs attention stacked list cards
              const _PremiumSectionHeading(
                title: 'Needs Attention',
                subtitle: 'Important updates & pending tasks',
                icon: Icons.warning_amber_rounded,
                accent: Color(0xFFD97706),
                iconBackground: Color(0xFFFFF0D9),
                trailing: 'Review',
              ),
              const SizedBox(height: 12),
              Column(
                children: [
                  _AttentionCard(
                    title: 'Pending Grading',
                    value: pendingGrading.text,
                    message: 'Student submissions need review.',
                    icon: Icons.warning_amber_rounded,
                    background: colors.surface,
                    foreground: colors.warning,
                    iconBg: colors.warningBg,
                    onTap: () => _open('/assignments'),
                  ),
                  const SizedBox(height: 10),
                  _AttentionCard(
                    title: 'Pending Fee Balance',
                    value: pendingBalance.text,
                    message: 'Fees still awaiting collection.',
                    icon: Icons.account_balance_wallet_outlined,
                    background: colors.surface,
                    foreground: colors.danger,
                    iconBg: colors.dangerBg,
                    onTap: () => _open('/fees'),
                  ),
                  const SizedBox(height: 10),
                  _AttentionCard(
                    title: 'Upcoming Classes',
                    value: upcomingClasses.text,
                    message: '${liveNow.text} currently live class(es).',
                    icon: Icons.videocam_outlined,
                    background: colors.surface,
                    foreground: colors.info,
                    iconBg: colors.infoBg,
                    onTap: () => _open('/live-classes'),
                  ),
                ],
              ),

              const SizedBox(height: 24),

// Financial overview
              const _PremiumSectionHeading(
                title: 'Financial Overview',
                subtitle: 'Track payments & fee collection',
                icon: Icons.account_balance_wallet_outlined,
                accent: Color(0xFF237FCC),
                iconBackground: Color(0xFFE2F2FF),
              ),
              const SizedBox(height: 12),
              AdminCard(
                padding: const EdgeInsets.all(20),
                child: _ResponsiveGrid(
                  phoneColumns: 1,
                  tabletColumns: 3,
                  desktopColumns: 3,
                  gap: 14,
                  children: [
                    _FinanceValue(
                      label: 'Collected this month',
                      value: monthCollection.text,
                      icon: Icons.trending_up_rounded,
                      color: colors.success,
                    ),
                    _FinanceValue(
                      label: 'Total Paid',
                      value: totalPaid.text,
                      icon: Icons.payments_outlined,
                      color: colors.primary,
                    ),
                    _FinanceValue(
                      label: 'Pending Balance',
                      value: pendingBalance.text,
                      icon: Icons.warning_amber_rounded,
                      color: colors.warning,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

// Recent activity card matching screenshot
              _RecentActivitySection(
                academyName: widget.academyName,
                onViewAll: () => _open('/notifications'),
              ),

              const SizedBox(height: 16),

// Weekly Attendance Trend chart card matching screenshot
              const _WeeklyAttendanceCard(),
            ],
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SUPER ADMIN DASHBOARD
// ═══════════════════════════════════════════════════════════════════════════════

class _SuperAdminDashboard extends ConsumerWidget {
  const _SuperAdminDashboard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final summaryState = ref.watch(superAdminDashboardSummaryProvider);

    void refresh() {
      ref.invalidate(superAdminDashboardSummaryProvider);
    }

    return RefreshIndicator(
      onRefresh: () async {
        refresh();
        await ref.read(superAdminDashboardSummaryProvider.future);
      },
      child: summaryState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            _DashboardMessage(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load dashboard',
              message: 'Check your internet connection and try again.',
              actionLabel: 'Retry',
              onAction: refresh,
            ),
          ],
        ),
        data: (summary) => _CenteredList(
          maxWidth: 1400,
          children: [
            _HeroSection(
              academyName: 'Platform Administration',
              students: '${summary.totalFirms} Academies',
              onRefresh: refresh,
              refreshing: summaryState.isLoading,
              superAdmin: true,
            ),
            const SizedBox(height: 24),
            _OverviewLabel(
              title: 'System Overview',
              onRefresh: refresh,
            ),
            const SizedBox(height: 12),
            _ResponsiveGrid(
              phoneColumns: 2,
              tabletColumns: 2,
              desktopColumns: 4,
              children: [
                _MetricCard(
                  label: 'Academies',
                  value: summary.totalFirms.toString(),
                  caption: '${summary.activeFirms} Currently Active',
                  icon: Icons.apartment_outlined,
                  color: colors.primary,
                  onTap: () => context.go('/firms'),
                ),
                _MetricCard(
                  label: 'Students',
                  value: summary.totalStudents.toString(),
                  caption: '${summary.activeStudents} Active Students',
                  icon: Icons.school_outlined,
                  color: colors.secondary,
                  onTap: () => context.go('/firms'),
                ),
                _MetricCard(
                  label: 'Courses',
                  value: summary.totalCourses.toString(),
                  caption: '${summary.activeCourses} Active Courses',
                  icon: Icons.menu_book_outlined,
                  color: colors.primary,
                  onTap: () => context.go('/firms'),
                ),
                _MetricCard(
                  label: 'Enrollments',
                  value: summary.totalEnrollments.toString(),
                  caption: '${summary.activeEnrollments} Active Enrollments',
                  icon: Icons.how_to_reg_outlined,
                  color: colors.info,
                  onTap: () => context.go('/firms'),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const _SectionTitle(
              title: 'Platform Actions',
              subtitle: 'Tenant and administrator controls',
            ),
            const SizedBox(height: 12),
            _ResponsiveGrid(
              phoneColumns: 1,
              tabletColumns: 2,
              desktopColumns: 2,
              gap: 12,
              children: [
                _PlatformActionTile(
                  title: 'Manage Academies',
                  subtitle: 'View, configure & monitor active tenant firms',
                  icon: Icons.business_outlined,
                  onTap: () => context.go('/firms'),
                ),
                _PlatformActionTile(
                  title: 'Manage Firm Admins',
                  subtitle: 'Assign roles, credentials & permissions',
                  icon: Icons.manage_accounts_outlined,
                  onTap: () => context.go('/firm-admins'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Center(child: _SignedInPill(label: 'Super Admin')),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// HERO & SECTION COMPONENTS (Matching Screen Design)
// ═══════════════════════════════════════════════════════════════════════════════

// Section titles sit directly on the mint dashboard background, without cards.
class _CleanSectionHeading extends StatelessWidget {
  const _CleanSectionHeading({required this.title, required this.subtitle,
    this.trailing, this.onTrailingTap});

  final String title, subtitle;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, children: [
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, height: 1.2,
                    color: Color(0xFF173D36), fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, height: 1.3,
                    color: Color(0xFF58786F))),
          ])),
      if (trailing != null) ...[
        const SizedBox(width: 8),
        onTrailingTap != null
            ? TextButton(onPressed: onTrailingTap,
            child: Text(trailing!, style: const TextStyle(fontSize: 13,
                color: Color(0xFF009E87), fontWeight: FontWeight.w700)))
            : Text(trailing!, style: const TextStyle(fontSize: 12,
            color: Color(0xFFB87922), fontWeight: FontWeight.w700)),
      ],
    ]);
  }
}

class _PremiumSectionHeading extends StatelessWidget {
  const _PremiumSectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.iconBackground,
    this.trailing,
    this.onTrailingTap,
  });

  final String title, subtitle;
  final IconData icon;
  final Color accent, iconBackground;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 390;

    final action = trailing == null ? null : Material(
      color: accent.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTrailingTap,
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(trailing!, style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w700)),
            if (onTrailingTap != null) ...[
              const SizedBox(width: 3),
              Icon(Icons.chevron_right_rounded, size: 16, color: accent),
            ],
          ]),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(
            width: compact ? 43 : 50,
            height: compact ? 43 : 50,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent, size: compact ? 23 : 26),
          ),
          const SizedBox(width: 9),
          Container(height: 35, width: 2.5,
              decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(8))),
          const SizedBox(width: 9),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(color: const Color(0xFF173D36),
                    fontWeight: FontWeight.w800, fontSize: compact ? 16 : 18, height: 1.15)),
            const SizedBox(height: 4),
            Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: const Color(0xFF58786F),
                    fontSize: 12, height: 1.3)),
          ])),
          if (action != null) ...[const SizedBox(width: 6), action],
        ]),
        const SizedBox(height: 12),
        Container(height: 3, width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(colors: [accent, accent.withValues(alpha: 0.24), accent.withValues(alpha: 0.0)]),
            )),
      ]),
    );
  }
}

class _SectionHeaderRow extends StatelessWidget {
  const _SectionHeaderRow({
    required this.title,
    this.trailing,
    this.trailingColor,
    this.trailingBold = false,
    this.showDot = false,
    this.onTrailingTap,
  });

  final String title;
  final String? trailing;
  final Color? trailingColor;
  final bool trailingBold;
  final bool showDot;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final effectiveTrailingColor = trailingColor ?? colors.textMuted;
    final textTheme = Theme.of(context).textTheme;

    Widget trailingWidget = const SizedBox.shrink();
    if (trailing != null) {
      trailingWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: effectiveTrailingColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            trailing!,
            style: textTheme.labelMedium?.copyWith(
              color: effectiveTrailingColor,
              fontWeight: trailingBold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      );

      if (onTrailingTap != null) {
        trailingWidget = InkWell(
          onTap: onTrailingTap,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: trailingWidget,
          ),
        );
      }
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
              fontSize: 20,
              letterSpacing: -0.3,
            ),
          ),
        ),
        trailingWidget,
      ],
    );
  }
}


class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
            fontSize: 20,
            letterSpacing: -0.3,
            height: 1.3,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}




class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.academyName,
    required this.students,
    required this.onRefresh,
    required this.refreshing,
    this.superAdmin = false,
  });

  final String academyName;
  final String students;
  final VoidCallback onRefresh;
  final bool refreshing;
  final bool superAdmin;

  static const Color navy = Color(0xFF173D36);
  static const Color teal = Color(0xFF009E87);

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.sizeOf(context).width < 600;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF007D69),
            Color(0xFF009E87),
            Color(0xFF25C4A4),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: teal.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -65,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            right: -25,
            bottom: -85,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 25,
                ),
              ),
            ),
          ),
          Positioned(
            right: -12,
            bottom: 10,
            child: IgnorePointer(
              child: Icon(
                Icons.school_rounded,
                size: isPhone ? 115 : 170,
                color: Colors.white.withValues(alpha: 0.11),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isPhone ? 13 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.waving_hand_rounded,
                              color: Color(0xFFFFD166),
                              size: 15,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Welcome Back',
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(30),
                      child: InkWell(
                        onTap: refreshing ? null : onRefresh,
                        borderRadius: BorderRadius.circular(30),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (refreshing)
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.refresh_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              const SizedBox(width: 5),
                              Text(
                                refreshing ? 'Refreshing' : 'Refresh',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  academyName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: isPhone ? 19 : 26,
                    letterSpacing: -0.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  superAdmin
                      ? 'Manage academies, students, courses and administrators from one place.'
                      : '$students students are currently active in your academy.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.86),
                    height: 1.35,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFFB8FFDB),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          superAdmin
                              ? '$students registered'
                              : 'Academy Dashboard',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                          ),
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
    );
  }
}



// Quick Actions header with the bundled education illustration.
class _QuickActionsHeader extends StatelessWidget {
  const _QuickActionsHeader();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 400;
      return Container(
        height: compact ? 102 : 135,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFFF0FAF5), Color(0xFFE4F9EF), Color(0xFFC4F2DC)],
          ),
        ),
        child: Stack(children: [
          Positioned(top: -80, right: -44,
              child: Container(width: compact ? 150 : 250, height: compact ? 110 : 200,
                  decoration: BoxDecoration(color: const Color(0xFF25C4A4).withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(120)))),
          Positioned(top: 10, left: 11, child: Wrap(spacing: 5, runSpacing: 5,
              children: List.generate(10, (_) => Container(width: 3.5, height: 3.5,
                  decoration: const BoxDecoration(color: Color(0xFF8CD9BF), shape: BoxShape.circle))))),
          Positioned(right: compact ? -2 : 10, top: compact ? 8 : 10,
              width: compact ? 92 : 145, height: compact ? 92 : 125,
              child: IgnorePointer(child: Image.asset(
                'assets/images/quick_actions_books.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('Quick Actions image failed to load: $error');
                  return const Center(
                    child: Icon(Icons.broken_image_outlined,
                        size: 32, color: Color(0xFF009E87)),
                  );
                },
              ))),
          Padding(padding: EdgeInsets.fromLTRB(compact ? 12 : 18, compact ? 14 : 22,
              compact ? 90 : 155, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: compact ? 26 : 34, height: compact ? 26 : 34,
                      decoration: const BoxDecoration(shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [Color(0xFF009E87), Color(0xFF25C4A4)])),
                      child: Icon(Icons.bolt_rounded, color: Colors.white, size: compact ? 16 : 22)),
                  const SizedBox(width: 6),
                  Flexible(child: Text('Quick Actions', maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: compact ? 18 : 24, fontWeight: FontWeight.w800,
                          color: const Color(0xFF173D36), letterSpacing: -.5))),
                ]),
                const SizedBox(height: 5),
                Text('Manage your academy tasks in one place', maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: const Color(0xFF58786F),
                        fontSize: compact ? 11 : 12.5, height: 1.2)),
                const SizedBox(height: 6),
                Container(width: 42, height: 3.5, decoration: BoxDecoration(
                    color: const Color(0xFF25C4A4), borderRadius: BorderRadius.circular(4))),
              ])),
        ]),
      );
    });
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.label, required this.subtitle, required this.icon,
    required this.iconColor, required this.iconBg,
    required this.waveColor, required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color waveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final horizontal = constraints.maxWidth >= 255;
      final waveHeight = horizontal ? 30.0 : 25.0;
      final radius = BorderRadius.circular(16);
      return Container(
        height: horizontal ? 112 : 126,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: .09),
              blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Material(
          color: Colors.white,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(children: [
              Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                borderRadius: radius,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Colors.white, Color(0xFFF5FCF7)],
                ),
                border: Border.all(color: const Color(0xFFB6E8D7)),
              ))),
              Positioned(left: 0, right: 0, bottom: 0, height: waveHeight,
                  child: CustomPaint(painter: _QuickActionWavePainter(waveColor))),
              if (horizontal)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 30),
                  child: Row(children: [
                    _actionIcon(42),
                    Container(width: 1, height: 42, margin: const EdgeInsets.symmetric(horizontal: 10),
                        color: waveColor.withValues(alpha: .37)),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                                  height: 1.14, color: Color(0xFF173D36))),
                          const SizedBox(height: 3),
                          Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, height: 1.2,
                                  color: Color(0xFF58786F))),
                        ])),
                    const SizedBox(width: 4),
                    _arrowButton(26),
                  ]),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 26),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      _actionIcon(34),
                      _arrowButton(24),
                    ]),
                    const SizedBox(height: 6),
                    Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                            height: 1.15, color: Color(0xFF173D36))),
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, height: 1.2,
                            color: Color(0xFF58786F))),
                  ]),
                ),
              Positioned(right: 8, bottom: 3, child: Row(
                mainAxisSize: MainAxisSize.min, children: const [
                Text('Go', style: TextStyle(color: Colors.white, fontSize: 11,
                    fontWeight: FontWeight.w800)),
                SizedBox(width: 2),
                Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.white),
              ],
              )),
            ]),
          ),
        ),
      );
    });
  }

  Widget _actionIcon(double size) => Container(
    width: size, height: size,
    decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
    child: Icon(icon, color: iconColor, size: size * .54),
  );

  Widget _arrowButton(double size) => Container(
    width: size, height: size,
    decoration: const BoxDecoration(shape: BoxShape.circle,
        gradient: LinearGradient(colors: [Color(0xFF25C4A4), Color(0xFF009E87)])),
    child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: size * .6),
  );
}

class _QuickActionWavePainter extends CustomPainter {
  const _QuickActionWavePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, size.height)
      ..cubicTo(size.width * .3, size.height, size.width * .49, size.height * .40,
          size.width * .69, size.height * .38)
      ..cubicTo(size.width * .88, size.height * .37, size.width * .96,
          size.height * .4, size.width, size.height * .05)
      ..lineTo(size.width, size.height)..close();
    final paint = Paint()..shader = LinearGradient(
      colors: [color.withValues(alpha: .65), color],
      begin: Alignment.centerLeft, end: Alignment.centerRight,
    ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _QuickActionWavePainter oldDelegate) => oldDelegate.color != color;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.caption,
    required this.icon, required this.color, required this.onTap});

  final String label, value, caption;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width < 600;
    final Color accent;
    final Color tint;
    switch (label) {
      case 'Students':
        accent = const Color(0xFF009E87); tint = const Color(0xFFDDF8EB); break;
      case 'Teachers':
        accent = const Color(0xFF2680CE); tint = const Color(0xFFE7F3FF); break;
      case 'Courses':
        accent = const Color(0xFF8462C7); tint = const Color(0xFFF2ECFC); break;
      case 'Enrollments':
        accent = const Color(0xFF0E9669); tint = const Color(0xFFE0F8EA); break;
      default:
        accent = color; tint = color.withValues(alpha: 0.10);
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: .08),
            blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Colors.white, tint.withValues(alpha: .72)]),
            border: Border.all(color: const Color(0xFFB6E8D7)),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: EdgeInsets.fromLTRB(phone ? 12 : 18, phone ? 13 : 18,
                  phone ? 12 : 18, phone ? 15 : 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: FittedBox(fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(value, maxLines: 1,
                              style: TextStyle(color: accent, fontSize: phone ? 28 : 36,
                                  height: 1.1, fontWeight: FontWeight.w800,
                                  fontFeatures: const [FontFeature.tabularFigures()])))),
                      const SizedBox(width: 6),
                      Container(width: phone ? 39 : 48, height: phone ? 39 : 48,
                          decoration: BoxDecoration(color: tint,
                              borderRadius: BorderRadius.circular(13)),
                          child: Icon(icon, color: accent, size: phone ? 22 : 27)),
                    ]),
                    const SizedBox(height: 9),
                    Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: const Color(0xFF173D36),
                            fontWeight: FontWeight.w800, fontSize: phone ? 15 : 17, height: 1.2)),
                    const SizedBox(height: 7),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(width: 6, height: 6, margin: const EdgeInsets.only(top: 5),
                          decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Expanded(child: Text(caption, softWrap: true, maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: const Color(0xFF58786F),
                              fontSize: phone ? 12 : 13, height: 1.3))),
                    ]),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _AttentionCard extends StatelessWidget {
  const _AttentionCard({
    required this.title,
    required this.value,
    required this.message,
    required this.icon,
    required this.background,
    required this.foreground,
    this.iconBg,
    required this.onTap,
  });

  final String title;
  final String value;
  final String message;
  final IconData icon;
  final Color background;
  final Color foreground;
  final Color? iconBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color.lerp(Colors.white, foreground, 0.035)!],
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.borderSubtle,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
// Left Icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: iconBg ??
                        foreground.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    size: 25,
                    color: foreground,
                  ),
                ),

                const SizedBox(width: 14),

// Title, Number and Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
// Title
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 3),

// Number
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: jakarta(
                          textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                            fontSize: 18,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 3),

// Subtitle
                      Text(
                        message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 6),

// Right Arrow
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.textSubtle,
                  size: 23,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FinanceValue extends StatelessWidget {
  const _FinanceValue({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color.lerp(Colors.white, color, 0.045)!],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          AdminIconTile(
            icon: icon,
            size: 42,
            background: color.withValues(alpha: 0.075),
            foreground: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: jakarta(
                    textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: context.colors.textMuted,
                    fontWeight: FontWeight.w500,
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


class _RecentActivitySection extends StatelessWidget {
  const _RecentActivitySection({
    required this.academyName,
    required this.onViewAll,
  });

  final String academyName;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumSectionHeading(
          title: 'Recent Activity',
          subtitle: 'Latest academy updates',
          icon: Icons.monitor_heart_outlined,
          accent: const Color(0xFF237FCC),
          iconBackground: const Color(0xFFE2F2FF),
          trailing: 'View all',
          onTrailingTap: onViewAll,
        ),

        const SizedBox(height: 10),

        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFF2FBF5)]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.borderSubtle,
            ),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
// Sample Data Information
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  14, 12, 14, 8,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 15,
                      color: colors.textMuted,
                    ),

                    const SizedBox(width: 7),

                    Expanded(
                      child: Text(
                        'Sample data — connect to notifications API',
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.textMuted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

// First Activity
              _ActivityItem(
                icon: Icons.school_outlined,
                iconColor: colors.primary,
                iconBg: colors.primaryTonal,
                title: 'New student enrolled',
                subtitle: 'Student batch allocation updated',
                time: 'Demo',
              ),

              Divider(
                height: 1,
                color: colors.borderSubtle,
              ),

// Second Activity
              _ActivityItem(
                icon: Icons.menu_book_outlined,
                iconColor: colors.success,
                iconBg: colors.successBg,
                title: 'Course updated',
                subtitle: 'Curriculum & syllabus records synced',
                time: 'Demo',
              ),

              Divider(
                height: 1,
                color: colors.borderSubtle,
              ),

// Third Activity
              _ActivityItem(
                icon: Icons.verified_user_outlined,
                iconColor: colors.info,
                iconBg: colors.infoBg,
                title: 'Admin session authenticated',
                subtitle: 'Active session for $academyName',
                time: 'Demo',
              ),
            ],
          ),
        ),
      ],
    );
  }
}



class _ActivityItem extends StatelessWidget {
  const _ActivityItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.time,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String time;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
// Left Icon
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 22,
              color: iconColor,
            ),
          ),

          const SizedBox(width: 12),

// Activity Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
// Title
                Text(
                  title,
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 4),

// Subtitle
                Text(
                  subtitle,
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textMuted,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 5),

// Time at bottom
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    time,
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.textSubtle,
                      fontWeight: FontWeight.w500,
                    ),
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

class _WeeklyAttendanceCard extends StatelessWidget {
  const _WeeklyAttendanceCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
// TODO: replace with real attendance data once backend attendance module exists.
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    const points = [0.22, 0.42, 0.54, 0.72, 0.76, 0.84];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.show_chart_rounded,
                size: 18,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Attendance Trend · Demo',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.successBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Sample',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 78,
            width: double.infinity,
            child: CustomPaint(
              painter: _AttendanceSparklinePainter(
                points: points,
                color: colors.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d in days)
                Text(
                  d,
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttendanceSparklinePainter extends CustomPainter {
  const _AttendanceSparklinePainter({
    required this.points,
    required this.color,
  });

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final strokePath = Path();
    final fillPath = Path();

    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final y = size.height - (points[i].clamp(0.05, 0.95) * size.height);
      if (i == 0) {
        strokePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = ((i - 1) / (points.length - 1)) * size.width;
        final prevY =
            size.height - (points[i - 1].clamp(0.05, 0.95) * size.height);
        final ctrlX1 = prevX + (x - prevX) * 0.5;
        final ctrlX2 = prevX + (x - prevX) * 0.5;
        strokePath.cubicTo(ctrlX1, prevY, ctrlX2, y, x, y);
        fillPath.cubicTo(ctrlX1, prevY, ctrlX2, y, x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.22),
          color.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(strokePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _AttendanceSparklinePainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.color != color;
  }
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AdminCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminIconTile(icon: icon, size: 56),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.colors.textMuted,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 18),
                  GradientButton(
                    label: actionLabel!,
                    onPressed: onAction,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

bool _isPhoneWidth(double width) => width < 600;

class _CenteredList extends StatelessWidget {
  const _CenteredList({required this.children, this.maxWidth = 1200});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      color: _DashboardPalette.background,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          MediaQuery.sizeOf(context).width < 600 ? 12 : 16,
          12,
          MediaQuery.sizeOf(context).width < 600 ? 12 : 16,
          32,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResponsiveGrid extends StatelessWidget {
  const _ResponsiveGrid({
    required this.children,
    required this.phoneColumns,
    required this.tabletColumns,
    required this.desktopColumns,
    this.gap = 14,
  });

  final List<Widget> children;
  final int phoneColumns;
  final int tabletColumns;
  final int desktopColumns;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width < 600
            ? phoneColumns
            : width < 1000
            ? tabletColumns
            : desktopColumns;
        final cellWidth = (width - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: cellWidth, child: child),
          ],
        );
      },
    );
  }
}

class _OverviewLabel extends StatelessWidget {
  const _OverviewLabel({required this.title, required this.onRefresh});

  final String title;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.colors.textSubtle,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: const Text('Refresh'),
        ),
      ],
    );
  }
}

class _PlatformActionTile extends StatelessWidget {
  const _PlatformActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return AdminCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          AdminIconTile(
            icon: icon,
            size: 44,
            background: colors.primaryTonal,
            foreground: colors.primary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSubtle,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: colors.textSubtle),
        ],
      ),
    );
  }
}

class _SignedInPill extends StatelessWidget {
  const _SignedInPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: colors.primaryTonal,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: colors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Signed in as $label',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
