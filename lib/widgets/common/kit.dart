import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../neon/neon.dart';
import 'neon_icon_button.dart';
import 'orbit_icons.dart';

/// Shared building blocks for the app screens (header bars, rows, pills,
/// toggles, the bottom nav). Kept in one file so screens stay short.

/// Header bar: back button, centred title and an optional trailing widget.
class OrbitTopBar extends StatelessWidget {
  const OrbitTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
    this.leading,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          leading ??
              (onBack == null
                  ? const SizedBox(width: 44)
                  : NeonIconButton(
                      icon: OrbitIcons.back(),
                      semanticLabel: 'Back',
                      onPressed: onBack,
                    )),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: OrbitText.display(
                  size: 16,
                  weight: FontWeight.w600,
                  shadows: const [
                    Shadow(color: Color(0x8CB06BFF), blurRadius: 10),
                  ],
                ),
              ),
            ),
          ),
          trailing ?? const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// Wordmark used on the tab screens.
class OrbitWordmark extends StatelessWidget {
  const OrbitWordmark({super.key, this.size = 20, this.spacing = 0.12});
  final double size;
  final double spacing;

  @override
  Widget build(BuildContext context) => Text(
        'ORBIT',
        style: OrbitText.display(size: size, letterSpacing: size * spacing),
      );
}

/// Round icon holder (36 or 44 across) with a tinted fill.
class IconCircle extends StatelessWidget {
  const IconCircle({
    super.key,
    required this.icon,
    this.size = 36,
    this.background = OrbitColors.tintViolet,
    this.color = OrbitColors.cyan,
    this.iconSize,
    this.square = false,
  });

  final IconData icon;
  final double size;
  final Color background;
  final Color color;
  final double? iconSize;

  /// Rounded square (radius 10) instead of a circle.
  final bool square;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius:
              BorderRadius.circular(square ? OrbitRadii.iconBox : size / 2),
        ),
        child: Icon(icon, size: iconSize ?? size * 0.5, color: color),
      );
}

/// Small rounded label (22 to 28 high).
class TagPill extends StatelessWidget {
  const TagPill(
    this.label, {
    super.key,
    this.color = OrbitColors.white,
    this.background,
    this.borderColor,
    this.height = OrbitSizes.pillHeight,
    this.leading,
    this.fontSize = 11,
    this.weight = FontWeight.w600,
  });

  final String label;
  final Color color;
  final Color? background;
  final Color? borderColor;
  final double height;
  final Widget? leading;
  final double fontSize;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        padding: EdgeInsets.symmetric(horizontal: height < 24 ? 9 : 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(height / 2),
          border: borderColor == null ? null : Border.all(color: borderColor!),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            ?leading,
            Text(
              label,
              style: OrbitText.body(
                size: fontSize,
                weight: weight,
                color: color,
              ),
            ),
          ],
        ),
      );
}

/// Cyan interest pill used on Matching, Profile and Chat.
class InterestPill extends StatelessWidget {
  const InterestPill(this.label, {super.key, this.shared = true});
  final String label;
  final bool shared;

  @override
  Widget build(BuildContext context) => TagPill(
        label,
        color: shared ? OrbitColors.cyan : OrbitColors.muted,
        background: shared ? const Color(0xFF0F2533) : OrbitColors.surface3,
        borderColor: shared ? const Color(0xFF1E5A6E) : OrbitColors.border1,
      );
}

/// Green "Verified" badge.
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.height = 24, this.dark = false});
  final double height;

  /// Dark background (used on top of photo cards).
  final bool dark;

  @override
  Widget build(BuildContext context) => TagPill(
        'Verified',
        height: height,
        color: dark ? OrbitColors.white : OrbitColors.green,
        background: dark ? OrbitColors.bg : const Color(0xFF0F2E22),
        leading: const Icon(
          Icons.verified_rounded,
          size: 13,
          color: OrbitColors.green,
        ),
      );
}

