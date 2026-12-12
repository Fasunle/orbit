import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 23 · Report and block (Report.dc.html).
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, this.name = 'Tolu'});
  final String name;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const _reasons = [
    'Fake profile or scam',
    'Asking for money or coins',
    'Inappropriate photos',
    'Harassment or threats',
    'Seems under 18',
    'Something else',
  ];

  String? _reason;
  bool _block = true;

  @override
  Widget build(BuildContext context) {
    final n = widget.name;
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Report and block',
          onBack: () => goBack(context, Routes.chats),
        ),
        Row(
          spacing: 12,
          children: [
            const Avatar('T', size: 52, colors: OrbitGradients.tealViolet),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      const Icon(
                        Icons.flag_outlined,
                        size: 18,
                        color: OrbitColors.red,
                      ),
                      Text(
                        'Report $n',
                        style: OrbitText.display(
                          size: 18,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    "$n won't know who reported them.",
                    style: OrbitText.body(size: 13, color: OrbitColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        RadioGroup<String>(
          groupValue: _reason,
          onChanged: (v) => setState(() => _reason = v),
          child: GroupCard(
            indent: 14,
            children: [
              for (final r in _reasons)
                InkWell(
                  onTap: () => setState(() => _reason = r),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 14, right: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text(r, style: OrbitText.body())),
                        Radio<String>(
                          value: r,
                          activeColor: OrbitColors.magenta,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        GroupCard(
          children: [
            GroupRow(
              icon: Icons.block_rounded,
              iconColor: OrbitColors.red,
              iconBackground: OrbitColors.tintRed,
              title: 'Also block $n',
              trailing: NeonToggle(
                value: _block,
                semanticLabel: 'Also block $n',
                onChanged: (v) => setState(() => _block = v),
              ),
            ),
          ],
        ),
        const Spacer(),
        NeonButton(
          label: 'Send report',
          onPressed: _reason == null
              ? null
              : () {
                  showOrbitToast(
                    context,
                    _block
                        ? 'Report sent. $n is blocked.'
                        : 'Report sent. Thanks for keeping ORBIT safe.',
                  );
                  goBack(context, Routes.chats);
                },
        ),
        LinkButton(
          'Cancel',
          size: 14,
          weight: FontWeight.w600,
          onPressed: () => goBack(context, Routes.chats),
        ),
      ],
    );
  }
}
