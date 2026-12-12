import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/state/onboarding_state.dart';
import 'package:orbit/theme/css_gradient.dart';
import 'package:orbit/widgets/neon/neon_flicker.dart';

void main() {
  group('CssLinearGradient', () {
    test('90deg runs left edge to right edge', () {
      final (a, b) = CssLinearGradient.endpoints(
        90,
        const Rect.fromLTWH(0, 0, 200, 56),
      );
      expect(a.dx, closeTo(0, 1e-9));
      expect(b.dx, closeTo(200, 1e-9));
      expect(a.dy, closeTo(28, 1e-9));
    });

    test('160deg line is long enough to reach the corners', () {
      const rect = Rect.fromLTWH(0, 0, 120, 160);
      final (a, b) = CssLinearGradient.endpoints(160, rect);
      final rad = 160 * math.pi / 180;
      final expected =
          (120 * math.sin(rad)).abs() + (160 * math.cos(rad)).abs();
      expect((b - a).distance, closeTo(expected, 1e-9));
      expect(b.dy, greaterThan(a.dy)); // points mostly down
    });
  });

  group('ageOn', () {
    test('matches the BasicInfo mockup', () {
      expect(ageOn(DateTime(1997, 3, 14), DateTime(2026, 12, 11)), 29);
    });

    test('counts the birthday itself', () {
      expect(ageOn(DateTime(2008, 12, 11), DateTime(2026, 12, 11)), 18);
      expect(ageOn(DateTime(2008, 12, 12), DateTime(2026, 12, 11)), 17);
    });
  });

  test('daysInMonth handles leap years', () {
    expect(daysInMonth(2024, 2), 29);
    expect(daysInMonth(2025, 2), 28);
  });

  test('neon flicker dims at 20% and 63% only', () {
    expect(NeonFlicker.intensity(0.1), 1);
    expect(NeonFlicker.intensity(0.2), 0);
    expect(NeonFlicker.intensity(0.63), 0);
    expect(NeonFlicker.intensity(0.9), 1);
  });
}
