import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/connections_repository.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/auth_flow.dart';
import '../../state/data_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/neon/neon.dart';

/// Screen 31 · Connections (Connections.dc.html): Requests, Sent, Connected.
class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> {
  int _tab = 0;

  Future<void> _accept(String id) async {
    final ok = await runGuarded(
      context,
      () => ref.read(connectionsProvider.notifier).accept(id),
    );
    if (ok && mounted) context.push('${Routes.connected}?id=$id');
  }

  Future<void> _decline(String id, String name) async {
    final ok = await runGuarded(
      context,
      () => ref.read(connectionsProvider.notifier).decline(id),
    );
    if (ok && mounted) showOrbitToast(context, 'Request from $name declined');
  }

  @override
  Widget build(BuildContext context) {
    final coins = ref.watch(coinsProvider);
    final data = ref.watch(connectionsProvider);
    final o = data.value;
    return TabScreen(
      tab: OrbitTab.connections,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const ShimmerHeading([ShimmerSpan('Connections')], size: 22),
              HeaderCoinChip(balance: coins),
            ],
          ),
        ),
        Segmented(
          labels: [
            o == null ? 'Requests' : 'Requests · ${o.requests.length}',
            o == null ? 'Sent' : 'Sent · ${o.sent.length}',
            'Connected',
          ],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        if (o == null)
          AsyncView(
            value: data,
            expand: false,
            onRetry: () => ref.invalidate(connectionsProvider),
            data: (_) => const SizedBox.shrink(),
          )
        else
          ...switch (_tab) {
            0 => _requestsTab(o),
            1 => _sentTab(o),
            _ => _connectedTab(o),
          },
      ],
    );
  }

  List<Widget> _requestsTab(ConnectionsOverview o) => [
        const SectionLabel('Wants to connect with you'),
        if (o.requests.isEmpty)
          Text(
            'No new requests right now.',
            style: OrbitText.body(color: OrbitColors.muted),
          ),
        for (final r in o.requests)
          NeonCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                GlowAvatar(initial: r.initial, colors: r.colors),
                Expanded(child: _NameMeta(r.nameAndAge, r.subtitle)),
                _CircleAction(
                  icon: Icons.close_rounded,
                  label: 'Decline',
                  onTap: () => _decline(r.id, r.name),
                ),
                _CircleAction(
                  icon: Icons.check_rounded,
                  label: 'Accept',
                  filled: true,
                  onTap: () => _accept(r.id),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: OrbitColors.tintCyan,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF1F4A66)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: OrbitColors.cyan,
              ),
              Expanded(
                child: Text(
                  'Accepting is free. They already paid to connect.',
                  style: OrbitText.body(
                    size: 12,
                    height: 1.5,
                    color: const Color(0xFFCDEFFF),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SectionLabel('Recently connected'),
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: o.connected.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) => GestureDetector(
              onTap: () =>
                  context.push('${Routes.chat}?id=${o.connected[i].id}'),
              child: Column(
                spacing: 6,
                children: [
                  GlowAvatar(
                    initial: o.connected[i].initial,
                    size: 60,
                    colors: o.connected[i].colors,
                  ),
                  Text(o.connected[i].name, style: OrbitText.body(size: 12)),
                ],
              ),
            ),
          ),
        ),
      ];

  List<Widget> _sentTab(ConnectionsOverview o) => [
        const SectionLabel('Waiting for a reply'),
        for (final s in o.sent)
          NeonCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                GlowAvatar(initial: s.initial, colors: s.colors),
                Expanded(child: _NameMeta(s.nameAndAge, s.subtitle)),
                const TagPill(
                  'Pending',
                  height: 26,
                  color: OrbitColors.gold,
                  background: OrbitColors.goldPanel,
                ),
              ],
            ),
          ),
        Text(
          "If they don't accept within 7 days, your coins come back.",
          style: OrbitText.body(size: 12, color: OrbitColors.muted),
        ),
      ];

  List<Widget> _connectedTab(ConnectionsOverview o) => [
        for (final c in o.connected)
          TapCard(
            onTap: () => context.push('${Routes.chat}?id=${c.id}'),
            child: Row(
              spacing: 12,
              children: [
                Avatar(c.initial, colors: c.colors),
                Expanded(
                  child: Text(
                    c.name,
                    style: OrbitText.body(size: 15, weight: FontWeight.w600),
                  ),
                ),
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 20,
                  color: OrbitColors.cyan,
                ),
              ],
            ),
          ),
      ];
}

class _NameMeta extends StatelessWidget {
  const _NameMeta(this.name, this.meta);
  final String name;
  final String meta;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 3,
        children: [
          Text(name, style: OrbitText.body(size: 15, weight: FontWeight.w600)),
          Text(
            meta,
            overflow: TextOverflow.ellipsis,
            style: OrbitText.body(size: 12, color: OrbitColors.muted),
          ),
        ],
      );
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: Material(
          shape: CircleBorder(
            side: filled
                ? BorderSide.none
                : const BorderSide(color: OrbitColors.border2),
          ),
          color: const Color(0x00000000),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: filled ? OrbitGradients.action : null,
              boxShadow: filled
                  ? const [BoxShadow(color: Color(0x80D61F73), blurRadius: 12)]
                  : null,
            ),
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(icon, size: 20, color: OrbitColors.white),
              ),
            ),
          ),
        ),
      );
}

/// Pill segmented control with a gradient selected segment.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return NeonCard(
      radius: 22,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: i == index ? OrbitGradients.action : null,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: i == index
                          ? const [
                              BoxShadow(
                                color: Color(0x80D61F73),
                                blurRadius: 12,
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      labels[i],
                      style: OrbitText.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: i == index
                            ? OrbitColors.white
                            : OrbitColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
