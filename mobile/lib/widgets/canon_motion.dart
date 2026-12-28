import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';

/// Motion curves and durations matched to the fahmtools web design tokens.
class CanonCurves {
  static const Curve ease = Cubic(0.2, 0.8, 0.2, 1.0);
  static const Curve spring = Cubic(0.34, 1.5, 0.64, 1.0);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration base = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 360);
  static const Duration flip = Duration(milliseconds: 500);
}

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Subtle diagonal-drifting blueprint pattern behind the hero (`dt-hero-drift`).
class HeroDriftPattern extends StatefulWidget {
  const HeroDriftPattern({super.key, required this.child});

  final Widget child;

  @override
  State<HeroDriftPattern> createState() => _HeroDriftPatternState();
}

class _HeroDriftPatternState extends State<HeroDriftPattern>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
                  stops: [0.25, 1.0],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, _) => CustomPaint(
                    painter: _DriftGridPainter(
                      progress: _ctrl.value,
                      color: p.primary.withValues(alpha: p.isDark ? 0.16 : 0.13),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _DriftGridPainter extends CustomPainter {
  const _DriftGridPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  static const double _cell = 28.0;

  @override
  void paint(Canvas canvas, Size size) {
    final offset = -progress * _cell;
    final linePaint = Paint()
      ..color = color.withValues(alpha: color.a * 0.45)
      ..strokeWidth = 1;
    final dotPaint = Paint()..color = color;

    for (double x = offset; x < size.width + _cell; x += _cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = offset; y < size.height + _cell; y += _cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    for (double x = offset; x < size.width + _cell; x += _cell) {
      for (double y = offset; y < size.height + _cell; y += _cell) {
        canvas.drawRect(Rect.fromLTWH(x - 1, y - 1, 2, 2), dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_DriftGridPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Interactive 3D Y-axis flip card for the hero tagline (`dt-hero-flip`).
class HeroFlipCard extends StatefulWidget {
  const HeroFlipCard({
    super.key,
    required this.front,
    required this.back,
  });

  final Widget front;
  final Widget back;

  @override
  State<HeroFlipCard> createState() => _HeroFlipCardState();
}

class _HeroFlipCardState extends State<HeroFlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;
  bool _flipped = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: CanonCurves.flip);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _flipped = !_flipped);
    if (_reduceMotion(context)) {
      _ctrl.value = _flipped ? 1.0 : 0.0;
    } else if (_flipped) {
      _ctrl.forward();
    } else {
      _ctrl.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return GestureDetector(
      onTap: _toggle,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, _) {
          final angle = _anim.value * math.pi;
          final showBack = angle > math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: showBack ? p.muted : p.card.withValues(alpha: 0.72),
                border: Border.all(
                  color: showBack ? p.primary : p.border,
                  width: showBack ? 1.5 : 1,
                ),
              ),
              child: showBack
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()..rotateY(math.pi),
                      child: widget.back,
                    )
                  : widget.front,
            ),
          );
        },
      ),
    );
  }
}

/// Seamless horizontal marquee band (`dt-suite-marquee`).
class SuiteMarqueeBand extends StatefulWidget {
  const SuiteMarqueeBand({
    super.key,
    required this.items,
    this.speedSeconds = 26,
  });

  final List<String> items;
  final int speedSeconds;

  @override
  State<SuiteMarqueeBand> createState() => _SuiteMarqueeBandState();
}

