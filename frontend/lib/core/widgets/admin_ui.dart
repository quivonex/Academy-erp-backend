import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';

/// Shared presentation widgets for the Rolex Academy admin console.
/// Teal, aqua, mint, and white surfaces are used throughout the app.
/// These widgets contain presentation logic only.

/// Plus Jakarta Sans applied on top of an existing text style.
TextStyle jakarta(TextStyle? base) =>
    GoogleFonts.plusJakartaSans(textStyle: base);

/// Teal-to-aqua gradient used on primary actions and avatars.
const LinearGradient kAdminGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF006D77), Color(0xFF008C95), Color(0xFF20BDB5)],
);

/// Alternate avatar gradients so neighbouring rows look distinct.
const List<List<Color>> kAvatarGradients = [
  [Color(0xFF006D77), Color(0xFF008C95)],
  [Color(0xFF008C95), Color(0xFF20BDB5)],
  [Color(0xFF006D77), Color(0xFF20BDB5)],
  [Color(0xFF008C95), Color(0xFF006D77)],
];

List<Color> avatarGradientFor(String seed) {
  final sum = seed.codeUnits.fold<int>(0, (a, b) => a + b);
  return kAvatarGradients[sum % kAvatarGradients.length];
}

/// Two-letter initials, e.g. "ABC Academy Pune" -> "AP".
String adminInitials(String value, {String fallback = '?'}) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return fallback;
  if (parts.length == 1) {
    final word = parts.first;
    return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
  }
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

/// Level-1 card: white, 16px radius, hairline border, soft ambient shadow.
class AdminCard extends StatelessWidget {
  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.onTap,
    this.gradientWash = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Faint mint wash in the top-right corner (hero cards).
  final bool gradientWash;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(18);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        gradient: gradientWash
            ? LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.topRight,
          colors: [
            Colors.white,
            Colors.white,
            const Color(0xFFEAF8F6),
          ],
          stops: const [0, 0.6, 1],
        )
            : null,
        border: Border.all(color: colors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: colors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 8),
            spreadRadius: -6,
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          hoverColor: colors.canvas,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Rounded square icon holder with a tonal background.
class AdminIconTile extends StatelessWidget {
  const AdminIconTile({
    super.key,
    required this.icon,
    this.size = 40,
    this.background,
    this.foreground,
  });

  final IconData icon;
  final double size;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? colors.primaryTonal,
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(
          color: (foreground ?? colors.primary).withValues(alpha: 0.12),
        ),
      ),
      child: Icon(icon, size: size * 0.5, color: foreground ?? colors.primary),
    );
  }
}

/// Gradient initials avatar (firms, admins, profile).
class GradientAvatar extends StatelessWidget {
  const GradientAvatar({
    super.key,
    required this.label,
    this.size = 44,
    this.seed,
    this.statusDot,
    this.circle = false,
  });

  final String label;
  final double size;
  final String? seed;
  final Color? statusDot;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final sum = (seed ?? label)
        .codeUnits
        .fold<int>(0, (a, b) => a + b);

    final gradients = [
      [colors.primaryDeep, colors.primary],
      [colors.primary, colors.secondary],
      [colors.secondary, colors.primaryDeep],
      [colors.primaryHover, colors.secondary],
    ];

    final gradient = gradients[sum % gradients.length];
    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(size * 0.26),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        label,
        style: jakarta(
          TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.34,
          ),
        ),
      ),
    );

    if (statusDot == null) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: -3,
          bottom: -3,
          child: Container(
            width: size * 0.3,
            height: size * 0.3,
            decoration: BoxDecoration(
              color: statusDot,
              shape: BoxShape.circle,
              border: Border.all(color: colors.surface, width: 2.5),
            ),
          ),
        ),
      ],
    );
  }
}

