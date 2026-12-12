import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../services/device_services.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';
import 'sell_coins_screen.dart';

/// Screen 18 · Cash out (CashOut.dc.html).
class CashOutScreen extends ConsumerStatefulWidget {
  const CashOutScreen({super.key});

  @override
  ConsumerState<CashOutScreen> createState() => _CashOutScreenState();
}

class _CashOutScreenState extends ConsumerState<CashOutScreen> {
  bool _busy = false;

  Future<void> _cashOut() async {
    setState(() => _busy = true);
    final ok = await ref.read(paymentServiceProvider).cashOut(0);
    if (!mounted) return;
    setState(() => _busy = false);
    showOrbitToast(
      context,
      ok ? 'Cash-out on its way. Usually arrives the same day.' : 'Cash-out failed',
      error: !ok,
    );
    if (ok) context.go(Routes.wallet);
  }

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Cash out',
          onBack: () => goBack(context, Routes.wallet),
        ),
        NeonCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            spacing: 6,
            children: [
              Text(
                'Available to cash out',
                style: OrbitText.body(size: 12, color: OrbitColors.muted),
              ),
              Text(
                '₦[AMOUNT]',
                style: OrbitText.display(size: 30, color: OrbitColors.green),
              ),
            ],
          ),
        ),
        const SectionLabel('Send to'),
        NeonCard(
          padding: const EdgeInsets.all(14),
          borderColor: OrbitColors.violet,
          child: Row(
            spacing: 12,
            children: [
              const IconCircle(
                icon: Icons.account_balance_outlined,
                size: 40,
                square: true,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      '[Bank name] ••••4821',
                      style: OrbitText.body(weight: FontWeight.w600),
                    ),
                    Text(
                      'Kemi Adeyemi · name matches',
                      style: OrbitText.body(size: 12, color: OrbitColors.green),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.check_circle_rounded,
                color: OrbitColors.magenta,
              ),
            ],
          ),
        ),
        TapCard(
          borderColor: OrbitColors.border2,
          padding: const EdgeInsets.symmetric(vertical: 14),
          onTap: () => showOrbitToast(context, 'Adding bank accounts is coming soon'),
          child: Text(
            '+ Add another bank account',
            textAlign: TextAlign.center,
            style: OrbitText.body(
              weight: FontWeight.w600,
              color: OrbitColors.cyan,
            ),
          ),
        ),
        NeonCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 10,
            children: [
              for (final (l, v) in const [
                ('Amount', '₦[AMOUNT]'),
                ('Transfer fee', '₦[AMOUNT]'),
                ('Arrives', 'Usually the same day'),
              ])
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l,
                      style: OrbitText.body(size: 13, color: OrbitColors.muted),
                    ),
                    Text(v, style: OrbitText.body(size: 13)),
                  ],
                ),
            ],
          ),
        ),
        const InfoNote(
          "Your first cash-out needs a quick identity check. It keeps "
          "everyone's money safe.",
          icon: Icons.shield_outlined,
        ),
        const Spacer(),
        NeonButton(
          label: _busy ? 'Sending…' : 'Cash out ₦[AMOUNT]',
          onPressed: _busy ? null : _cashOut,
        ),
      ],
    );
  }
}
