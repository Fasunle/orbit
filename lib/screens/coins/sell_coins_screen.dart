import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';
import '../social/connections_screen.dart';

/// Screen 17 · Sell coins (SellCoins.dc.html).
class SellCoinsScreen extends StatefulWidget {
  const SellCoinsScreen({super.key});

  @override
  State<SellCoinsScreen> createState() => _SellCoinsScreenState();
}

class _SellCoinsScreenState extends State<SellCoinsScreen> {
  static const _max = 60;
  int _tab = 0;
  int _amount = 50;

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Sell coins',
          onBack: () => goBack(context, Routes.wallet),
        ),
        Segmented(
          labels: const ['Sell', 'Your listings · 1'],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        if (_tab == 1)
          NeonCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              spacing: 12,
              children: [
                const CoinIcon(size: 28),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        '40 coins listed',
                        style: OrbitText.body(weight: FontWeight.w600),
                      ),
                      Text(
                        '₦[PRICE] per coin · listed yesterday',
                        style: OrbitText.body(
                          size: 12,
                          color: OrbitColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                LinkButton(
                  'Cancel',
                  color: OrbitColors.red,
                  onPressed: () => showOrbitToast(context, 'Listing cancelled'),
                ),
              ],
            ),
          )
        else ...[
          NeonCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              spacing: 12,
              children: [
                Text(
                  'How many coins',
                  style: OrbitText.body(size: 12, color: OrbitColors.muted),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 18,
                  children: [
                    _Step(
                      label: '−',
                      semantic: 'Fewer coins',
                      onTap: _amount > 10
                          ? () => setState(() => _amount -= 10)
                          : null,
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        const CoinIcon(size: 26),
                        Text(
                          '$_amount',
                          style: OrbitText.display(
                            size: 32,
                            color: OrbitColors.gold,
                          ),
                        ),
                      ],
                    ),
                    _Step(
                      label: '+',
                      semantic: 'More coins',
                      onTap: _amount < _max
                          ? () => setState(() => _amount += 10)
                          : null,
                    ),
                  ],
                ),
                Text(
                  'You can sell up to $_max coins',
                  style: OrbitText.body(size: 12, color: OrbitColors.muted),
                ),
              ],
            ),
          ),
          NeonCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              spacing: 10,
              children: [
                const _Line('Price per coin', '₦[PRICE]', bold: true),
                _Line('Market', '₦[PRICE]', color: OrbitColors.muted),
                Container(height: 1, color: OrbitColors.border1),
                const _Line('Sale value', '₦[AMOUNT]'),
                const _Line('Platform fee ([X]%)', '−₦[AMOUNT]'),
                const _Line(
                  'You get',
                  '₦[AMOUNT]',
                  bold: true,
                  color: OrbitColors.green,
                ),
              ],
            ),
          ),
          const InfoNote(
            'Only coins you earned or bought on the web can be sold. Coins '
            'bought through the App Store or Google Play stay in your wallet.',
          ),
          const Spacer(),
          NeonButton(
            label: 'List $_amount coins for sale',
            onPressed: () {
              showOrbitToast(context, '$_amount coins listed for sale');
              setState(() => _tab = 1);
            },
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.semantic, this.onTap});
  final String label;
  final String semantic;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: semantic,
        button: true,
        child: Material(
          color: OrbitColors.surface3,
          shape: const CircleBorder(
            side: BorderSide(color: OrbitColors.border2),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Text(
                  label,
                  style: OrbitText.body(
                    size: 22,
                    color: onTap == null
                        ? OrbitColors.border2
                        : OrbitColors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false, this.color});
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: OrbitText.body(
              size: 13,
              color: bold ? OrbitColors.white : OrbitColors.muted,
              weight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: OrbitText.body(
              size: bold ? 15 : 13,
              weight: bold ? FontWeight.w600 : FontWeight.w400,
              color: color ?? OrbitColors.white,
            ),
          ),
        ],
      );
}

/// Cyan info panel with an icon.
class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline_rounded});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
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
            Icon(icon, size: 18, color: OrbitColors.cyan),
            Expanded(
              child: Text(
                text,
                style: OrbitText.body(
                  size: 12,
                  height: 1.5,
                  color: const Color(0xFFCDEFFF),
                ),
              ),
            ),
          ],
        ),
      );
}
