import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../../data/mock_data.dart';
import '../../router/routes.dart';
import '../../data/repositories/auth_repository.dart';
import '../../state/auth_flow.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/onboarding_header.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 26 · Phone code (PhoneCode.dc.html). Step 1 of 6.
class PhoneCodeScreen extends ConsumerStatefulWidget {
  const PhoneCodeScreen({super.key});

  @override
  ConsumerState<PhoneCodeScreen> createState() => _PhoneCodeScreenState();
}

class _PhoneCodeScreenState extends ConsumerState<PhoneCodeScreen> {
  static const _length = 6;

  late final _code = TextEditingController(
    text: ref.read(appConfigProvider).useMockBackend ? MockData.otpPrefill : '',
  );

  /// Entered on Welcome. The fallback only matters in the dev gallery.
  String get _phone => ref.read(signInPhoneProvider) ?? MockData.phoneNumber;
  final _focus = FocusNode();
  Timer? _timer;
  int _secondsLeft = AppConstants.resendSeconds;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
    _startCountdown(AppConstants.resendSeconds);
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    setState(() => _secondsLeft = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      setState(() => _secondsLeft = (_secondsLeft - 1).clamp(0, seconds));
    });
  }

  Future<void> _resend() async {
    final ok = await runGuarded(
      context,
      () => ref.read(authRepositoryProvider).sendCode(_phone),
    );
    if (ok) _startCountdown(60);
  }

  Future<void> _verify() => completeSignIn(
        context,
        ref,
        () => ref
            .read(authRepositoryProvider)
            .verifyCode(_phone, _code.text),
      );

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _countdown {
    final m = _secondsLeft ~/ 60;
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final muted13 = OrbitText.body(size: 13, color: OrbitColors.muted);
    final cyan13 = OrbitText.body(size: 13, color: OrbitColors.cyan);
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      gap: 18,
      children: [
        OnboardingTopBar(
          step: 1,
          onBack: () => goBack(context, Routes.welcome),
        ),
        const StepProgress(step: 1),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const ShimmerHeading(
              [
                ShimmerSpan('Enter the '),
                ShimmerSpan('code', color: OrbitColors.cyan),
                ShimmerSpan('.'),
              ],
              size: 30,
            ),
            Text(
              'We sent a 6-digit code by SMS to ${maskPhone(_phone)}.',
              style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
            ),
          ],
        ),
        _OtpBoxes(code: _code, focus: _focus, length: _length),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (_secondsLeft > 0)
              Text('Resend code in $_countdown', style: muted13)
            else
              GestureDetector(
                onTap: _resend,
                child: Text('Resend code', style: cyan13),
              ),
            GestureDetector(
              onTap: () => goBack(context, Routes.welcome),
              child: Text('Wrong number?', style: cyan13),
            ),
          ],
        ),
        const Spacer(),
        Text(
          "Didn't get it? You can get the code by voice call after 60 "
          'seconds.',
          textAlign: TextAlign.center,
          style: OrbitText.body(size: 12, color: OrbitColors.muted),
        ),
        NeonButton(
          label: 'Verify',
          onPressed: _code.text.length == _length ? _verify : null,
        ),
      ],
    );
  }
}

/// Six 60 px boxes over a hidden text field. The next box to fill has the
/// cyan border and the "|" cursor, as in the mockup.
class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes({
    required this.code,
    required this.focus,
    required this.length,
  });

  final TextEditingController code;
  final FocusNode focus;
  final int length;

  @override
  Widget build(BuildContext context) {
    final text = code.text;
    final digit = OrbitText.display(size: 24, weight: FontWeight.w600);
    return Semantics(
      label: '6-digit code',
      value: text,
      textField: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: focus.requestFocus,
        child: Stack(
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: code,
                  focusNode: focus,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  maxLength: length,
                  showCursor: false,
                  enableInteractiveSelection: false,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            ExcludeSemantics(
              child: Row(
                spacing: 8,
                children: [
                  for (var i = 0; i < length; i++)
                    Expanded(
                      child: i == text.length
                          ? Container(
                              height: 60,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: OrbitColors.surface1,
                                border: Border.all(
                                  color: OrbitColors.cyan,
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text('|', style: digit),
                            )
                          : NeonCard(
                              height: 60,
                              radius: 14,
                              alignment: Alignment.center,
                              child: Text(
                                i < text.length ? text[i] : '',
                                style: digit,
                              ),
                            ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