/// Small light initials badge used inside tables.
class InitialsBadge extends StatelessWidget {
  const InitialsBadge({super.key, required this.label, this.size = 32});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primaryTonal,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Primary action with the Rolex Academy mint-to-teal design.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.height = 44,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(13);
    return Opacity(
      opacity: enabled || loading ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)],
          ),
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF009E87).withValues(alpha: 0.19),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (loading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    else if (icon != null)
                      Icon(icon, size: 17, color: Colors.white),
                    if (loading || icon != null) const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: jakarta(
                          Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary action, consistent with the mint dialog footer.
class AdminOutlineButton extends StatelessWidget {
  const AdminOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
    this.height = 44,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = danger ? colors.danger : const Color(0xFF007D69);
    final style = OutlinedButton.styleFrom(
      backgroundColor: danger ? colors.dangerBg : Colors.white,
      foregroundColor: foreground,
      minimumSize: Size(0, height),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      side: BorderSide(
        color: danger
            ? colors.danger.withValues(alpha: 0.30)
            : const Color(0xFFB6E8D7),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      textStyle: jakarta(
        Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return SizedBox(
      height: height,
      child: icon == null
          ? OutlinedButton(style: style, onPressed: onPressed, child: Text(label))
          : OutlinedButton.icon(
        style: style,
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label),
      ),
    );
  }
}


/// Small pill used for eyebrows / counters ("● 2 total academies").
class SoftBadge extends StatelessWidget {
  const SoftBadge({
    super.key,
    required this.label,
    this.dot = false,
    this.icon,
    this.background,
    this.foreground,
    this.monospace = false,
  });

  final String label;
  final bool dot;
  final IconData? icon;
  final Color? background;
  final Color? foreground;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = foreground ?? colors.primary;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background ?? colors.primaryTonal,
          borderRadius: BorderRadius.circular(monospace ? 6 : 999),
          border: Border.all(color: fg.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            if (icon != null) ...[
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: monospace
                    ? TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: fg,
                )
                    : Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: fg, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Page title block: optional eyebrow, Jakarta headline, subtitle, actions.
class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.titleTrailing = const [],
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final Widget? eyebrow;
  final List<Widget> titleTrailing;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 700;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[eyebrow!, const SizedBox(height: 10)],
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
// Long screen titles must wrap on narrow phones rather than
// overflowing alongside badges or action controls.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: compact
                    ? MediaQuery.sizeOf(context).width - 32
                    : double.infinity,
              ),
              child: Text(
                title,
                maxLines: compact ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: jakarta(
                  textTheme.headlineLarge?.copyWith(
                    fontSize: compact ? 26 : 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    height: 1.3,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
            ...titleTrailing,
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: textTheme.bodyLarge?.copyWith(color: colors.textMuted),
          ),
        ],
      ],
    );

    if (actions.isEmpty) return titleBlock;

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleBlock,
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: actions),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        ),
      ],
    );
  }
}

/// Filter pill with a count bubble ("ACTIVE 2").
class CountFilterPill extends StatelessWidget {
  const CountFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: selected ? colors.primary : colors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? colors.primary : colors.borderSubtle,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 7, 10, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: selected ? Colors.white : colors.textPrimary,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : colors.primaryTonal,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: textTheme.labelSmall?.copyWith(
                      color: selected ? Colors.white : colors.textMuted,
                    ),
                  ),
                ),
              ] else
                const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// Search box styled as a white card field.
class AdminSearchField extends StatelessWidget {
  const AdminSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: colors.surface,
        prefixIcon: const Icon(Icons.search_rounded),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: border(colors.borderSubtle),
        enabledBorder: border(colors.borderSubtle),
        focusedBorder: border(colors.primary, 1.5),
        suffixIcon: controller.text.isEmpty
            ? null
            : Padding(
          padding: const EdgeInsets.only(right: 6),
          child: TextButton(
            onPressed: onClear,
            style: TextButton.styleFrom(
              foregroundColor: colors.textMuted,
            ),
            child: const Text('Clear'),
          ),
        ),
      ),
    );
  }
}

