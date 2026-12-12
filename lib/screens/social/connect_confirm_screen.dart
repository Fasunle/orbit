import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/connections_repository.dart';
import '../../models/models.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/auth_flow.dart';
import '../../state/data_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../theme/css_gradient.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/neon/neon.dart';

/// Screen 30 · Connect confirmation (ConnectConfirm.dc.html): a sheet over
/// the person's photo. Spends 10 coins, or opens Out of coins when short.
class ConnectConfirmScreen extends ConsumerStatefulWidget {
  const ConnectConfirmScreen({super.key, this.personId});
  final String? personId;

  @override
  ConsumerState<ConnectConfirmScreen> createState() =>
      _ConnectConfirmScreenState();
}

class _ConnectConfirmScreenState extends ConsumerState<ConnectConfirmScreen> {
  final _note = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send(Person p) async {
    if (_sending) return;
    final coins = ref.read(coinsProvider.notifier);
    if (!coins.spend(AppConstants.connectCost)) {
      context.pushReplacement(Routes.outOfCoins);
      return;
    }
    setState(() => _sending = true);
    var balance = -1;
    final ok = await runGuarded(context, () async {
      balance =
          await ref.read(connectionsRepositoryProvider).requestConnect(p.id);
    });
    if (!mounted) return;
    setState(() => _sending = false);
    if (!ok) {
      coins.add(AppConstants.connectCost);
      return;
    }
    // The server's balance wins when it sends one.
    if (balance >= 0) coins.set(balance);
    ref.read(deckProvider.notifier).connected(p.id);
    ref.invalidate(connectionsProvider);
    showOrbitToast(context, 'Request sent to ${p.name}');
    goBack(context, Routes.discover);
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.personId ?? 'adaeze';
    final async = ref.watch(personProvider(id));
    final p = async.value;
    final coins = ref.watch(coinsProvider);
    if (p == null) {
      return Scaffold(
        backgroundColor: OrbitColors.bg,
        body: SafeArea(
          child: AsyncView(
            value: async,
            onRetry: () => ref.invalidate(personProvider(id)),
            data: (_) => const SizedBox.shrink(),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: OrbitColors.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.55,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: CssLinearGradient(angle: 160, colors: p.colors),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: ColoredBox(color: Color(0x9E0B0A1A)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 320,
            child: GestureDetector(
              onTap: () => goBack(context, Routes.discover),
              child: Center(
                child: Opacity(
                  opacity: 0.55,
                  child: Text(p.initial, style: OrbitText.display(size: 110)),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: 'Connect with ${p.name}',
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  22,
                  12,
                  22,
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                decoration: const BoxDecoration(
                  color: OrbitColors.surface1,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(top: BorderSide(color: OrbitColors.border2)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                            color: OrbitColors.border2,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      Row(
                        spacing: 14,
                        children: [
                          GlowAvatar(
                            initial: p.initial,
                            size: 56,
                            colors: p.colors,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 3,
                              children: [
                                Text(
                                  'Connect with ${p.name}?',
                                  style: OrbitText.display(
                                    size: 18,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${p.sharedCount} shared interests · '
                                  '${p.distanceKm} km away',
                                  style: OrbitText.body(
                                    size: 13,
                                    color: OrbitColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 6,
                        children: [
                          Text(
                            'Add a note (optional)',
                            style: OrbitText.body(
                              size: 12,
                              color: OrbitColors.muted,
                            ),
                          ),
                          TextField(
                            controller: _note,
                            minLines: 2,
                            maxLines: 4,
                            maxLength: 140,
                            style: OrbitText.body(height: 1.45),
                            cursorColor: OrbitColors.cyan,
                            decoration: InputDecoration(
                              counterText: '',
                              filled: true,
                              fillColor: OrbitColors.surface2,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: OrbitColors.border2,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: OrbitColors.cyan,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      CostBanner(
                        label: 'Costs ${AppConstants.connectCost} coins',
                        trailing: 'You have $coins',
                      ),
                      Text(
                        "If ${p.name} doesn't accept within 7 days, your "
                        '${AppConstants.connectCost} coins come back.',
                        style: OrbitText.body(
                          size: 12,
                          height: 1.5,
                          color: OrbitColors.muted,
                        ),
                      ),
                      NeonButton(
                        label: 'Send request · ${AppConstants.connectCost} coins',
                        onPressed: () => _send(p),
                      ),
                      LinkButton(
                        'Not now',
                        size: 14,
                        weight: FontWeight.w600,
                        onPressed: () => goBack(context, Routes.discover),
                      ),
                    ],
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

/// Gold panel: "Costs 10 coins … You have 120".
class CostBanner extends StatelessWidget {
  const CostBanner({super.key, required this.label, this.trailing});
  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: OrbitColors.goldPanel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x66FFC83D)),
        ),
        child: Row(
          spacing: 8,
          children: [
            const CoinIcon(size: 18),
            Expanded(
              child: Text(
                label,
                style: OrbitText.body(
                  weight: FontWeight.w600,
                  color: OrbitColors.gold,
                ),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: OrbitText.body(
                  size: 12,
                  color: const Color(0xFFE9D9A8),
                ),
              ),
          ],
        ),
      );
}
