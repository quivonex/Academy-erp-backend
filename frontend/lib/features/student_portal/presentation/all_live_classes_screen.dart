import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../data/student_portal_repository.dart';
import 'widgets/student_ui.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _text(Map<String, dynamic> item, String key) =>
    item[key]?.toString().trim() ?? '';

DateTime? _start(Map<String, dynamic> item) {
  final raw = _text(item, 'scheduled_start_at');
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

String _clock(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}';
}

/// "Today", "Tomorrow", "Yesterday" or "Thu, 20 Oct".
String _relativeDay(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return '${_weekdays[date.weekday - 1]}, '
      '${date.day} ${_monthNames[date.month - 1]}';
}

class AllLiveClassesScreen extends ConsumerStatefulWidget {
  const AllLiveClassesScreen({super.key});

  @override
  ConsumerState<AllLiveClassesScreen> createState() =>
      _AllLiveClassesScreenState();
}

class _AllLiveClassesScreenState extends ConsumerState<AllLiveClassesScreen> {
  final List<Map<String, dynamic>> _classes = [];

  String? _selectedStatus;
  String? _error;

  int _page = 1;
  int _requestId = 0;

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (!reset && (_loadingMore || !_hasMore)) {
      return;
    }

    final requestId = ++_requestId;
    final nextPage = reset ? 1 : _page + 1;

    setState(() {
      _error = null;

      if (reset) {
        _classes.clear();
        _loading = true;
        _loadingMore = false;
        _hasMore = true;
      } else {
        _loadingMore = true;
      }
    });

