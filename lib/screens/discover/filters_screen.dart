import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/auth_flow.dart';
import '../../state/data_providers.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/select_chip.dart';
import '../../widgets/neon/neon.dart';

/// Screen 12 · Discovery filters (Filters.dc.html).
class FiltersScreen extends ConsumerWidget {
  const FiltersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(filtersProvider);
    final ctrl = ref.read(filtersProvider.notifier);
    // The API has no match count yet; the mock backend shows a guess that
    // reacts to the filters.
    final mock = ref.watch(appConfigProvider).useMockBackend;
    final count = (f.maxAge - f.minAge) * 6 + f.distanceKm * 4 +
        f.lookingFor.length * 4;

    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Who you see',
          onBack: () => goBack(context, Routes.discover),
          trailing: LinkButton('Reset', onPressed: ctrl.reset),
        ),
        _SliderCard(
          title: 'Age',
          value: '${f.minAge} to ${f.maxAge}',
          slider: RangeSlider(
            min: 18,
            max: 60,
            values: RangeValues(f.minAge.toDouble(), f.maxAge.toDouble()),
            semanticFormatterCallback: (v) => '${v.round()}',
            onChanged: (v) => ctrl.update(
              f.copyWith(minAge: v.start.round(), maxAge: v.end.round()),
            ),
          ),
        ),
        _SliderCard(
          title: 'Distance',
          value: 'Within ${f.distanceKm} km',
          slider: Slider(
            min: 1,
            max: 50,
            value: f.distanceKm.toDouble(),
            onChanged: (v) => ctrl.update(f.copyWith(distanceKm: v.round())),
          ),
        ),
        _ChipGroup(
          title: 'Show me',
          options: const ['Women', 'Men', 'Everyone'],
          isSelected: (o) => f.showMe == o,
          onTap: (o) => ctrl.update(f.copyWith(showMe: o)),
        ),
        _ChipGroup(
          title: 'Looking for',
          options: const ['Friendship', 'Dating', 'Networking'],
          isSelected: f.lookingFor.contains,
          onTap: (o) {
            final next = {...f.lookingFor};
            if (!next.remove(o)) next.add(o);
            if (next.isNotEmpty) ctrl.update(f.copyWith(lookingFor: next));
          },
        ),
        GroupCard(
          children: [
            for (final (icon, t, s) in const [
              (Icons.flag_outlined, 'Nationality', 'Any'),
              (Icons.church_outlined, 'Religion', 'Any'),
              (Icons.interests_outlined, 'Shared interests', 'At least 2'),
            ])
              GroupRow(
                icon: icon,
                title: t,
                subtitle: s,
                onTap: () => showOrbitToast(context, '$t options coming soon'),
              ),
          ],
        ),
        Text(
          'Religion and nationality filters only match people who chose to '
          'show them.',
          style: OrbitText.body(size: 12, height: 1.5, color: OrbitColors.muted),
        ),
        const Spacer(),
        NeonButton(
          label: mock ? 'Show $count people' : 'Show people',
          onPressed: () async {
            // Saved as the account's discovery preferences.
            final ok = await runGuarded(context, ctrl.save);
            if (!ok || !context.mounted) return;
            ref.invalidate(deckProvider);
            context.go(Routes.matching);
          },
        ),
      ],
    );
  }
}

class _SliderCard extends StatelessWidget {
  const _SliderCard({
    required this.title,
    required this.value,
    required this.slider,
  });

  final String title;
  final String value;
  final Widget slider;

  @override
  Widget build(BuildContext context) {
    return NeonCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: OrbitText.body(weight: FontWeight.w600)),
              Text(
                value,
                style: OrbitText.body(
                  weight: FontWeight.w600,
                  color: OrbitColors.cyan,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: OrbitColors.magenta,
              inactiveTrackColor: OrbitColors.border1,
              thumbColor: OrbitColors.white,
              overlayColor: const Color(0x33D61F73),
              rangeThumbShape:
                  const RoundRangeSliderThumbShape(enabledThumbRadius: 12),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
              showValueIndicator: ShowValueIndicator.never,
            ),
            child: slider,
          ),
        ],
      ),
    );
  }
}

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({
    required this.title,
    required this.options,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final List<String> options;
  final bool Function(String) isSelected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(title, style: OrbitText.body(weight: FontWeight.w600)),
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
