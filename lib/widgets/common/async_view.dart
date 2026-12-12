import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../neon/neon.dart';

/// Renders an [AsyncValue]: an orbit spinner while loading, a friendly
/// error with "Try again" on failure, and [data] once it arrives. Keeps the
/// last data visible while refreshing.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.expand = true,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;

  /// Centre the loading and error states in the available space.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v.hasValue) return data(v.requireValue);
    final Widget state = v.hasError
        ? ErrorPanel(error: v.error!, onRetry: onRetry)
        : const Padding(
            padding: EdgeInsets.all(24),
            child: OrbitSpinner(),
          );
    return expand ? Center(child: state) : state;
  }
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  static String messageFor(Object error) => error is ApiException
      ? error.message
      : 'Something went wrong. Try again.';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          const Icon(
            Icons.wifi_tethering_error_rounded,
            size: 36,
            color: OrbitColors.red,
          ),
          Text(
            messageFor(error),
            textAlign: TextAlign.center,
            style: OrbitText.body(color: OrbitColors.muted, height: 1.5),
          ),
          if (onRetry != null)
            SizedBox(
              width: 180,
              child: NeonButton(
                label: 'Try again',
                height: 48,
                onPressed: onRetry,
              ),
            ),
        ],
      ),
    );
  }
}
