import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../state/data_providers.dart';
import '../../state/session.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';
import 'chat_screen.dart';

/// Screen 39 · New connection: say hi (SayHi.dc.html).
class SayHiScreen extends ConsumerStatefulWidget {
  const SayHiScreen({super.key, required this.personId});
  final String personId;

  @override
  ConsumerState<SayHiScreen> createState() => _SayHiScreenState();
}

class _SayHiScreenState extends ConsumerState<SayHiScreen> {
  final _msg = TextEditingController();

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    context.pushReplacement(
      '${Routes.chat}?id=${widget.personId}',
      extra: text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final person = ref.watch(personProvider(widget.personId)).value;
    final them = person?.name ?? '';
    final me = ref.watch(sessionProvider).value?.user?.firstName ?? '';
    final shared = person?.interests.take(3).join(', ');
    final icebreakers =
        ref.watch(icebreakersProvider(widget.personId)).value ?? const [];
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
                    child: GlowAvatar(
                      initial: me.isEmpty ? '?' : me[0],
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
                      child: GlowAvatar(
                        initial: them.isEmpty ? '·' : them[0],
                        size: 92,
                        glow: false,
                        fontSize: 38,
                        colors: person?.colors ?? OrbitGradients.tealViolet,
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
        ShimmerHeading(
          [ShimmerSpan('You and $them are connected')],
          size: 20,
          textAlign: TextAlign.center,
        ),
        Text(
          shared == null || shared.isEmpty
              ? 'Say hello and see where it goes.'
              : 'They’re into $shared.',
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
                for (final q in icebreakers)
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
        MessageComposer(
          controller: _msg,
          hint: them.isEmpty ? 'Say hi' : 'Say hi to $them',
          height: 52,
          onSend: _send,
        ),
      ],
    );
  }
}