    try {
      final result = await ref
          .read(studentPortalRepositoryProvider)
          .allLiveClasses(
            status: _selectedStatus,
            page: nextPage,
          );

      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _classes.addAll(result.items);
        _page = nextPage;
        _hasMore = result.hasNext;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    String status(Map<String, dynamic> item) =>
        _text(item, 'status').toUpperCase();

    final live = _classes.where((i) => status(i) == 'LIVE').toList();
    final scheduled =
        _classes.where((i) => status(i) == 'SCHEDULED').toList();
    final completed =
        _classes.where((i) => status(i) == 'COMPLETED').toList();
    final other = _classes
        .where((i) =>
            !const {'LIVE', 'SCHEDULED', 'COMPLETED'}.contains(status(i)))
        .toList();

    void open(Map<String, dynamic> item) {
      final uuid = item['uuid']?.toString();
      if (uuid != null && uuid.isNotEmpty) {
        context.push('/student/live-classes/$uuid');
      }
    }

    String countOf(List<Map<String, dynamic>> list) =>
        '${list.length}${_hasMore ? '+' : ''}';

    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: StudentPageFrame(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            kStudentPagePadding,
            4,
            kStudentPagePadding,
            24,
          ),
          children: [
            Text(
              'Interactive sessions for your enrolled courses.',
              style: textTheme.bodyLarge?.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  _statusChip('All', null),
                  _statusChip('Live now', 'LIVE', dot: colors.danger),
                  _statusChip('Scheduled', 'SCHEDULED'),
                  _statusChip('Completed', 'COMPLETED'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (_loading)
              const StudentLoading()
            else if (_error != null && _classes.isEmpty)
              StudentStateMessage(
                icon: Icons.wifi_off_rounded,
                title: 'Classes could not load',
                message: _error!,
                actionLabel: 'Try again',
                onAction: () => _load(reset: true),
                isError: true,
              )

            else if (_classes.isEmpty)
                _LiveClassesEmptyState(
                  onExplore: () => context.go('/explore'),
                  isFiltered: _selectedStatus != null,
                )
            else ...[
              for (final item in live)
                _LiveNowCard(item: item, onOpen: () => open(item)),
              if (scheduled.isNotEmpty) ...[
                SectionHeader(
                  title: 'Upcoming classes',
                  icon: Icons.event_available_rounded,
                  trailing: TonalPill(label: '${countOf(scheduled)} scheduled'),
                ),
                for (final item in scheduled)
                  _ClassCard(item: item, onOpen: () => open(item)),
              ],
              if (completed.isNotEmpty) ...[
                SectionHeader(
                  title: 'Completed classes',
                  icon: Icons.history_rounded,
                  trailing: TonalPill(
                    label: '${countOf(completed)} done',
                    background: colors.successBg,
                    foreground: colors.success,
                  ),
                ),
                for (final item in completed)
                  _ClassCard(item: item, onOpen: () => open(item)),
              ],
              if (other.isNotEmpty) ...[
                const SectionHeader(
                  title: 'Other classes',
                  icon: Icons.video_library_outlined,
                ),
                for (final item in other)
                  _ClassCard(item: item, onOpen: () => open(item)),
              ],
              if (_error != null)
                InlineError(message: 'Could not load more: $_error'),
              if (_hasMore)
                LoadMoreButton(
                  label: 'Load more classes',
                  loading: _loadingMore,
                  onPressed: () => _load(reset: false),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusChip(
    String label,
    String? status, {
    Color? dot,
  }) {
    return FilterPill(
      label: label,
      selected: _selectedStatus == status,
      leadingDot: dot,
      onTap: () {
        _selectedStatus = status;
        _load(reset: true);
      },
    );
  }
}

class _LiveNowCard extends StatelessWidget {
  const _LiveNowCard({required this.item, required this.onOpen});

  final Map<String, dynamic> item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final course = _text(item, 'course_name');
    final teacher = _text(item, 'teacher_name');
    final title = _text(item, 'title');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: colors.heroGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: colors.heroShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TonalPill(
            label: 'Happening now',
            dot: true,
            background: Color(0xFFBA1A1A),
            foreground: Colors.white,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.podcasts_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (course.isNotEmpty)
                      Text(
                        course,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(
                          color: const Color(0xFFDAD7FF),
                        ),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      title.isEmpty ? 'Live class' : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (teacher.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.person_outline_rounded,
                              size: 16, color: Color(0xFFDAD7FF)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              teacher,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: const Color(0xFFDAD7FF),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: colors.primaryDeep,
              ),
              onPressed: onOpen,
              icon: const Icon(Icons.videocam_rounded),
              label: const Text('Open classroom'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.item, required this.onOpen});

  final Map<String, dynamic> item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final start = _start(item);
    final course = _text(item, 'course_name');
    final teacher = _text(item, 'teacher_name');
    final title = _text(item, 'title');
    final description = _text(item, 'description');
    final status = _text(item, 'status').toUpperCase();
    final isCompleted = status == 'COMPLETED';
    final isCancelled = status == 'CANCELLED';

    final when = start == null
        ? (_text(item, 'scheduled_start_at').isEmpty
            ? 'Time not set'
            : _text(item, 'scheduled_start_at'))
        : '${_relativeDay(start)}, ${_clock(start)}';

    return PremiumCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (course.isNotEmpty)
                Flexible(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TonalPill(
                      label: course,
                      dot: true,
                      background: isCompleted
                          ? colors.successBg
                          : colors.primaryTonal,
                      foreground:
                          isCompleted ? colors.success : colors.primary,
                    ),
                  ),
                )
              else
                const Spacer(flex: 3),
              const SizedBox(width: 8),
              TonalPill(
                label: when,
                icon: Icons.schedule_rounded,
                background: isCompleted || isCancelled
                    ? const Color(0xFFF1F2F8)
                    : colors.warningBg,
                foreground: isCompleted || isCancelled
                    ? colors.textMuted
                    : colors.warning,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title.isEmpty ? 'Live class' : title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
            ),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, color: colors.borderSubtle),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor:
                    isCompleted ? colors.success : colors.primaryDeep,
                child: Text(
                  initialsOf(teacher.isEmpty ? 'Class' : teacher),
                  style: textTheme.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacher.isEmpty ? 'Academy faculty' : teacher,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall,
                    ),
                    Text(
                      start == null
                          ? 'Instructor'
                          : 'Starts ${_clock(start)}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (isCompleted)
                TonalPill(
                  label: 'Completed',
                  icon: Icons.check_circle_outline_rounded,
                  background: colors.successBg,
                  foreground: colors.success,
                )
              else if (isCancelled)
                TonalPill(
                  label: 'Cancelled',
                  background: colors.dangerBg,
                  foreground: colors.danger,
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: onOpen,
                  child: const Text('View details'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
// change by akanksha
class _LiveClassesEmptyState extends StatelessWidget {
  const _LiveClassesEmptyState({
    required this.onExplore,
    required this.isFiltered,
  });

  final VoidCallback onExplore;
  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colors.borderSubtle,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [

          // Rich Education Illustration (No image/assets)
          SizedBox(
            height: 235,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [

                // Background soft glow
                Positioned(
                  top: 35,
                  child: Container(
                    width: 260,
                    height: 150,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5F7F7),
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),

                // Background decorative circles
                Positioned(
                  top: 0,
                  left: -20,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDDF4F3),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),

                Positioned(
                  bottom: 5,
                  right: -15,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE5F7F7),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),

                // Books
                Positioned(
                  left: 5,
                  bottom: 25,
                  child: Column(
                    children: [
                      // Top book
                      Container(
                        width: 95,
                        height: 22,
                        decoration: BoxDecoration(
                          color: const Color(0xFF36B7AE),
                          borderRadius: BorderRadius.circular(7),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 3),

                      // Middle book
                      Container(
                        width: 112,
                        height: 27,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFC447),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),

                      const SizedBox(height: 3),

                      // Bottom book
                      Container(
                        width: 100,
                        height: 22,
                        decoration: BoxDecoration(
                          color: const Color(0xFF159E9A),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ],
                  ),
                ),

                // Laptop Screen
                Positioned(
                  bottom: 35,
                  child: Container(
                    width: 180,
                    height: 125,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF526F99),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF526F99).withValues(alpha: 0.25),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF62C9EE),
                            Color(0xFF3192E0),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Play button
                          Container(
                            width: 58,
                            height: 58,
                            decoration: const BoxDecoration(
                              color: Color(0xFF0861CC),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              size: 43,
                              color: Colors.white,
                            ),
                          ),

                          // LIVE badge
                          Positioned(
                            top: 8,
                            right: 7,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF5B50),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'LIVE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),

                          // Laptop light
                          Positioned(
                            bottom: 7,
                            left: 8,
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFFB84D),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Laptop Base
                Positioned(
                  bottom: 27,
                  child: Container(
                    width: 205,
                    height: 13,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF9EAFCC),
                          Color(0xFF758CB2),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                // Laptop base center detail
                Positioned(
                  bottom: 37,
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFF8097B8),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),

                // Graduation cap
                Positioned(
                  top: 28,
                  right: 40,
                  child: Transform.rotate(
                    angle: 0.10,
                    child: const Icon(
                      Icons.school_rounded,
                      size: 70,
                      color: Color(0xFF203E68),
                    ),
                  ),
                ),

                // Wi-Fi
                Positioned(
                  top: 20,
                  left: 5,
                  child: const Icon(
                    Icons.wifi_rounded,
                    size: 48,
                    color: Color(0xFF139EC6),
                  ),
                ),

                // Sparkle left
                const Positioned(
                  top: 50,
                  left: 65,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 25,
                    color: Color(0xFFFFC13D),
                  ),
                ),

                // Sparkle right
                const Positioned(
                  bottom: 60,
                  right: 10,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 23,
                    color: Color(0xFF43C5B3),
                  ),
                ),

                // Small sparkle
                const Positioned(
                  top: 80,
                  right: 40,
                  child: Icon(
                    Icons.star_rounded,
                    size: 13,
                    color: Color(0xFFFFD05B),
                  ),
                ),

                // Plant leaves
                Positioned(
                  right: 5,
                  bottom: 38,
                  child: SizedBox(
                    width: 65,
                    height: 85,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        // Left leaf
                        Positioned(
                          left: 5,
                          top: 18,
                          child: Transform.rotate(
                            angle: -0.65,
                            child: Container(
                              width: 25,
                              height: 45,
                              decoration: BoxDecoration(
                                color: const Color(0xFF55B978),
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ),

                        // Right leaf
                        Positioned(
                          right: 5,
                          top: 15,
                          child: Transform.rotate(
                            angle: 0.65,
                            child: Container(
                              width: 25,
                              height: 45,
                              decoration: BoxDecoration(
                                color: const Color(0xFF39A96A),
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ),

                        // Center leaf
                        Positioned(
                          top: 0,
                          child: Container(
                            width: 24,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFF70CE8B),
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),

                        // Plant pot
                        Positioned(
                          bottom: 0,
                          child: Container(
                            width: 43,
                            height: 39,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFB6C8E6),
                                  Color(0xFF849EC6),
                                ],
                              ),
                              borderRadius: const BorderRadius.only(
                                bottomLeft: Radius.circular(12),
                                bottomRight: Radius.circular(12),
                                topLeft: Radius.circular(5),
                                topRight: Radius.circular(5),
                              ),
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
          //
          // Title
          Text(
            isFiltered ? 'No classes found' : 'No classes here',
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF183B46),
              //color: colors.text,
            ),
          ),

          const SizedBox(height: 10),

          // Description
          Text(
            isFiltered
                ? 'Try another filter to find your classes.'
                : 'Classes for your enrolled courses will show up here.',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: colors.textMuted,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 24),

          // Explore courses button
          OutlinedButton(
            onPressed: onExplore,
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.primary,
              side: BorderSide(
                color: colors.primary,
                width: 1.5,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 22,
                vertical: 14,
              ),
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.explore_rounded,
                  color: colors.primary,
                  size: 24,
                ),
                const SizedBox(width: 10),
                const Text(
                  'Explore Courses',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: colors.primary,
                  size: 22,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

