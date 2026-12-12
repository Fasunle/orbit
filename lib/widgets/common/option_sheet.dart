import 'package:material_ui/material_ui.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';

/// Bottom sheet frame from the mockups' sheets: surface 1, radius 28 at the
/// top, a #3B3766 top border and a 40 x 5 handle.
class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: OrbitColors.surface1,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: OrbitColors.border2)),
      ),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: OrbitColors.border2,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

/// Lets the person pick one value from a list (birthday day, month, year).
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required List<T> options,
  required T selected,
  String Function(T)? labelOf,
}) {
  final label = labelOf ?? (T v) => '$v';
  final index = options.indexOf(selected);
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: const Color(0x00000000),
    barrierColor: const Color(0x99050410),
    isScrollControlled: true,
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.5,
      ),
      child: SheetFrame(
        child: _OptionList<T>(
          options: options,
          selected: selected,
          label: label,
          initialOffset: index > 3 ? (index - 3) * _OptionList.itemExtent : 0,
        ),
      ),
    ),
  );
}

class _OptionList<T> extends StatefulWidget {
  const _OptionList({
    required this.options,
    required this.selected,
    required this.label,
    required this.initialOffset,
  });

  static const itemExtent = 48.0;

  final List<T> options;
  final T selected;
  final String Function(T) label;
  final double initialOffset;

  @override
  State<_OptionList<T>> createState() => _OptionListState<T>();
}

class _OptionListState<T> extends State<_OptionList<T>> {
  late final _scroll = ScrollController(
    initialScrollOffset: widget.initialOffset,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      controller: _scroll,
      itemExtent: _OptionList.itemExtent,
      itemCount: widget.options.length,
      itemBuilder: (context, i) {
        final value = widget.options[i];
        final isSelected = value == widget.selected;
        return Semantics(
          selected: isSelected,
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).pop(value),
            child: Center(
              child: Text(
                widget.label(value),
                style: OrbitText.body(
                  size: 15,
                  weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? OrbitColors.cyan : OrbitColors.white,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
