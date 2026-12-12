import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'coin.dart';
import 'motion.dart';

/// One falling coin: x position and size in the 390-wide mockup frame, fall
/// time and start delay in seconds.
class CoinDrop {
  const CoinDrop(this.left, this.size, this.duration, this.delay);
  final double left;
  final double size;
  final double duration;
  final double delay;
}

/// The 18 coins from CoinBurst.dc.html.
const coinBurstDrops = [
  CoinDrop(175, 14, 3.23, 2.27),
  CoinDrop(47, 14, 2.75, 1.97),
  CoinDrop(269, 26, 2.74, 0.52),
  CoinDrop(45, 14, 3.48, 0.58),
  CoinDrop(299, 14, 2.96, 0.3),
  CoinDrop(305, 18, 2.68, 1.41),
  CoinDrop(33, 26, 2.81, 1.34),
  CoinDrop(83, 18, 3.51, 1.3),
  CoinDrop(62, 22, 3.62, 1.4),
  CoinDrop(59, 14, 2.7, 1.31),
  CoinDrop(326, 26, 3.69, 0.49),
  CoinDrop(170, 22, 4.08, 1.12),
  CoinDrop(163, 18, 2.89, 0.6),
  CoinDrop(51, 22, 3.44, 1.38),
  CoinDrop(239, 14, 4.17, 0.69),
  CoinDrop(272, 18, 3.81, 1.0),
  CoinDrop(260, 14, 4.14, 1.01),
  CoinDrop(295, 22, 4.0, 1.38),
];

/// Coin rain (`nFall`): coins fall from -80 to 880 px turning 540 degrees,
/// fading in by 12% and out by the end. Plays once (purchases and invite
/// rewards); set [loop] to keep it going. Put it in a `Positioned.fill`.
/// With reduce motion on, nothing is drawn.
class CoinRain extends StatefulWidget {
  const CoinRain({super.key, this.drops = coinBurstDrops, this.loop = false});

  final List<CoinDrop> drops;
  final bool loop;

  @override
  State<CoinRain> createState() => CoinRainState();
}

class CoinRainState extends State<CoinRain>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _elapsed = ValueNotifier<double>(0);

  double get _total => widget.drops
      .map((d) => d.delay + d.duration)
      .fold(0.0, (a, b) => a > b ? a : b);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive && _elapsed.value == 0) {
      _ticker.start();
    }
  }

  /// Starts the rain again from the top.
  void replay() {
    if (reduceMotion(context)) return;
    _ticker.stop();
    _elapsed.value = 0;
    _ticker.start();
  }

  void _onTick(Duration d) {
    final s = d.inMicroseconds / 1e6;
    _elapsed.value = s;
    if (!widget.loop && s > _total) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _elapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _RainPainter(widget.drops, _elapsed, widget.loop),
        ),
      ),
    );
  }
}

class _RainPainter extends CustomPainter {
  _RainPainter(this.drops, this.elapsed, this.loop) : super(repaint: elapsed);

  final List<CoinDrop> drops;
  final ValueNotifier<double> elapsed;
  final bool loop;

  static const _frameWidth = 390.0;
  static const _frameHeight = 844.0;

  @override
  void paint(Canvas canvas, Size size) {
    final xScale = size.width / _frameWidth;
    final fall = 960 * size.height / _frameHeight;
    for (final d in drops) {
      var local = elapsed.value - d.delay;
      if (local < 0) continue;
      if (loop) {
        local %= d.duration;
      } else if (local > d.duration) {
        continue;
      }
      final t = local / d.duration;
      final opacity = t < 0.12 ? t / 0.12 : 1 - (t - 0.12) / 0.88;
      final center = Offset(
        d.left * xScale + d.size / 2,
        -80 + fall * t + d.size / 2,
      );
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(t * 3 * 3.141592653589793);
      CoinPainter.paintCoin(
        canvas,
        Offset.zero,
        d.size,
        glowRadius: 6,
        glowColor: const Color(0xCCFFC83D),
        opacity: opacity,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_RainPainter old) =>
      old.drops != drops || old.loop != loop || old.elapsed != elapsed;
}