/// Empty / error block for admin pages.
class AdminStateMessage extends StatelessWidget {
  const AdminStateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return AdminCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AdminIconTile(
                icon: icon,
                size: 56,
                background: isError ? colors.dangerBg : colors.primaryTonal,
                foreground: isError ? colors.danger : colors.primary,
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: jakarta(textTheme.titleLarge),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style:
                textTheme.bodyMedium?.copyWith(color: colors.textMuted),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                GradientButton(
                  label: actionLabel!,
                  icon: Icons.refresh_rounded,
                  onPressed: onAction,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Label + field wrapper for dialog forms ("Firm Name *").
class FieldLabel extends StatelessWidget {
  const FieldLabel({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.trailing,
  });

  final String label;
  final Widget child;
  final bool required;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: textTheme.labelLarge?.copyWith(
                color: colors.textPrimary,
              ),
            ),
            if (required)
              Text(
                ' *',
                style: textTheme.labelLarge?.copyWith(color: colors.primary),
              ),
            const Spacer(),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

/// Input style for admin dialog forms.
InputDecoration adminFieldDecoration(
    BuildContext context, {
      String? hint,
      IconData? icon,
      Widget? suffix,
      String? helper,
    }) {
  final colors = context.colors;
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    hintText: hint,
    helperText: helper,
    helperMaxLines: 3,
    prefixIconColor: const Color(0xFF008C95),
    suffixIconColor: const Color(0xFF006D77),
    filled: true,
    fillColor: const Color(0xFFF6FBFA),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    prefixIcon: icon == null ? null : Icon(icon, size: 20),
    suffixIcon: suffix,
    counterText: '',
    border: border(const Color(0xFFD8ECEB)),
    enabledBorder: border(const Color(0xFFD8ECEB)),
    focusedBorder: border(const Color(0xFF008C95), 1.6),
    errorBorder: border(colors.danger),
    focusedErrorBorder: border(colors.danger, 1.6),
  );
}

/// Modal shell used by every admin form dialog: icon header, scrollable body,
/// footer actions — matching the "Register New Firm" design.
class AdminFormDialog extends StatelessWidget {
  const AdminFormDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.actions,
    this.onClose,
    this.maxWidth = 560,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget body;
  final List<Widget> actions;
  final VoidCallback? onClose;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.borderSubtle),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 22, 14, 18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colors.surface, colors.primaryTonal],
                ),
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border(
                  bottom: BorderSide(color: colors.borderSubtle),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminIconTile(icon: icon, size: 44),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: jakarta(
                            textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: textTheme.bodyMedium
                              ?.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (onClose != null)
                    IconButton(
                      tooltip: 'Close',
                      onPressed: onClose,
                      icon: Icon(Icons.close_rounded,
                          color: colors.textMuted),
                    ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: body,
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.borderSubtle)),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(
                  textButtonTheme: TextButtonThemeData(
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF007D69),
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      side: const BorderSide(color: Color(0xFFB6E8D7)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actions,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two-column responsive form row (collapses to one column when narrow).
class FormRow extends StatelessWidget {
  const FormRow({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 440) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [left, const SizedBox(height: 16), right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 16),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

/// Inline error banner used in dialogs.
class AdminErrorBanner extends StatelessWidget {
  const AdminErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.dangerBg,
        border: Border.all(
          color: colors.danger.withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: colors.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.danger),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── List-page building blocks ─────────────────────────

/// Breadcrumb-style eyebrow above a page title:
/// "ACADEMIC RECORDS • Student lifecycle management".
class AdminEyebrow extends StatelessWidget {
  const AdminEyebrow({super.key, required this.section, this.detail});

  final String section;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          section.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        if (detail != null) ...[
          Container(
            width: 4,
            height: 4,
            decoration: const BoxDecoration(
              color: Color(0xFFCBD5E1),
              shape: BoxShape.circle,
            ),
          ),
          Text(
            detail!,
            style: textTheme.labelMedium?.copyWith(color: colors.textMuted),
          ),
        ],
      ],
    );
  }
}

/// KPI tile: label, big tabular value, icon tile and optional caption.
class AdminKpiCard extends StatelessWidget {
  const AdminKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
    this.captionColor,
    this.iconBackground,
    this.iconForeground,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? caption;
  final Color? captionColor;
  final Color? iconBackground;
  final Color? iconForeground;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return AdminCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AdminIconTile(
              icon: icon,
              size: 38,
              background: iconBackground ?? const Color(0xFFDFF6F3),
              foreground: iconForeground ?? const Color(0xFF008C95),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 2,
            softWrap: true,
            style: jakarta(
              textTheme.headlineMedium?.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: colors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            softWrap: true,
            style: textTheme.labelMedium?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(
              caption!,
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(
                color: captionColor ?? colors.textMuted,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Responsive KPI grid: four columns on desktop and two on mobile.
class AdminKpiGrid extends StatelessWidget {
  const AdminKpiGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final columns = w >= 1000
            ? (children.length >= 4 ? 4 : children.length)
            : w >= 300 ? 2 : 1;
        const gap = 12.0;
        final width = (w - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// White toolbar card holding a search box, a search button and filters.
class AdminToolbar extends StatelessWidget {
  const AdminToolbar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSearch,
    this.filters = const [],
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSearch;
  final List<Widget> filters;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: c, width: w),
    );

    final field = TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => onSearch(),
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: colors.canvas,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: Icon(Icons.search_rounded, color: colors.textSubtle),
        border: border(colors.borderSubtle),
        enabledBorder: border(colors.borderSubtle),
        focusedBorder: border(colors.primary, 1.5),
      ),
    );

    return AdminCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: field),
              const SizedBox(width: 10),
              GradientButton(
                label: 'Search',
                icon: Icons.search_rounded,
                height: 46,
                onPressed: onSearch,
              ),
            ],
          ),
          if (filters.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: filters,
            ),
          ],
        ],
      ),
    );
  }
}

