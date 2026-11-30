import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/firm_admin_model.dart';
import '../data/firm_admin_repository.dart';
import 'firm_admins_section.dart' show prettyUserType;

class _FirmAdminColors {
  static const primary = Color(0xFF009E87);
  static const deep = Color(0xFF007D69);
  static const aqua = Color(0xFF25C4A4);
  static const mint = Color(0xFFDDF8EB);
  static const background = Color(0xFFF0FAF5);
  static const navy = Color(0xFF173D36);
  static const muted = Color(0xFF58786F);
  static const border = Color(0xFFDDEFE7);
}

class AllFirmAdminsScreen extends ConsumerStatefulWidget {
  const AllFirmAdminsScreen({super.key});

  @override
  ConsumerState<AllFirmAdminsScreen> createState() =>
      _AllFirmAdminsScreenState();
}

class _AllFirmAdminsScreenState extends ConsumerState<AllFirmAdminsScreen> {
  final _searchController = TextEditingController();

  String _search = '';
  bool? _activeFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(allFirmAdminsProvider);
    try {
      await ref.read(allFirmAdminsProvider.future);
    } catch (_) {
      // The provider exposes the request error in the UI.
    }
  }

  Widget _filterChip(String label, bool? value, {int? count}) {
    final selected = _activeFilter == value;
    return Material(
      color: selected ? _FirmAdminColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: () => setState(() => _activeFilter = value),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? _FirmAdminColors.primary
                  : _FirmAdminColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : _FirmAdminColors.navy,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : _FirmAdminColors.deep,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminsAsync = ref.watch(allFirmAdminsProvider);
    final all = adminsAsync.valueOrNull;
    final count = all?.length;

    return Container(
      color: _FirmAdminColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _FirmAdminColors.deep,
                    _FirmAdminColors.primary,
                    _FirmAdminColors.aqua,
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.17),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_outlined,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'All Firm Admins',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          count == null
                              ? 'Administrators across academies'
                              : '$count administrators across academies',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFE8FFF6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh firm admins',
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _FirmAdminColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: _FirmAdminColors.primary,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) =>
                          setState(() => _search = value.trim().toLowerCase()),
                      style: const TextStyle(fontSize: 13, color: _FirmAdminColors.navy),
                      decoration: const InputDecoration(
                        hintText: 'Search name, email or firm…',
                        hintStyle: TextStyle(
                          color: _FirmAdminColors.muted,
                          fontSize: 12,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _search = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                      color: _FirmAdminColors.muted,
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _filterChip('ALL', null, count: count),
                _filterChip(
                  'ACTIVE',
                  true,
                  count: all?.where((admin) => admin.isActive).length,
                ),
                _filterChip(
                  'INACTIVE',
                  false,
                  count: all?.where((admin) => !admin.isActive).length,
                ),
              ],
            ),
          ),
          Expanded(
            child: adminsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: _FirmAdminColors.primary,
                ),
              ),
              error: (error, _) => SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: AdminStateMessage(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load firm admins',
                  message: '$error',
                  actionLabel: 'Retry',
                  onAction: _refresh,
                  isError: true,
                ),
              ),
              data: (admins) {
                final filtered = admins.where((admin) {
                  final matchesStatus =
                      _activeFilter == null || admin.isActive == _activeFilter;
                  final searchable = [
                    admin.fullName,
                    admin.firstName,
                    admin.lastName,
                    admin.email,
                    admin.firmName,
                  ].join(' ').toLowerCase();
                  return matchesStatus && searchable.contains(_search);
                }).toList();

                return RefreshIndicator(
                  color: _FirmAdminColors.primary,
                  onRefresh: _refresh,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Keep the requested two-column mobile and four-column desktop grid.
                      final columns = constraints.maxWidth >= 960 ? 4 : 2;
                      const gap = 10.0;
                      final usableWidth = constraints.maxWidth - 24;
                      final cardWidth = (usableWidth - gap * (columns - 1)) / columns;

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: Text(
                              'Showing ${filtered.length} of ${admins.length} admins',
                              style: const TextStyle(
                                color: _FirmAdminColors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          if (filtered.isEmpty)
                            const AdminStateMessage(
                              icon: Icons.search_off_rounded,
                              title: 'No matching admins',
                              message: 'No firm admins match your filters.',
                            )
                          else
                            Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                for (final admin in filtered)
                                  SizedBox(
                                    width: cardWidth,
                                    child: _AdminCard(
                                      admin: admin,
                                      onTap: admin.firmUuid.isEmpty
                                          ? null
                                          : () => context.push(
                                        '/firms/${admin.firmUuid}',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({required this.admin, required this.onTap});

  final FirmAdmin admin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final name = admin.fullName.trim().isEmpty
        ? admin.email
        : admin.fullName.trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: _FirmAdminColors.border),
            boxShadow: [
              BoxShadow(
                color: _FirmAdminColors.deep.withValues(alpha: 0.045),
                blurRadius: 11,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    height: 33,
                    width: 33,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _FirmAdminColors.mint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        adminInitials(name),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _FirmAdminColors.deep,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      admin.isActive ? 'ACTIVE' : 'INACTIVE',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: admin.isActive
                            ? _FirmAdminColors.deep
                            : _FirmAdminColors.muted,
                      ),
                    ),
                  ),
                  if (onTap != null)
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: _FirmAdminColors.muted,
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _FirmAdminColors.navy,
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                prettyUserType(admin.userType),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _FirmAdminColors.deep,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 9),
              _InfoLine(icon: Icons.mail_outline_rounded, text: admin.email),
              if (admin.firmName.trim().isNotEmpty) ...[
                const SizedBox(height: 5),
                _InfoLine(
                  icon: Icons.apartment_rounded,
                  text: admin.firmName,
                ),
              ],
              const SizedBox(height: 5),
              _InfoLine(
                icon: Icons.calendar_today_outlined,
                text: 'Joined ${formatDate(admin.dateJoined)}',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 13, color: _FirmAdminColors.muted),
      const SizedBox(width: 5),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10.5,
            color: _FirmAdminColors.muted,
          ),
        ),
      ),
    ],
  );
}
