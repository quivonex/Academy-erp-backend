import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/admin_ui.dart';
import '../data/banner_repository.dart';

class BannersListScreen extends ConsumerStatefulWidget {
  const BannersListScreen({
    super.key,
  });

  @override
  ConsumerState<BannersListScreen> createState() =>
      _BannersListScreenState();
}

class _BannersListScreenState extends ConsumerState<BannersListScreen> {
  late Future<HomeBannerPage> result;

  int page = 1;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    result = ref.read(bannerRepositoryProvider).list(
      page: page,
    );
  }

  void refresh() {
    setState(reload);
  }

  Future<void> _openCreate() async {
    await context.push('/banners/create');
    if (mounted) refresh();
  }

  String _date(DateTime? value) {
    if (value == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final local = value.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _BannerTheme.background,
      child: FutureBuilder<HomeBannerPage>(
        future: result,
        builder: (context, snapshot) {
          final state = adminFutureState(
            snapshot,
            noun: 'banners',
            onRetry: refresh,
          );
          final data = state == null ? snapshot.data : null;
          final rows = data?.results ?? const <HomeBanner>[];
          final active = rows.where((b) => b.isActive).length;
          final linked = rows.where((b) => b.courseName != null && b.courseName!.trim().isNotEmpty).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 22),
            children: [
              // 1. HERO CARD
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _BannerTheme.darkTeal,
                        _BannerTheme.primary,
                        _BannerTheme.aqua,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: _BannerTheme.primary.withValues(alpha: 0.17),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      )
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Banners',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Manage student explore banners',
                                  style: TextStyle(
                                      color: Color(0xFFE2FAF8),
                                      fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: refresh,
                            tooltip: 'Refresh',
                            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
                            ),
                            child: Text(
                              '${data != null ? data.count.toString() : '…'} total',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12),
                            ),
                          ),
                          const Spacer(),
                          FilledButton.icon(
                            onPressed: _openCreate,
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text('Add Banner'),
                            style: FilledButton.styleFrom(
                              foregroundColor: _BannerTheme.darkTeal,
                              backgroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // 2. KPI GRID
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width < 1000 ? 2 : 4;
                  const gap = 10.0;
                  final cardWidth = (width - gap * (columns - 1)) / columns - 0.1;

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: _BannerStatCard(
                          label: 'Total Banners',
                          value: data == null ? '…' : '${data.count}',
                          caption: 'Registered banners',
                          icon: Icons.view_carousel_outlined,
                          iconColor: _BannerTheme.primary,
                          iconBg: _BannerTheme.mint,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _BannerStatCard(
                          label: 'Live Now',
                          value: data == null ? '…' : '$active',
                          caption: 'Active on this page',
                          icon: Icons.wifi_rounded,
                          iconColor: const Color(0xFF059669),
                          iconBg: const Color(0xFFDCFCE7),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _BannerStatCard(
                          label: 'Inactive',
                          value: data == null ? '…' : '${rows.length - active}',
                          caption: 'On this page',
                          icon: Icons.visibility_off_outlined,
                          iconColor: _BannerTheme.darkTeal,
                          iconBg: _BannerTheme.mint,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _BannerStatCard(
                          label: 'Linked to Course',
                          value: data == null ? '…' : '$linked',
                          caption: 'On this page',
                          icon: Icons.link_rounded,
                          iconColor: const Color(0xFF9333EA),
                          iconBg: const Color(0xFFF3E8FF),
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 14),

              // 3. LIST HEADER
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Banner Library',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _BannerTheme.navy),
                    ),
                  ),
                  if (data != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: _BannerTheme.mint, borderRadius: BorderRadius.circular(20)),
                      child: Text('${data.count}',
                          style: const TextStyle(color: _BannerTheme.darkTeal, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // 4. LIST
              if (state != null)
                state
              else if (rows.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _BannerTheme.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.add_photo_alternate_outlined, color: _BannerTheme.primary, size: 48),
                      const SizedBox(height: 14),
                      const Text('No banners yet', style: TextStyle(color: _BannerTheme.navy, fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      const Text('Create a banner to promote a course on the student Explore page.',
                          textAlign: TextAlign.center, style: TextStyle(color: _BannerTheme.muted, height: 1.4)),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _openCreate,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add Banner'),
                        style: FilledButton.styleFrom(backgroundColor: _BannerTheme.primary, foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                )
              else ...[
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 1000 ? 3 : constraints.maxWidth >= 600 ? 2 : 1;
                      const gap = 12.0;
                      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final banner in rows)
                            SizedBox(
                              width: width,
                              child: _BannerCard(
                                banner: banner,
                                schedule: [_date(banner.startsAt), _date(banner.endsAt)]
                                    .where((d) => d.isNotEmpty)
                                    .join(' → '),
                                onTap: () async {
                                  await context.push('/banners/${banner.uuid}');
                                  if (mounted) refresh();
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  AdminPager(
                    page: page,
                    pageSize: 20,
                    total: data!.count,
                    noun: 'banners',
                    onPage: (next) => setState(() {
                      page = next;
                      reload();
                    }),
                  ),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _BannerTheme {
  static const primary = Color(0xFF009E87);
  static const aqua = Color(0xFF25C4A4);
  static const darkTeal = Color(0xFF007D69);
  static const navy = Color(0xFF173D36);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const muted = Color(0xFF58786F);
  static const border = Color(0xFFCFEADF);
}

class _BannerStatCard extends StatelessWidget {
  const _BannerStatCard({
    required this.label, required this.value, required this.caption,
    required this.icon, required this.iconColor, required this.iconBg,
  });

  final String label, value, caption;
  final IconData icon;
  final Color iconColor, iconBg;

  @override
  Widget build(BuildContext context) {
    final key = label.toLowerCase();
    Color accent = const Color(0xFF009E87);
    Color tint = const Color(0xFFDDF8EB);
    if (key.startsWith('live')) {
      accent = const Color(0xFF059669);
      tint = const Color(0xFFDCFCE7);
    }
    if (key.startsWith('inactive')) {
      accent = const Color(0xFFE11D48);
      tint = const Color(0xFFFFE4EC);
    }
    if (key.startsWith('linked')) {
      accent = const Color(0xFF9333EA);
      tint = const Color(0xFFF3E8FF);
    }

    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 170;

      return Container(
        height: 145,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _BannerTheme.border),
          boxShadow: [
            BoxShadow(
              color: _BannerTheme.darkTeal.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 10 : 15,
                  10,
                  compact ? 10 : 15,
                  8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 40,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: compact ? 27 : 31,
                                fontWeight: FontWeight.w800,
                                height: 1,
                                letterSpacing: -0.8,
                                color: accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            width: compact ? 36 : 40,
                            height: compact ? 36 : 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: tint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              icon,
                              color: accent,
                              size: compact ? 20 : 23,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      height: 36,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _BannerTheme.navy,
                            fontSize: compact ? 13 : 14,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      constraints: const BoxConstraints(minHeight: 29),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: compact ? 10 : 11,
                                height: 1.15,
                                color: _BannerTheme.navy,
                                fontWeight: FontWeight.w600,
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
            Container(
              height: 5,
              color: accent,
            ),
          ],
        ),
      );
    });
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.banner,
    required this.schedule,
    required this.onTap,
  });

  final HomeBanner banner;
  final String schedule;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final hasCourse = banner.courseName != null && banner.courseName!.isNotEmpty;
    final captionText = hasCourse
        ? '1200 × 600 • ${banner.courseName!.toUpperCase()}'
        : '1200 × 600 • GENERAL ANNOUNCEMENT';

    final placeholder = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _BannerTheme.darkTeal,
            _BannerTheme.primary,
            _BannerTheme.aqua,
          ],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.image_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            captionText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _BannerTheme.border),
            boxShadow: [
              BoxShadow(
                color: _BannerTheme.darkTeal.withValues(alpha: 0.055),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // IMAGE SECTION
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (banner.imageUrl.isNotEmpty)
                        Image.network(
                          banner.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => placeholder,
                        )
                      else
                        placeholder,
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Order ${banner.displayOrder}',
                            style: textTheme.labelSmall?.copyWith(
                              color: _BannerTheme.navy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: banner.isActive ? const Color(0xFF059669) : _BannerTheme.muted,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                banner.isActive ? 'Live' : 'Inactive',
                                style: textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // CONTENT SECTION
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                banner.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  height: 1.3,
                                  color: _BannerTheme.navy,
                                ),
                              ),
                              if (banner.subtitle.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  banner.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    height: 1.3,
                                    color: _BannerTheme.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 19,
                          color: Color(0xFF7C999B),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // BOTTOM INFORMATION STRIP
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                        color: _BannerTheme.mint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 7,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.school_outlined, size: 14, color: _BannerTheme.muted),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        banner.courseName ?? 'No linked course',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.labelMedium?.copyWith(
                                          fontSize: 11,
                                          color: _BannerTheme.navy,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (schedule.isNotEmpty)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.event_outlined, size: 14, color: _BannerTheme.muted),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          schedule,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.labelMedium?.copyWith(
                                            fontSize: 11,
                                            color: _BannerTheme.navy,
                                            fontWeight: FontWeight.w600,
                                          ),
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