class _SuiteMarqueeBandState extends State<SuiteMarqueeBand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final _key = GlobalKey();
  double _singleWidth = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.speedSeconds),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) return;
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.size.width > 0) {
      setState(() => _singleWidth = box.size.width);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _buildTrack(CanonPalette p, {Key? key}) {
    return Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in widget.items) ...[
          Text(
            item.toUpperCase(),
            style: TextStyle(
              color: p.primaryFg,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              fontFamily: 'monospace',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Icon(
              Icons.diamond,
              size: 7,
              color: p.primaryFg.withValues(alpha: 0.65),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return Container(
      height: 24,
      decoration: BoxDecoration(color: p.primary),
      clipBehavior: Clip.hardEdge,
      alignment: Alignment.centerLeft,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) {
            final dx = _singleWidth > 0 ? -_ctrl.value * _singleWidth : 0.0;
            return Transform.translate(
              offset: Offset(dx, 0),
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                maxWidth: double.infinity,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTrack(p, key: _key),
                    _buildTrack(p),
                    _buildTrack(p),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Tactile pressable tool card with subtle scale bounce and diagonal sheen (`dt-cell`).
class CanonSheenCard extends StatefulWidget {
  const CanonSheenCard({
    super.key,
    required this.onTap,
    required this.child,
    this.highlighted = false,
    this.upcoming = false,
    this.padding = const EdgeInsets.all(12),
  });

  final VoidCallback onTap;
  final Widget child;
  final bool highlighted;
  final bool upcoming;
  final EdgeInsetsGeometry padding;

  @override
  State<CanonSheenCard> createState() => _CanonSheenCardState();
}

class _CanonSheenCardState extends State<CanonSheenCard>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _sheen;

  @override
  void initState() {
    super.initState();
    _sheen = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _sheen.dispose();
    super.dispose();
  }

  void _triggerDown() {
    setState(() => _pressed = true);
    if (!_reduceMotion(context)) {
      _sheen.forward(from: 0);
    }
  }

  void _triggerUp() {
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final baseColor = widget.upcoming
        ? p.muted.withValues(alpha: 0.5)
        : (widget.highlighted
            ? Color.alphaBlend(p.primary.withValues(alpha: 0.11), p.card)
            : p.card);
    final bgColor = _pressed ? p.accentBg : baseColor;

    return GestureDetector(
      onTapDown: (_) => _triggerDown(),
      onTapUp: (_) => _triggerUp(),
      onTapCancel: _triggerUp,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1.0,
        duration: _pressed
            ? const Duration(milliseconds: 90)
            : const Duration(milliseconds: 220),
        curve: _pressed ? Curves.easeOut : CanonCurves.spring,
        child: ClipRect(
          child: Stack(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: bgColor,
                  border: Border.all(
                    color: _pressed
                        ? p.primary
                        : (widget.highlighted
                            ? p.primary.withValues(alpha: 0.55)
                            : p.border),
                  ),
                ),
                child: widget.child,
              ),
              if (widget.highlighted || _pressed)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _sheen,
                      builder: (_, _) {
                        if (_sheen.value == 0 || _sheen.value == 1) {
                          return const SizedBox.shrink();
                        }
                        final t = Curves.easeOut.transform(_sheen.value);
                        return FractionalTranslation(
                          translation: Offset(-1.2 + 2.4 * t, 0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: const Alignment(-1, -0.4),
                                end: const Alignment(1, 0.4),
                                colors: [
                                  Colors.transparent,
                                  p.primary.withValues(alpha: 0.24),
                                  Colors.transparent,
                                ],
                                stops: const [0.3, 0.5, 0.7],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Spring-overshoot star toggle button.
class CanonStarButton extends StatefulWidget {
  const CanonStarButton({
    super.key,
    required this.starred,
    required this.onTap,
    this.size = 16,
  });

  final bool starred;
  final VoidCallback onTap;
  final double size;

  @override
  State<CanonStarButton> createState() => _CanonStarButtonState();
}

class _CanonStarButtonState extends State<CanonStarButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _rot;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.42), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.42, end: 0.92), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _rot = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.24), weight: 35),
      TweenSequenceItem(tween: Tween(begin: -0.24, end: 0.14), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 0.14, end: 0.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return GestureDetector(
      onTap: () {
        widget.onTap();
        if (!_reduceMotion(context)) {
          _ctrl.forward(from: 0);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, child) => Transform.rotate(
            angle: _rot.value,
            child: Transform.scale(scale: _scale.value, child: child),
          ),
          child: Icon(
            widget.starred ? Icons.star : Icons.star_border,
            size: widget.size,
            color: widget.starred ? const Color(0xFFC98A09) : p.mutedFg,
          ),
        ),
      ),
    );
  }
}

/// Subtle breathing opacity beacon (`dt-flow-beacon`).
class CanonBeacon extends StatefulWidget {
  const CanonBeacon({super.key, required this.child});

  final Widget child;

  @override
  State<CanonBeacon> createState() => _CanonBeaconState();
}

class _CanonBeaconState extends State<CanonBeacon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _ctrl.value = 0.0;
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: FadeTransition(
              opacity: Tween<double>(begin: 0.0, end: 0.85).animate(
                CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: p.primaryFg.withValues(alpha: 0.65),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Fade + gentle slide-up entrance (`dt-flow-appear` / `dt-mag-in`).
class CanonStaggerIn extends StatefulWidget {
  const CanonStaggerIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 12,
    this.duration = const Duration(milliseconds: 240),
  });

  final Widget child;
  final Duration delay;
  final double offsetY;
  final Duration duration;

  @override
  State<CanonStaggerIn> createState() => _CanonStaggerInState();
}

class _CanonStaggerInState extends State<CanonStaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    _fade = CurvedAnimation(parent: _ctrl, curve: CanonCurves.ease);
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: CanonCurves.ease));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_reduceMotion(context)) {
      _ctrl.value = 1.0;
    } else if (widget.delay == Duration.zero) {
      _ctrl.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Opacity(
        opacity: _fade.value,
        child: Transform.translate(offset: _slide.value, child: child),
      ),
      child: widget.child,
    );
  }
}

/// Crisp upward fade+scale dialog entrance (`dt-mag-in`).
Future<T?> showCanonDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x88000000),
    transitionDuration: const Duration(milliseconds: 230),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: CanonCurves.ease);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.045),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}
