import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../data/mock_data.dart';
import '../../router/routes.dart';
import '../../data/repositories/auth_repository.dart';
import '../../state/auth_flow.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/option_sheet.dart';
import '../../widgets/common/orbit_field.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/neon/neon.dart';

/// Screen 9 · Welcome and sign-up (Welcome.dc.html).
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  static const _side = EdgeInsets.symmetric(horizontal: 24);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.read(authRepositoryProvider);
    return OrbitScreen(
      // The hero cancels the top padding (margin: -20px -24px 0), so the
      // side padding is applied per item instead.
      padding: const EdgeInsets.only(bottom: 24),
      gap: 14,
      children: [
        const SizedBox(height: 330, child: _HeroCards()),
        Padding(
          padding: _side,
          child: ShimmerHeading(
            const [
              ShimmerSpan('Meet people who are '),
              ShimmerSpan('really', color: OrbitColors.cyan),
              ShimmerSpan(' out there.'),
            ],
            size: 28,
          ),
        ),
        Padding(
          padding: _side,
          child: Text(
            'Verified photos, a real location check and filters for what '
            'matters to you.',
            style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
          ),
        ),
        const Spacer(),
        Padding(
          padding: _side,
          child: Column(
            spacing: 10,
            children: [
              NeonButton(
                label: 'Continue with phone number',
                onPressed: () async {
                  final phone = await _askForPhone(
                    context,
                    initial: ref.read(signInPhoneProvider) ??
                        (ref.read(appConfigProvider).useMockBackend
                            ? MockData.phoneNumber
                            : ''),
                    send: auth.sendCode,
                  );
                  if (phone == null || !context.mounted) return;
                  ref.read(signInPhoneProvider.notifier).set(phone);
                  context.push(Routes.phoneCode);
                },
              ),
              SecondaryButton(
                label: 'Continue with Apple',
                background: OrbitColors.white,
                foreground: OrbitColors.bg,
                leading: OrbitIcons.apple(),
                onPressed: () =>
                    completeSignIn(context, ref, auth.signInWithApple),
              ),
              SecondaryButton(
                label: 'Continue with Google',
                onPressed: () =>
                    completeSignIn(context, ref, auth.signInWithGoogle),
              ),
            ],
          ),
        ),
        Padding(
          padding: _side,
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'You must be 18 or older. By continuing you agree '
                      'to the ',
                ),
                TextSpan(text: 'Terms', style: _link),
                const TextSpan(text: ' and '),
                TextSpan(text: 'Privacy Policy', style: _link),
                const TextSpan(text: '.'),
              ],
            ),
            textAlign: TextAlign.center,
            style: OrbitText.body(
              size: 11,
              height: 1.5,
              color: OrbitColors.muted,
            ),
          ),
        ),
      ],
    );
  }

  static final _link = OrbitText.body(
    size: 11,
    height: 1.5,
    color: OrbitColors.cyan,
    decoration: TextDecoration.underline,
    decorationColor: OrbitColors.cyan,
  );
}

/// Asks for the phone number and sends the code. Returns the number once
/// the code is on its way, or null if the sheet was dismissed.
Future<String?> _askForPhone(
  BuildContext context, {
  required String initial,
  required Future<void> Function(String phone) send,
}) =>
    showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0x00000000),
      barrierColor: const Color(0x99050410),
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SheetFrame(
          child: _PhoneSheet(initial: initial, send: send),
        ),
      ),
    );

class _PhoneSheet extends StatefulWidget {
  const _PhoneSheet({required this.initial, required this.send});

  final String initial;
  final Future<void> Function(String phone) send;

  @override
  State<_PhoneSheet> createState() => _PhoneSheetState();
}

class _PhoneSheetState extends State<_PhoneSheet> {
  late final _phone = TextEditingController(text: widget.initial);
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _phone.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  /// The API accepts E.164 and local Nigerian formats (0803...).
  bool get _valid =>
      _phone.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 10;

  Future<void> _submit() async {
    if (!_valid || _sending) return;
    final phone = _phone.text.trim();
    setState(() => _sending = true);
    final ok = await runGuarded(context, () => widget.send(phone));
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) Navigator.of(context).pop(phone);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            'Your phone number',
            style: OrbitText.display(size: 18, weight: FontWeight.w600),
          ),
          Text(
            "We'll text you a 6-digit code to sign in.",
            style: OrbitText.body(size: 13, color: OrbitColors.muted),
          ),
          OrbitTextField(
            controller: _phone,
            hint: '+234 803 123 4567',
            semanticLabel: 'Phone number',
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
            ],
            textInputAction: TextInputAction.send,
            autofocus: true,
            onSubmitted: (_) => _submit(),
          ),
          NeonButton(
            label: _sending ? 'Sending…' : 'Send code',
            onPressed: _valid && !_sending ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// Three tilted letter cards and the "verified in Lagos" pill. Laid out in
/// the mockup's 390 px frame and centred on wider or narrower phones.
class _HeroCards extends StatelessWidget {
  const _HeroCards();

  static double _deg(double d) => d * math.pi / 180;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: OverflowBox(
        maxWidth: 390,
        minWidth: 390,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 24,
              top: 70,
              child: Transform.rotate(
                angle: _deg(-8),
                child: const _LetterCard(
                  width: 120,
                  height: 160,
                  colors: OrbitGradients.violetMagenta,
                  letter: 'T',
                  fontSize: 44,
                ),
              ),
            ),
            const Positioned(
              left: 134,
              top: 40,
              child: _LetterCard(
                width: 130,
                height: 176,
                colors: OrbitGradients.tealViolet,
                letter: 'A',
                fontSize: 48,
                shadow: BoxShadow(
                  color: Color(0x80000000),
                  offset: Offset(0, 20),
                  blurRadius: 50,
                ),
              ),
            ),
            Positioned(
              right: 22,
              top: 90,
              child: Transform.rotate(
                angle: _deg(9),
                child: const _LetterCard(
                  width: 116,
                  height: 156,
                  colors: OrbitGradients.magentaOrange,
                  letter: 'K',
                  fontSize: 42,
                ),
              ),
            ),
            Positioned(
              left: 112,
              top: 232,
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: OrbitColors.surface2,
                  border: Border.all(color: OrbitColors.cyan),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    OrbitIcons.check(),
                    Text(
                      MockData.verifiedNearbyLabel,
                      style: OrbitText.body(
                        size: 12,
                        weight: FontWeight.w600,
                        color: OrbitColors.cyan,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({
    required this.width,
    required this.height,
    required this.colors,
    required this.letter,
    required this.fontSize,
    this.shadow,
  });

  final double width;
  final double height;
  final List<Color> colors;
  final String letter;
  final double fontSize;
  final BoxShadow? shadow;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: OrbitGradients.card(colors),
          borderRadius: BorderRadius.circular(22),
          boxShadow: shadow == null ? null : [shadow!],
        ),
        child: Text(letter, style: OrbitText.display(size: fontSize)),
      ),
    );
  }
}
