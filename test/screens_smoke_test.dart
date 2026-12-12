import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:orbit/main.dart';
import 'package:orbit/router/router.dart';
import 'package:orbit/screens/gallery/screen_gallery.dart';

/// Opens every screen in the gallery on a 390 x 844 phone and checks that it
/// builds and lays out without throwing.
///
/// Unbounded and Inter aren't bundled, so tests fall back to the square
/// test font, which is much wider than the real fonts. RenderFlex overflow
/// errors are therefore ignored here; check them on a device instead.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final entry in galleryEntries) {
    testWidgets('#${entry.number} ${entry.title} renders', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final errors = <FlutterErrorDetails>[];
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.exceptionAsString();
        if (text.contains('overflowed') ||
            text.contains('google_fonts') ||
            text.contains('GoogleFonts')) {
          return;
        }
        errors.add(details);
      };

      final container = ProviderContainer();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const OrbitApp(),
        ),
      );
      // Preview mode lifts the sign-in checks, as the dev gallery does.
      container.read(devGalleryModeProvider.notifier).set(true);
      container.read(routerProvider).go(entry.route!);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      // Let mock repositories answer so the loaded state is built too.
      await tester.pump(const Duration(milliseconds: 600));

      // Unmount so looping animations and timers stop before the test ends.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
      container.dispose();

      FlutterError.onError = original;
      expect(
        errors.map((e) => e.exceptionAsString()).toList(),
        isEmpty,
      );
    });
  }
}
