import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../state/auth_flow.dart';
import '../../state/data_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../theme/css_gradient.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/neon_icon_button.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/neon/neon.dart';
import 'profile_screen.dart';

/// Screen 5 · Chat (Chat.dc.html). Each message costs 1 coin.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.personId, this.firstMessage});

  final String personId;

  /// Sent straight away (from Say hi).
  final String? firstMessage;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _msg = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final first = widget.firstMessage;
    if (first != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(first));
    }
  }

  @override
  void dispose() {
    _msg.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    final coins = ref.read(coinsProvider.notifier);
    if (!coins.spend(AppConstants.messageCost)) {
      context.push(Routes.outOfCoins);
      return;
    }
    _msg.clear();
    final ok = await runGuarded(
      context,
      () => ref.read(threadProvider(widget.personId).notifier).send(t),
    );
    if (!ok) {
      coins.add(AppConstants.messageCost);
      _msg.text = t;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final coins = ref.watch(coinsProvider);
    final person = ref.watch(personProvider(widget.personId)).value;
    final name = person?.name ?? '';
    final thread = ref.watch(threadProvider(widget.personId));
    return Scaffold(
      backgroundColor: OrbitColors.bg,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: OrbitColors.surface2,
              border: Border(bottom: BorderSide(color: OrbitColors.border1)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Row(
                  spacing: 10,
                  children: [
                    NeonIconButton(
                      icon: OrbitIcons.back(),
                      semanticLabel: 'Back',
                      onPressed: () => goBack(context, Routes.chats),
                    ),
                    GestureDetector(
                      onTap: () => context
                          .push('${Routes.profile}?id=${widget.personId}'),
                      child: GlowAvatar(
                        initial: name.isEmpty ? '·' : name[0],
                        colors: person?.colors ?? OrbitGradients.muted,
                        size: 44,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Text(
                            name,
                            style: OrbitText.display(
                              size: 16,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            spacing: 5,
                            children: [
                              if (person?.online ?? false)
                                const StatusDot(size: 7),
                              Text(
                                (person?.online ?? false)
                                    ? 'Online · Verified'
                                    : 'Verified',
                                style: OrbitText.body(
                                  size: 11,
                                  color: OrbitColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    NeonIconButton(
                      icon: const Icon(
                        Icons.shield_outlined,
                        size: 20,
                        color: OrbitColors.white,
                      ),
                      semanticLabel: 'Safety: report, block or unmatch',
                      onPressed: () => showSafetySheet(context, name),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              children: [
                Center(
                  child: NeonCard(
                    radius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        const Icon(
                          Icons.link_rounded,
                          size: 14,
                          color: OrbitColors.cyan,
                        ),
                        Text(
                          name.isEmpty
                              ? 'You are connected'
                              : 'You and $name are connected',
                          style: OrbitText.body(
                            size: 11,
                            color: OrbitColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (!thread.hasValue)
                  AsyncView(
                    value: thread,
                    expand: false,
                    onRetry: () =>
                        ref.invalidate(threadProvider(widget.personId)),
                    data: (_) => const SizedBox.shrink(),
                  ),
                for (final m in thread.value ?? const []) ...[
                  _Bubble(mine: m.mine, text: m.text),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: OrbitColors.tintCyan,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 20,
                        color: OrbitColors.cyan,
                      ),
                      Expanded(
                        child: Text(
                          'Meeting up? Pick a public place and tell a friend '
                          'where you are going.',
                          style: OrbitText.body(
                            size: 12,
                            height: 1.5,
                            color: const Color(0xFFD6F7FF),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: OrbitColors.surface2,
              border: Border(top: BorderSide(color: OrbitColors.border1)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Column(
                  spacing: 8,
                  children: [
                    MessageComposer(
                      controller: _msg,
                      hint: 'Write something good…',
                      onSend: _send,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '1 coin per message',
                            style: OrbitText.body(
                              size: 11,
                              color: OrbitColors.muted,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.push(Routes.coins),
                            child: Text(
                              '$coins coins left',
                              style: OrbitText.body(
                                size: 11,
                                weight: FontWeight.w600,
                                color: OrbitColors.gold,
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
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.mine, required this.text});
  final bool mine;
  final String text;

  @override
  Widget build(BuildContext context) => Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: mine ? null : OrbitColors.surface3,
              gradient: mine
                  ? const CssLinearGradient(
                      angle: 120,
                      colors: [OrbitColors.violet, Color(0xFFB0248E)],
                    )
                  : null,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(mine ? 20 : 6),
                bottomRight: Radius.circular(mine ? 6 : 20),
              ),
              boxShadow: mine
                  ? const [BoxShadow(color: Color(0x73B0248E), blurRadius: 16)]
                  : null,
            ),
            child: Text(text, style: OrbitText.body(height: 1.45)),
          ),
        ),
      );
}

/// Three cyan dots, faded left to right, that pulse.
class TypingDots extends StatelessWidget {
  const TypingDots({super.key, this.size = 7});
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          for (var i = 0; i < 3; i++)
            NeonLoop(
              duration: const Duration(milliseconds: 600),
              reverse: true,
              curve: Curves.easeInOut,
              delay: Duration(milliseconds: 150 * i),
              stillValue: 1 - i * 0.35,
              builder: (context, t, child) =>
                  Opacity(opacity: 0.3 + 0.7 * t, child: child),
              child: Container(
                width: size,
                height: size,
                decoration: const BoxDecoration(
                  color: OrbitColors.cyan,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      );
}

/// Rounded input with a gradient send button.
class MessageComposer extends StatelessWidget {
  const MessageComposer({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSend,
    this.height = 48,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onSend;
  final double height;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(height / 2);
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: SizedBox(
            height: height,
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.send,
              onSubmitted: onSend,
              style: OrbitText.body(),
              cursorColor: OrbitColors.cyan,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: OrbitText.body(color: OrbitColors.muted),
                filled: true,
                fillColor: OrbitColors.surface1,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                enabledBorder: OutlineInputBorder(
                  borderRadius: r,
                  borderSide: const BorderSide(color: OrbitColors.border2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: r,
                  borderSide: const BorderSide(color: OrbitColors.cyan),
                ),
              ),
            ),
          ),
        ),
        NeonGlow(
          borderRadius: r,
          child: Material(
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: const BoxDecoration(
                gradient: CssLinearGradient(
                  angle: 135,
                  colors: [OrbitColors.violet, OrbitColors.magenta],
                ),
              ),
              child: InkWell(
                onTap: () => onSend(controller.text),
                child: Tooltip(
                  message: 'Send',
                  child: SizedBox(
                    width: height,
                    height: height,
                    child: const Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: OrbitColors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
