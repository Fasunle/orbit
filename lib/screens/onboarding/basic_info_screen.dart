import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../router/routes.dart';
import '../../state/auth_flow.dart';
import '../../state/onboarding_state.dart';
import '../../state/session.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/onboarding_header.dart';
import '../../widgets/common/option_sheet.dart';
import '../../widgets/common/orbit_field.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/select_chip.dart';
import '../../widgets/neon/neon.dart';

/// Screen 27 · Basic info (BasicInfo.dc.html). Step 2 of 6.
class BasicInfoScreen extends ConsumerStatefulWidget {
  const BasicInfoScreen({super.key});

  @override
  ConsumerState<BasicInfoScreen> createState() => _BasicInfoScreenState();
}

class _BasicInfoScreenState extends ConsumerState<BasicInfoScreen> {
  late final _name = TextEditingController(
    text: ref.read(onboardingProvider).firstName,
  );

  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Creates the account on first pass (the API checks the age), then saves
  /// the basics to the profile.
  Future<void> _continue() async {
    setState(() => _saving = true);
    final ok = await runGuarded(
      context,
      () => ref.read(sessionProvider.notifier).saveBasics(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) context.push(Routes.interests);
  }

  Future<void> _pickBirthday({
    required List<int> options,
    required int selected,
    String Function(int)? labelOf,
    required void Function(int) apply,
  }) async {
    final value = await showOptionSheet<int>(
      context,
      options: options,
      selected: selected,
      labelOf: labelOf,
    );
    if (value != null) apply(value);
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingProvider);
    final ctrl = ref.read(onboardingProvider.notifier);
    final today = DateTime.now();
    final age = ageOn(draft.birthday, today);
    final b = draft.birthday;

    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      gap: 16,
      children: [
        OnboardingTopBar(
          step: 2,
          onBack: () => goBack(context, Routes.phoneCode),
        ),
        const StepProgress(step: 2),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            ShimmerHeading.text('The basics.', size: 30),
            Text(
              'Your first name and age show on your profile. Your birthday '
              'stays private.',
              style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            const FieldLabel('First name'),
            OrbitTextField(
              controller: _name,
              semanticLabel: 'First name',
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.givenName],
              textInputAction: TextInputAction.done,
              onChanged: ctrl.setFirstName,
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            const FieldLabel('Birthday'),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  flex: 10,
                  child: _DropdownBox(
                    label: 'Day',
                    value: '${b.day}',
                    onTap: () => _pickBirthday(
                      options: [
                        for (var d = 1; d <= daysInMonth(b.year, b.month); d++)
                          d,
                      ],
                      selected: b.day,
                      apply: (d) => ctrl.setBirthday(day: d),
                    ),
                  ),
                ),
                Expanded(
                  flex: 10,
                  child: _DropdownBox(
                    label: 'Month',
                    value: AppConstants.monthNames[b.month - 1],
                    onTap: () => _pickBirthday(
                      options: [for (var m = 1; m <= 12; m++) m],
                      selected: b.month,
                      labelOf: (m) => AppConstants.monthNames[m - 1],
                      apply: (m) => ctrl.setBirthday(month: m),
                    ),
                  ),
                ),
                Expanded(
                  flex: 14,
                  child: _DropdownBox(
                    label: 'Year',
                    value: '${b.year}',
                    onTap: () => _pickBirthday(
                      options: [
                        for (var y = today.year; y >= today.year - 100; y--) y,
                      ],
                      selected: b.year,
                      apply: (y) => ctrl.setBirthday(year: y),
                    ),
                  ),
                ),
              ],
            ),
            Text(
              "You're $age. You must be 18 or older.",
              style: OrbitText.body(
                size: 12,
                color: age >= 18 ? OrbitColors.green : OrbitColors.red,
              ),
            ),
          ],
        ),
        _ChipGroup(
          label: 'I am',
          options: AppConstants.genderOptions,
          isSelected: (o) => o == draft.gender,
          onTap: ctrl.setGender,
        ),
        _ChipGroup(
          label: 'I want to meet',
          options: AppConstants.wantToMeetOptions,
          isSelected: (o) => o == draft.wantToMeet,
          onTap: ctrl.setWantToMeet,
        ),
        _ChipGroup(
          label: 'Here for',
          options: AppConstants.hereForOptions,
          isSelected: draft.hereFor.contains,
          onTap: ctrl.toggleHereFor,
        ),
        const Spacer(),
        NeonButton(
          label: _saving ? 'Saving…' : 'Continue',
          onPressed: draft.basicsComplete(today) && !_saving ? _continue : null,
        ),
      ],
    );
  }
}

/// A birthday part: neon card, 52 high, value and a down chevron.
class _DropdownBox extends StatelessWidget {
  const _DropdownBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      value: value,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: FieldBox(
          focused: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(value, style: OrbitText.body(size: 15)),
              OrbitIcons.chevronDown(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({
    required this.label,
    required this.options,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final List<String> options;
  final bool Function(String) isSelected;
  final void Function(String) onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        FieldLabel(label),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options)
              SelectChip(
                label: o,
                selected: isSelected(o),
                onTap: () => onTap(o),
              ),
          ],
        ),
      ],
    );
  }
}
