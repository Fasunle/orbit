import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../state/data_providers.dart';
import '../../state/session.dart';
import '../../theme/css_gradient.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/neon_icon_button.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/neon/neon.dart';

/// Screen 19 · Connection accepted (Connected.dc.html).
class ConnectedScreen extends ConsumerWidget {
  const ConnectedScreen({super.key, required this.personId});
  final String personId;

  static const _sparks = [
    (40.0, 120.0, 8.0, OrbitColors.cyan),
    (330.0, 160.0, 10.0, OrbitColors.gold),
    (70.0, 470.0, 6.0, OrbitColors.magenta),
    (310.0, 430.0, 8.0, OrbitColors.cyan),
    (190.0, 90.0, 6.0, OrbitColors.gold),
    (350.0, 320.0, 6.0, Color(0xFFB79BFF)),
    (30.0, 300.0, 10.0, Color(0xFFB79BFF)),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final person = ref.watch(personProvider(personId)).value;
    final them = person?.name ?? '';
    final me = ref.watch(sessionProvider).value?.user?.firstName ?? '';
    final shared = person?.interests.take(2).join(' and ');
    final width = MediaQuery.sizeOf(context).width;
    final k = width / 390;
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      orbs: const [],
      background: [
        Positioned(
          left: width / 2 - 210,
          top: 210,
          child: Container(
            width: 420,
            height: 420,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x73D61F73), Color(0x00D61F73)],
                stops: [0, 0.65],
              ),
            ),
          ),
        ),
        for (final (x, y, d, c) in _sparks)
          Positioned(
            left: x * k,
            top: y,
            child: NeonLoop(
              duration: const Duration(milliseconds: 1600),
              reverse: true,
              curve: Curves.easeInOut,
              stillValue: 1,
              builder: (context, t, child) =>
                  Opacity(opacity: 0.4 + 0.6 * t, child: child),
              child: StatusDot(color: c, size: d),
            ),
          ),
      ],
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: NeonIconButton(
            icon: const Icon(Icons.close_rounded, color: OrbitColors.white),
            semanticLabel: 'Close',
            onPressed: () => context.go(Routes.discover),
          ),
        ),
        const SizedBox(height: 30),
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: const Offset(-48, 0),
                child: Transform.rotate(
                  angle: -0.157,
                  child: _PhotoCard(
                    me.isEmpty ? '?' : me[0],
                    OrbitGradients.tealViolet,
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(48, 0),
                child: Transform.rotate(
                  angle: 0.14,
                  child: _PhotoCard(
                    them.isEmpty ? '·' : them[0],
                    person?.colors ?? OrbitGradients.violetMagenta,
                    shadow: true,
                  ),
                ),
              ),
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: OrbitColors.cyan,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: OrbitColors.cyan, blurRadius: 30),
                  ],
                ),
                child: const Icon(
                  Icons.link_rounded,
                  size: 32,
                  color: OrbitColors.bg,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const ShimmerHeading(
          [ShimmerSpan("You're "), ShimmerSpan('connected.', color: OrbitColors.magenta)],
          size: 32,
          height: 1.1,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          shared == null || shared.isEmpty
              ? '$them accepted. Say hello while it’s fresh.'
              : '$them accepted. They’re into $shared, so you already '
                  'have something to talk about.',
          textAlign: TextAlign.center,
          style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
        ),
        const Spacer(),
        NeonButton(
          label: 'Say hello',
          onPressed: () => context.push('${Routes.sayHi}?id=$personId'),
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: 'Keep discovering',
          onPressed: () => context.go(Routes.discover),
        ),
      ],
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard(this.initial, this.colors, {this.shadow = false});
  final String initial;
  final List<Color> colors;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Container(
        width: 150,
        height: 190,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: CssLinearGradient(angle: 160, colors: colors),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: OrbitColors.bg, width: 3),
          boxShadow: shadow
              ? const [
                  BoxShadow(
                    color: Color(0x80000000),
                    blurRadius: 50,
                    offset: Offset(0, 20),
                  ),
                ]
              : null,
        ),
        child: Text(initial, style: OrbitText.display(size: 54)),
      );
}