/// Premium list row: initials/icon tile, title, subtitle, meta chips and
/// trailing widgets. Replaces `Card(child: ListTile(...))` on list pages.
class AdminListRow extends StatelessWidget {
  const AdminListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.initials,
    this.icon,
    this.seed,
    this.meta = const [],
    this.trailing = const [],
    this.onTap,
    this.titleBadge,
  });

  final String title;
  final String? subtitle;
  final String? initials;
  final IconData? icon;
  final String? seed;
  final List<Widget> meta;
  final List<Widget> trailing;
  final VoidCallback? onTap;
  final Widget? titleBadge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 600;

    final leading = initials != null
        ? GradientAvatar(
      label: initials!,
      seed: seed ?? title,
      size: compact ? 40 : 46,
    )
        : AdminIconTile(icon: icon ?? Icons.article_outlined, size: 44);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: textTheme.titleSmall?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (titleBadge != null) titleBadge!,
          ],
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textMuted,
            ),
          ),
        ],
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: meta),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AdminCard(
        padding: EdgeInsets.fromLTRB(compact ? 14 : 18, 14, 10, 14),
        onTap: onTap,
        child: compact && trailing.isNotEmpty
            ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(child: body),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: trailing,
            ),
          ],
        )
            : Row(
          children: [
            leading,
            const SizedBox(width: 16),
            Expanded(child: body),
            for (final widget in trailing) ...[
              const SizedBox(width: 10),
              widget,
            ],
            if (onTap != null) ...[
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  color: colors.textSubtle),
            ],
          ],
        ),
      ),
    );
  }
}

