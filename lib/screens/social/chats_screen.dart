import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../state/data_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_field.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/neon/neon.dart';

/// Screen 32 · Chats list (Chats.dc.html).
class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key});

  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coins = ref.watch(coinsProvider);
    final q = _q.trim().toLowerCase();
    final chats = ref.watch(chatsProvider);
    final shown = [
      for (final c in chats.value ?? const <ChatPreview>[])
        if (q.isEmpty || c.name.toLowerCase().contains(q)) c,
    ];
    return TabScreen(
      tab: OrbitTab.chats,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const ShimmerHeading([ShimmerSpan('Chats')], size: 22),
              HeaderCoinChip(balance: coins),
            ],
          ),
        ),
        OrbitTextField(
          controller: _search,
          hint: 'Search chats',
          semanticLabel: 'Search chats',
          fontSize: 14,
          height: 44,
          radius: 22,
          prefix: OrbitIcons.search(),
          onChanged: (v) => setState(() => _q = v),
        ),
        if (!chats.hasValue)
          AsyncView(
            value: chats,
            expand: false,
            onRetry: () => ref.invalidate(chatsProvider),
            data: (_) => const SizedBox.shrink(),
          )
        else if (shown.isEmpty)
          Text(
            q.isEmpty
                ? 'No chats yet. Connect with someone to start one.'
                : 'No chats match “$_q”.',
            style: OrbitText.body(color: OrbitColors.muted),
          ),
        Column(
          children: [
            for (final c in shown)
              InkWell(
                onTap: () => context.push('${Routes.chat}?id=${c.personId}'),
                borderRadius: BorderRadius.circular(14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 68),
                  child: Row(
                    spacing: 12,
                    children: [
                      Stack(
                        children: [
                          GlowAvatar(
                            initial: c.initial,
                            size: 52,
                            colors: c.colors,
                          ),
                          if (c.online)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Semantics(
                                label: 'Online',
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: OrbitColors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: OrbitColors.bg,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 3,
                          children: [
                            Text(
                              c.name,
                              style: OrbitText.body(
                                size: 15,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              c.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OrbitText.body(
                                size: 13,
                                color: c.unread > 0
                                    ? OrbitColors.white
                                    : OrbitColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 6,
                        children: [
                          Text(
                            chatTimeLabel(c.lastAt),
                            style: OrbitText.body(
                              size: 11,
                              color: OrbitColors.muted,
                            ),
                          ),
                          if (c.unread > 0)
                            Container(
                              constraints: const BoxConstraints(minWidth: 20),
                              height: 20,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: OrbitGradients.action,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x80D61F73),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: Text(
                                '${c.unread}',
                                style: OrbitText.body(
                                  size: 11,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
          decoration: BoxDecoration(
            color: OrbitColors.goldPanel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x59FFC83D)),
          ),
          child: Row(
            spacing: 10,
            children: [
              const CoinIcon(size: 18),
              Expanded(
                child: Text(
                  'Each message costs 1 coin. A plan gives you coins every '
                  'month.',
                  style: OrbitText.body(
                    size: 12,
                    height: 1.45,
                    color: const Color(0xFFE9D9A8),
                  ),
                ),
              ),
              LinkButton(
                'Plans',
                size: 12,
                weight: FontWeight.w600,
                color: OrbitColors.gold,
                onPressed: () => context.push(Routes.coins),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