/// Section label: Inter 600 11, uppercase, letter spacing 0.12em, cyan.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: OrbitText.sectionLabel().copyWith(color: color),
      );
}

/// Gradient avatar with no glow (list rows).
class Avatar extends StatelessWidget {
  const Avatar(
    this.initial, {
    super.key,
    this.size = 44,
    this.colors = OrbitGradients.violetMagenta,
    this.online = false,
  });

  final String initial;
  final double size;
  final List<Color> colors;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final avatar = GlowAvatar(
      initial: initial,
      size: size,
      colors: colors,
      glow: false,
    );
    if (!online) return avatar;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: size * 0.26,
            height: size * 0.26,
            decoration: BoxDecoration(
              color: OrbitColors.green,
              shape: BoxShape.circle,
              border: Border.all(color: OrbitColors.bg, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// Glowing status dot.
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, this.color = OrbitColors.green, this.size = 8});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: color, blurRadius: 10)],
        ),
      );
}

/// Gradient on/off switch (README: toggles use the action gradient).
class NeonToggle extends StatelessWidget {
  const NeonToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: semanticLabel,
      button: true,
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SizedBox(
          width: 48,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 46,
              height: 28,
              padding: const EdgeInsets.all(3),
              alignment:
                  value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                gradient: value ? OrbitGradients.action : null,
                color: value ? null : OrbitColors.border1,
                borderRadius: BorderRadius.circular(14),
                boxShadow: value
                    ? const [
                        BoxShadow(color: Color(0x805A32F0), blurRadius: 12),
                      ]
                    : null,
              ),
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: OrbitColors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A NeonCard holding rows split by inset dividers.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children, this.indent = 52});
  final List<Widget> children;
  final double indent;

  @override
  Widget build(BuildContext context) {
    return NeonCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(OrbitRadii.card),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Container(
                    height: 1,
                    margin: EdgeInsets.only(left: indent),
                    color: OrbitColors.border1,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Row inside a [GroupCard]: icon box, title, optional subtitle, trailing.
class GroupRow extends StatelessWidget {
  const GroupRow({
    super.key,
    required this.title,
    this.icon,
    this.iconColor = OrbitColors.cyan,
    this.iconBackground = OrbitColors.tintViolet,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.titleColor = OrbitColors.white,
    this.chevron = true,
  });

  final String title;
  final IconData? icon;
  final Color iconColor;
  final Color iconBackground;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color titleColor;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
          child: Row(
            spacing: 12,
            children: [
              if (icon != null)
                IconCircle(
                  icon: icon!,
                  size: 32,
                  square: true,
                  background: iconBackground,
                  color: iconColor,
                  iconSize: 17,
                )
              else
                const SizedBox(width: 2),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: OrbitText.body(
                          weight: FontWeight.w500,
                          color: titleColor,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: OrbitText.body(
                            size: 12,
                            color: OrbitColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              ?trailing,
              if (trailing == null && chevron && onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: OrbitColors.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tappable card used for list items (people rows, chat rows).
class TapCard extends StatelessWidget {
  const TapCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    this.radius = 16,
    this.borderColor = OrbitColors.border1,
    this.color = OrbitColors.surface1,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color borderColor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: r,
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: r,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Gold coin balance chip in the header; opens the coin store.
class HeaderCoinChip extends StatelessWidget {
  const HeaderCoinChip({super.key, required this.balance});
  final int balance;

  @override
  Widget build(BuildContext context) => CoinChip(
        balance: balance,
        semanticLabel: 'Coin balance: $balance coins. Open coin store',
        onTap: () => context.push(Routes.coins),
      );
}

/// Primary text button used for "Skip", "Reset" and similar links.
class LinkButton extends StatelessWidget {
  const LinkButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.color = OrbitColors.muted,
    this.size = 13,
    this.weight = FontWeight.w400,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final double size;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          foregroundColor: color,
        ),
        child: Text(
          label,
          style: OrbitText.body(size: size, color: color, weight: weight),
        ),
      );
}

/// Tabs of the bottom navigation.
enum OrbitTab { discover, connections, chats, profile }

/// Bottom navigation: Discover, Connections, Chats, Profile.
class OrbitBottomNav extends StatelessWidget {
  const OrbitBottomNav({super.key, required this.current});
  final OrbitTab current;

  static const _items = [
    (OrbitTab.discover, 'Discover', Icons.explore_outlined, Routes.discover),
    (
      OrbitTab.connections,
      'Connections',
      Icons.people_outline_rounded,
      Routes.connections,
    ),
    (OrbitTab.chats, 'Chats', Icons.chat_bubble_outline_rounded, Routes.chats),
    (OrbitTab.profile, 'Profile', Icons.person_outline_rounded, Routes.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: OrbitColors.surface2,
        border: Border(top: BorderSide(color: Color(0x5922E4FF))),
        boxShadow: [
          BoxShadow(
            color: Color(0x336A3DF5),
            blurRadius: 28,
            offset: Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (final (tab, label, icon, route) in _items)
                Expanded(
                  child: Semantics(
                    selected: tab == current,
                    button: true,
                    child: InkWell(
                      onTap: tab == current ? null : () => context.go(route),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 4,
                        children: [
                          Icon(
                            icon,
                            size: 22,
                            color: tab == current
                                ? OrbitColors.magenta
                                : OrbitColors.muted,
                            shadows: tab == current
                                ? const [
                                    Shadow(
                                      color: OrbitColors.magenta,
                                      blurRadius: 10,
                                    ),
                                  ]
                                : null,
                          ),
                          Text(
                            label,
                            style: OrbitText.body(
                              size: 10,
                              weight: tab == current
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: tab == current
                                  ? OrbitColors.white
                                  : OrbitColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Screen frame for the four tab screens: content above, nav below.
class TabScreen extends StatelessWidget {
  const TabScreen({
    super.key,
    required this.tab,
    required this.children,
    this.gap = 14,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 16),
    this.scroll = true,
  });

  final OrbitTab tab;
  final List<Widget> children;
  final double gap;
  final EdgeInsets padding;

  /// When false, children fill the space (use an Expanded for lists).
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: children,
    );
    return Scaffold(
      backgroundColor: OrbitColors.bg,
      bottomNavigationBar: OrbitBottomNav(current: tab),
      body: Stack(
        children: [
          const Positioned.fill(child: DriftingOrbs()),
          SafeArea(
            bottom: false,
            child: scroll
                ? CustomScrollView(
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(padding: padding, child: column),
                      ),
                    ],
                  )
                : Padding(padding: padding, child: column),
          ),
        ],
      ),
    );
  }
}

/// Non-scrolling grid built from rows, safe inside [OrbitScreen] (which
/// measures intrinsic height, so a shrink-wrapped GridView can't be used).
class SimpleGrid extends StatelessWidget {
  const SimpleGrid({
    super.key,
    required this.columns,
    required this.children,
    this.spacing = 8,
    this.aspectRatio,
  });

  final int columns;
  final List<Widget> children;
  final double spacing;

  /// Width / height of each cell; null lets cells size to their content.
  final double? aspectRatio;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing,
            children: [
              for (var j = i; j < i + columns; j++)
                Expanded(
                  child: j >= children.length
                      ? const SizedBox()
                      : aspectRatio == null
                          ? children[j]
                          : AspectRatio(
                              aspectRatio: aspectRatio!,
                              child: children[j],
                            ),
                ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: rows,
    );
  }
}

/// Snackbar-style toast shown after an action (Success / Error states).
void showOrbitToast(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  final color = error ? OrbitColors.red : OrbitColors.green;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: OrbitColors.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: color.withValues(alpha: 0.6)),
        ),
        content: Row(
          spacing: 10,
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              color: color,
              size: 20,
            ),
            Expanded(
              child: Text(message, style: OrbitText.body(size: 13)),
            ),
          ],
        ),
      ),
    );
}
