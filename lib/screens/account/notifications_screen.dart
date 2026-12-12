import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/neon/neon.dart';
import '../social/connections_screen.dart';

enum _Kind { connection, coins, account }

typedef _Item = ({
  _Kind kind,
  String? initial,
  IconData? icon,
  Color color,
  String text,
  String meta,
  String? route,
  bool today,
});

/// Screen 13 · Activity inbox (Notifications.dc.html).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  int _filter = 0;
  bool _requestHandled = false;

  static const List<_Item> _items = [
    (
      kind: _Kind.connection,
      initial: 'A',
      icon: null,
      color: OrbitColors.violet,
      text: 'Adaeze accepted your connection. Say hello!',
      meta: 'Chat is open · 18m',
      route: Routes.connected,
      today: true,
    ),
    (
      kind: _Kind.coins,
      initial: null,
      icon: Icons.card_giftcard_rounded,
      color: OrbitColors.gold,
      text: '+20 coins. Ife joined with your invite and got verified.',
      meta: 'Invites · 1h',
      route: Routes.wallet,
      today: true,
    ),
    (
      kind: _Kind.coins,
      initial: null,
      icon: Icons.sell_outlined,
      color: OrbitColors.gold,
      text: 'Your listing of 200 coins sold. Cash is in your wallet.',
      meta: 'Yesterday',
      route: Routes.wallet,
      today: false,
    ),
    (
      kind: _Kind.account,
      initial: null,
      icon: Icons.verified_rounded,
      color: OrbitColors.green,
      text: "You're verified. You now show up in Discover.",
      meta: 'Verification · Mon',
      route: null,
      today: false,
    ),
    (
      kind: _Kind.account,
      initial: null,
      icon: Icons.image_not_supported_outlined,
      color: OrbitColors.red,
      text: "One photo wasn't approved. Swap it to keep your profile live.",
      meta: 'Photos · Mon',
      route: Routes.editProfile,
      today: false,
    ),
  ];

  bool _visible(_Kind k) => switch (_filter) {
        1 => k == _Kind.connection,
        2 => k == _Kind.coins,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final today = [for (final i in _items) if (i.today && _visible(i.kind)) i];
    final earlier = [
      for (final i in _items) if (!i.today && _visible(i.kind)) i,
    ];
    final showRequest = !_requestHandled && _filter != 2;

    return OrbitScreen(
      gap: 12,
      children: [
        OrbitTopBar(
          title: 'Activity',
          onBack: () => goBack(context, Routes.settings),
        ),
        Segmented(
          labels: const ['All', 'Connections', 'Coins'],
          index: _filter,
          onChanged: (i) => setState(() => _filter = i),
        ),
        const SectionLabel('Today'),
        if (showRequest)
          NeonCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              spacing: 10,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    const Avatar('T', colors: OrbitGradients.tealViolet),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            'Tolu wants to connect with you',
                            style: OrbitText.body(weight: FontWeight.w600),
                          ),
                          Text(
                            'Lekki · 4 km · 2m',
                            style: OrbitText.body(
                              size: 12,
                              color: OrbitColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: NeonButton(
                        label: 'Accept',
                        height: 40,
                        fontSize: 13,
                        onPressed: () {
                          setState(() => _requestHandled = true);
                          context.push(Routes.connected);
                        },
                      ),
                    ),
                    Expanded(
                      child: SecondaryButton(
                        label: 'Decline',
                        height: 40,
                        onPressed: () =>
                            setState(() => _requestHandled = true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        for (final i in today) _Row(item: i),
        const SectionLabel('Earlier'),
        for (final i in earlier) _Row(item: i),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item});
  final _Item item;

  @override
  Widget build(BuildContext context) {
    return TapCard(
      onTap: item.route == null ? null : () => context.push(item.route!),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          if (item.initial != null)
            Avatar(item.initial!)
          else
            IconCircle(
              icon: item.icon!,
              size: 44,
              background: item.color.withValues(alpha: 0.15),
              color: item.color,
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(item.text, style: OrbitText.body(height: 1.4)),
                Text(
                  item.meta,
                  style: OrbitText.body(size: 12, color: OrbitColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
