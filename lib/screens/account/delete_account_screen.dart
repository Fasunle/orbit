import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/auth_flow.dart';
import '../../state/session.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/common/select_chip.dart';

/// Screen 33 · Delete account (DeleteAccount.dc.html).
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  String? _why;

  Future<void> _confirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OrbitColors.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OrbitRadii.card),
          side: const BorderSide(color: OrbitColors.red),
        ),
        title: Text(
          'Delete your account?',
          style: OrbitText.display(size: 18, weight: FontWeight.w600),
        ),
        content: Text(
          'You can log back in within 30 days to change your mind.',
          style: OrbitText.body(color: OrbitColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: OrbitText.body()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Delete',
              style: OrbitText.body(
                weight: FontWeight.w600,
                color: OrbitColors.red,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    // On success the session signs out and the router opens Welcome.
    await runGuarded(
      context,
      () => ref.read(sessionProvider.notifier).deleteAccount(reason: _why),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coins = ref.watch(coinsProvider);
    final points = [
      (Icons.person_remove_outlined,
          'Your profile, photos, chats and connections are removed.'),
      (Icons.toll_outlined,
          'Your $coins coins are lost. Sell or cash out first if you can.'),
      (Icons.history_rounded,
          'You have 30 days to change your mind by logging back in.'),
      (Icons.receipt_long_outlined,
          'Plans bought through the App Store or Google Play must be '
              'cancelled there.'),
    ];
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Delete account',
          onBack: () => goBack(context, Routes.settings),
        ),
        const Center(
          child: IconCircle(
            icon: Icons.sentiment_dissatisfied_outlined,
            size: 72,
            background: OrbitColors.tintRed,
            color: OrbitColors.red,
          ),
        ),
        Text(
          "We're sorry to see you go",
          textAlign: TextAlign.center,
          style: OrbitText.display(size: 20),
        ),
        const SectionLabel('What happens'),
        for (final (icon, text) in points)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Icon(icon, size: 18, color: OrbitColors.red),
              Expanded(
                child: Text(
                  text,
                  style: OrbitText.body(size: 13, height: 1.5),
                ),
              ),
            ],
          ),
        const SectionLabel('Why are you leaving? (optional)'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in const [
              'Met someone',
              'Too few people nearby',
              'Too expensive',
              'Other',
            ])
              SelectChip(
                label: r,
                selected: _why == r,
                onTap: () => setState(() => _why = _why == r ? null : r),
              ),
          ],
        ),
        LinkButton(
          'Download a copy of your data first',
          color: OrbitColors.cyan,
          weight: FontWeight.w600,
          onPressed: () =>
              showOrbitToast(context, "We'll email your data within 48 hours"),
        ),
        const Spacer(),
        SecondaryButton(
          label: 'Delete my account',
          foreground: OrbitColors.red,
          borderColor: OrbitColors.red,
          onPressed: _confirm,
        ),
        SecondaryButton(
          label: 'Keep my account',
          onPressed: () => goBack(context, Routes.settings),
        ),
      ],
    );
  }
}