/// Small grey meta chip with an icon ("📧 email", "📅 date").
class MetaChip extends StatelessWidget {
  const MetaChip({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.textSubtle),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Active / inactive badge built on the shared status colors.
class ActiveBadge extends StatelessWidget {
  const ActiveBadge({
    super.key,
    required this.active,
    this.activeLabel = 'Active',
    this.inactiveLabel = 'Inactive',
  });

  final bool active;
  final String activeLabel;
  final String inactiveLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = active ? colors.success : colors.textMuted;
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: active ? colors.successBg : colors.canvas,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active
              ? colors.success.withValues(alpha: 0.30)
              : colors.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            active ? activeLabel : inactiveLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact, responsive pagination shared across admin list screens.
class AdminPager extends StatelessWidget {
  const AdminPager({
    super.key,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.onPage,
    this.noun = 'records',
  });

  final int page;
  final int pageSize;
  final int total;
  final ValueChanged<int> onPage;
  final String noun;

  @override
  Widget build(BuildContext context) {
// An empty list already has its own empty-state UI.
    if (total <= 0) return const SizedBox.shrink();

    const teal = Color(0xFF009E87);
    const navy = Color(0xFF173D36);
    const muted = Color(0xFF58786F);
    const border = Color(0xFFCBE8DC);
    final textTheme = Theme.of(context).textTheme;
    final safePageSize = pageSize > 0 ? pageSize : 1;
    final lastPage = ((total - 1) ~/ safePageSize) + 1;
    final currentPage = page.clamp(1, lastPage);
    final start = (currentPage - 1) * safePageSize + 1;
    final end = (currentPage * safePageSize).clamp(0, total);

    Widget navButton(IconData icon, String hint, int target, bool enabled) => Tooltip(
      message: hint,
      child: Material(
        color: enabled ? Colors.white : const Color(0xFFF0FAF5),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: enabled ? () => onPage(target) : null,
          child: Container(
            width: 36, height: 36, alignment: Alignment.center,
            decoration: BoxDecoration(border: Border.all(color: border), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 19, color: enabled ? teal : const Color(0xFF94B8AA)),
          ),
        ),
      ),
    );

    Widget pageButton(int number) {
      final selected = number == currentPage;
      return Material(
        color: selected ? teal : const Color(0xFFF8FCFA),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: selected ? null : () => onPage(number),
          child: Container(
            width: 36, height: 36, alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? teal : border),
            ),
            child: Text('$number', style: textTheme.labelMedium?.copyWith(
              color: selected ? Colors.white : navy, fontWeight: FontWeight.w800,
            )),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final visibleCount = compact ? 3 : 5;
          final count = lastPage < visibleCount ? lastPage : visibleCount;
          final firstVisible = (currentPage - count ~/ 2).clamp(1, lastPage - count + 1);

          final controls = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              navButton(Icons.chevron_left_rounded, 'Previous page', currentPage - 1, currentPage > 1),
              const SizedBox(width: 6),
              for (var n = firstVisible; n < firstVisible + count; n++) ...[
                pageButton(n),
                if (n < firstVisible + count - 1) const SizedBox(width: 6),
              ],
              const SizedBox(width: 6),
              navButton(Icons.chevron_right_rounded, 'Next page', currentPage + 1, currentPage < lastPage),
            ],
          );

          final summary = Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Showing '),
              TextSpan(text: '$start–$end', style: const TextStyle(fontWeight: FontWeight.w800, color: navy)),
              const TextSpan(text: ' of '),
              TextSpan(text: '$total', style: const TextStyle(fontWeight: FontWeight.w800, color: navy)),
              TextSpan(text: ' $noun'),
            ]),
            style: textTheme.bodySmall?.copyWith(color: muted, height: 1.3),
          );
          final pageLabel = Text('Page $currentPage of $lastPage',
              style: textTheme.labelSmall?.copyWith(color: muted, fontWeight: FontWeight.w600));

          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
              boxShadow: [BoxShadow(color: teal.withValues(alpha: 0.045), blurRadius: 14, offset: const Offset(0, 4))],
            ),
            child: compact
                ? Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Flexible(child: summary),
                const SizedBox(width: 8),
                pageLabel,
              ]),
              const SizedBox(height: 12),
              controls,
            ])
                : Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                summary, const SizedBox(height: 3), pageLabel,
              ])),
              const SizedBox(width: 12),
              controls,
            ]),
          );
        },
      ),
    );
  }
}

/// Loading / error / empty handling for FutureBuilder-driven list pages.
Widget? adminFutureState<T>(
    AsyncSnapshot<T> snapshot, {
      required String noun,
      required VoidCallback onRetry,
    }) {
  if (snapshot.connectionState != ConnectionState.done) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Center(child: CircularProgressIndicator()),
    );
  }
  if (snapshot.hasError) {
    return AdminStateMessage(
      icon: Icons.cloud_off_rounded,
      title: 'Could not load $noun',
      message: '${snapshot.error}',
      actionLabel: 'Retry',
      onAction: onRetry,
      isError: true,
    );
  }
  return null;
}
