import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/mock_data.dart';
import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';
import 'chat_screen.dart';

/// Screen 39 · New connection: say hi (SayHi.dc.html).
class SayHiScreen extends StatefulWidget {
  const SayHiScreen({super.key});

  @override
  State<SayHiScreen> createState() => _SayHiScreenState();
}

class _SayHiScreenState extends State<SayHiScreen> {
  final _msg = TextEditingController();

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    context.pushReplacement(
      Routes.chat,
      extra: text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'New connection',
          onBack: () => goBack(context, Routes.chats),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 104,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  NeonGlow(
                    borderRadius: BorderRadius.circular(46),
                    child: const GlowAvatar(
                      initial: 'K',
                      size: 92,
                      glow: false,
                      fontSize: 38,
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(-14, 0),
                    child: NeonGlow(
                      borderRadius: BorderRadius.circular(46),
                      delay: const Duration(milliseconds: 1500),
                      child: const GlowAvatar(
                        initial: 'A',
                        size: 92,
                        glow: false,
                        fontSize: 38,
                        colors: OrbitGradients.tealViolet,
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: -6,
                child: NeonLoop(
                  duration: const Duration(milliseconds: 1200),
                  reverse: true,
                  curve: Curves.easeInOut,
                  builder: (context, t, child) => Transform.translate(
                    offset: Offset(0, -6 * t),
                    child: child,
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: OrbitColors.magenta,
                    size: 28,
                    shadows: [
                      Shadow(color: OrbitColors.magenta, blurRadius: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const ShimmerHeading(
          [ShimmerSpan('You and Ada are connected')],
          size: 20,
          textAlign: TextAlign.center,
        ),
        Text(
          'You both like Afrobeats, jollof debates and weekend hikes.',
          textAlign: TextAlign.center,
          style: OrbitText.body(size: 13, color: OrbitColors.muted),
        ),
        Container(
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: OrbitGradients.shimmerColors,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: OrbitColors.surface2,
              borderRadius: BorderRadius.circular(19),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                const SectionLabel('Start with an icebreaker'),
                for (final q in MockData.icebreakers)
                  TapCard(
                    radius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    onTap: () => setState(() => _msg.text = q),
                    child: Text(q, style: OrbitText.body(height: 1.4)),
                  ),
              ],
            ),
          ),
        ),
        const Spacer(),
        Row(
          spacing: 8,
          children: [
            const TypingDots(size: 6),
            Text(
              'Ada is typing',
              style: OrbitText.body(size: 12, color: OrbitColors.muted),
            ),
          ],
        ),
        MessageComposer(
          controller: _msg,
          hint: 'Say hi to Ada',
          height: 52,
          onSend: _send,
        ),
      ],
    );
  }
}
