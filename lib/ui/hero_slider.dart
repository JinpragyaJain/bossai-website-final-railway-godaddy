import 'dart:math' as math;

// The hero's pointer parallax uses this event type, which material_ui does not re-export.
import 'package:flutter/gestures.dart' show PointerHoverEvent;
import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../theme.dart';
import 'common.dart';
import 'shell.dart';

/// Home hero: full width and full screen height on deep navy.
///
/// The text sits on the left. Each slide's picture sits on the right with no
/// frame: its left and bottom edges fade into the background, and a dark
/// gradient keeps the text readable. Photos fill the right side; cut-out
/// pictures stand on a soft blue glow. Warm light particles drift across.
/// On phones the picture becomes a background behind the text under a dark
/// blue overlay.
///
/// Only one picture is ever visible: on a change the old picture and text
/// fade out first, then the new ones fade in, the picture with a slow zoom.
/// Each slide stays for [interval] once shown. It loops without stopping,
/// except while a keyboard user is inside the hero. Dots at the bottom jump
/// to a slide and restart the countdown; there is only ever one timer.
class HeroSlider extends StatefulWidget {
  const HeroSlider({super.key, this.interval = const Duration(milliseconds: 10000)});
  final Duration interval;

  @override
  State<HeroSlider> createState() => _HeroSliderState();
}

class _HeroSliderState extends State<HeroSlider> with SingleTickerProviderStateMixin {
  // One controller is the only timer: it covers the fade-in of a slide
  // (440 ms) plus [interval] of it fully shown.
  late final AnimationController _timer =
      AnimationController(vsync: this, duration: widget.interval + const Duration(milliseconds: 440))
    ..addStatusListener((AnimationStatus s) {
      if (s == AnimationStatus.completed) _show(_index + 1);
    });

  final ValueNotifier<Offset> _parallax = ValueNotifier<Offset>(Offset.zero);
  int _index = 0;
  bool _focused = false;
  bool _precached = false;

  int get _n => heroSlides.length;

  @override
  void initState() {
    super.initState();
    _timer.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      // The first picture is the largest thing on screen at load (LCP), so it
      // gets the network to itself; the others follow once it has drawn,
      // well before slide 2 appears.
      precacheImage(AssetImage(img(heroSlides.first.image)), context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          for (final HeroSlide s in heroSlides.skip(1)) {
            precacheImage(AssetImage(img(s.image)), context);
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _timer.dispose();
    _parallax.dispose();
    super.dispose();
  }

  void _show(int i) {
    setState(() => _index = (i % _n + _n) % _n);
    _timer.value = 0;
    if (!_focused) _timer.forward();
  }

  void _setFocus(bool f) {
    _focused = f;
    if (f) {
      _timer.stop();
    } else if (!_timer.isAnimating) {
      _timer.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool phone = size.width < 760;
    final bool tablet = !phone && size.width < 1000;
    final double top = navHeight(context);

    final Widget copy = Padding(
      padding: EdgeInsets.only(top: top + (phone ? 44 : 40), bottom: phone ? 84 : 110),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: tablet ? 560 : 640),
        child: _CopyStack(index: _index),
      ),
    );

    final Widget dots = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < _n; i++)
          _Dot(
            active: i == _index,
            progress: _timer,
            label: 'Go to slide ${i + 1}: ${heroSlides[i].label}',
            onTap: () => _show(i),
          ),
      ],
    );

    // Dark gradient over the picture so the text stays readable.
    final Gradient shade = phone
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xB810172F), Color(0xD110172F), Color(0xF210172F)],
            stops: <double>[0.0, 0.55, 1.0],
          )
        : LinearGradient(
            colors: const <Color>[Color(0xEB10172F), Color(0xBF10172F), Color(0x2610172F), Color(0x0010172F)],
            stops: tablet ? const <double>[0.0, 0.45, 0.75, 1.0] : const <double>[0.0, 0.34, 0.58, 0.7],
          );

    return Semantics(
      container: true,
      label: 'Featured offerings, slide ${_index + 1} of $_n',
      child: Focus(
        canRequestFocus: false,
        onFocusChange: _setFocus,
        child: MouseRegion(
          onHover: (PointerHoverEvent e) {
            if (phone || reduceMotion(context)) return;
            _parallax.value = Offset(e.localPosition.dx / size.width - 0.5, e.localPosition.dy / size.height - 0.5);
          },
          onExit: (_) => _parallax.value = Offset.zero,
          child: ClipRect(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: phone ? 0 : math.max(640.0, size.height)),
              child: Stack(
                children: <Widget>[
                  const Positioned.fill(child: _HeroBackground()),
                  Positioned(
                    top: 0,
                    bottom: 0,
                    right: 0,
                    width: phone ? size.width : size.width * (tablet ? 0.78 : 0.64),
                    child: _Pictures(index: _index, faded: !phone, parallax: _parallax),
                  ),
                  Positioned.fill(child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: shade)))),
                  const Positioned.fill(child: IgnorePointer(child: _Sparks())),
                  // Copy, vertically centred on desktop and tablet.
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: phone ? 0 : math.max(640.0, size.height)),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      child: SizedBox(width: size.width, child: MaxW(child: Align(alignment: Alignment.centerLeft, child: copy))),
                    ),
                  ),
                  Positioned(left: 0, right: 0, bottom: phone ? 18 : 22, child: Center(child: dots)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Background: deep navy with a slowly drifting pool of blue light.
// ---------------------------------------------------------------------------

class _HeroBackground extends StatefulWidget {
  const _HeroBackground();

  @override
  State<_HeroBackground> createState() => _HeroBackgroundState();
}

class _HeroBackgroundState extends State<_HeroBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    syncMotion(context, _c, reverse: true);
    // Painted straight from the controller: each frame repaints this layer
    // only, with no widget rebuild or layout. Same gradients, same motion.
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _HeroBackgroundPainter(_c), child: const SizedBox.expand()),
      ),
    );
  }
}

/// The hero's base gradient plus two slowly drifting lights, drawn exactly as
/// the former stacked DecoratedBoxes drew them (base first, then blue, then
/// magenta).
class _HeroBackgroundPainter extends CustomPainter {
  _HeroBackgroundPainter(this.anim) : super(repaint: anim);
  final Animation<double> anim;

  static const LinearGradient _base = LinearGradient(
    begin: Alignment(-1, -0.6),
    end: Alignment(1, 0.6),
    colors: <Color>[Color(0xFF0B1126), C.heroBg, Color(0xFF141D3B)],
    stops: <double>[0.0, 0.5, 1.0],
  );

  final Paint _paint = Paint();
  Shader? _baseShader;
  Size? _baseSize;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    if (_baseSize != size) {
      _baseSize = size;
      _baseShader = _base.createShader(rect);
    }
    final double t = Curves.easeInOut.transform(anim.value);
    canvas.drawRect(rect, _paint..shader = _baseShader);
    // Electric blue light, upper right.
    canvas.drawRect(
      rect,
      _paint
        ..shader = RadialGradient(
          center: Alignment(0.7 - 0.25 * t, -0.6 + 0.3 * t),
          radius: 1.0,
          colors: const <Color>[Color(0x4D2E6EFF), Color(0x002E6EFF)],
        ).createShader(rect),
    );
    // Faint magenta light, lower left.
    canvas.drawRect(
      rect,
      _paint
        ..shader = RadialGradient(
          center: Alignment(-0.8 + 0.2 * t, 0.9),
          radius: 0.7,
          colors: const <Color>[Color(0x29CE3CAA), Color(0x00CE3CAA)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_HeroBackgroundPainter old) => old.anim != anim;
}

// ---------------------------------------------------------------------------
// Pictures: the incoming slide fades in over the outgoing one, which stays
// fully visible underneath until it is covered. Each picture settles from a
// slight zoom; on desktop it also drifts a few pixels with the pointer.
// ---------------------------------------------------------------------------

/// Length of a slide change (old fades out, then new fades in).
const Duration _change = Duration(milliseconds: 1100);

class _Pictures extends StatelessWidget {
  const _Pictures({required this.index, required this.faded, required this.parallax});
  final int index;
  final bool faded;
  final ValueNotifier<Offset> parallax;

  @override
  Widget build(BuildContext context) {
    final bool still = reduceMotion(context);
    final ValueKey<int> current = ValueKey<int>(index);
    Widget layer = AnimatedSwitcher(
      duration: still ? Duration.zero : _change,
      layoutBuilder: (Widget? cur, List<Widget> previous) =>
          Stack(fit: StackFit.expand, children: <Widget>[...previous, if (cur != null) cur]),
      // One picture at a time. The incoming picture waits until 40% of the
      // change, then fades in. The outgoing one runs this animation backwards
      // (1 -> 0), so it reaches zero opacity at 60%, i.e. within the first
      // 40% of the change: the two never show together.
      transitionBuilder: (Widget child, Animation<double> a) => FadeTransition(
        opacity: CurvedAnimation(
          parent: a,
          curve: child.key == current ? const Interval(0.4, 1.0, curve: Curves.easeOut) : const Interval(0.6, 1.0, curve: Curves.easeIn),
        ),
        child: child,
      ),
      child: KeyedSubtree(key: current, child: _Picture(slide: heroSlides[index], still: still, parallax: parallax)),
    );
    if (faded) {
      // Fade the picture's left and bottom edges into the background.
      layer = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (Rect r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Colors.white, Colors.white, Colors.transparent],
          stops: <double>[0.0, 0.78, 1.0],
        ).createShader(r),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (Rect r) => const LinearGradient(
            colors: <Color>[Colors.transparent, Color(0x8CFFFFFF), Colors.white],
            stops: <double>[0.0, 0.22, 0.46],
          ).createShader(r),
          child: layer,
        ),
      );
    }
    return layer;
  }
}

class _Picture extends StatelessWidget {
  const _Picture({required this.slide, required this.still, required this.parallax});
  final HeroSlide slide;
  final bool still;
  final ValueNotifier<Offset> parallax;

  @override
  Widget build(BuildContext context) {
    final double top = navHeight(context);
    final Widget image = slide.cutout
        ? Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // Soft blue glow behind a cut-out picture.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(center: Alignment(0.25, -0.1), radius: 0.6, colors: <Color>[Color(0x59408CFF), Color(0x00408CFF)]),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(40, top + 10, 24, 30),
                child: Image.asset(img(slide.image), fit: BoxFit.contain, alignment: const Alignment(0.3, 0.2), semanticLabel: slide.imageAlt, gaplessPlayback: true),
              ),
            ],
          )
        : Image.asset(
            img(slide.image),
            fit: BoxFit.cover,
            alignment: Alignment(slide.focusX, 0),
            semanticLabel: slide.imageAlt,
            gaplessPlayback: true,
          );
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: still ? 1.0 : 1.06, end: 1.0),
      duration: const Duration(milliseconds: 4600),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double scale, Widget? child) => ValueListenableBuilder<Offset>(
        valueListenable: parallax,
        builder: (BuildContext context, Offset p, Widget? c) => Transform.translate(
          offset: Offset(-p.dx * 14, -p.dy * 10),
          child: Transform.scale(scale: scale * 1.02, child: c),
        ),
        child: child,
      ),
      child: image,
    );
  }
}

// ---------------------------------------------------------------------------
// Floating light particles: warm gold points (some blue) joined by fine
// lines when close, drifting slowly and twinkling.
// ---------------------------------------------------------------------------

class _Sparks extends StatefulWidget {
  const _Sparks();

  @override
  State<_Sparks> createState() => _SparksState();
}

class _SparksState extends State<_Sparks> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  late final List<_Spark> _sparks = () {
    final math.Random r = math.Random(5);
    return List<_Spark>.generate(46, (int i) {
      return _Spark(
        x: r.nextDouble(),
        y: r.nextDouble(),
        vx: (r.nextDouble() - 0.5) * 0.72,
        vy: (r.nextDouble() - 0.5) * 0.6,
        size: 0.8 + r.nextDouble() * 1.8,
        ph: r.nextDouble() * math.pi * 2,
        warm: r.nextDouble() < 0.7,
      );
    });
  }();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    syncMotion(context, _t);
    final int n = isPhone(context) ? 22 : _sparks.length;
    return RepaintBoundary(
      child: CustomPaint(painter: _SparksPainter(n == _sparks.length ? _sparks : _sparks.sublist(0, n), _t)),
    );
  }
}

class _Spark {
  const _Spark({required this.x, required this.y, required this.vx, required this.vy, required this.size, required this.ph, required this.warm});
  final double x, y, vx, vy, size, ph;
  final bool warm;
}

class _SparksPainter extends CustomPainter {
  _SparksPainter(this.sparks, this.anim) : super(repaint: anim);
  final List<_Spark> sparks;
  final Animation<double> anim; // 0..1 over 60 s

  // Reused every frame instead of allocating new objects per particle.
  final Paint _line = Paint()..strokeWidth = 0.7;
  final Paint _dot = Paint();
  late final List<Offset> _pts = List<Offset>.filled(sparks.length, Offset.zero);

  @override
  void paint(Canvas canvas, Size size) {
    final double t = anim.value;
    double wrap(double v) => v - v.floorToDouble();
    final List<Offset> pts = _pts;
    for (int k = 0; k < sparks.length; k++) {
      final _Spark s = sparks[k];
      pts[k] = Offset(wrap(s.x + s.vx * t) * size.width, wrap(s.y + s.vy * t) * size.height);
    }
    final double reach = math.min(170.0, size.width * 0.13);
    final double reach2 = reach * reach;
    for (int a = 0; a < pts.length; a++) {
      final Offset pa = pts[a];
      for (int b = a + 1; b < pts.length; b++) {
        final double dx = pa.dx - pts[b].dx, dy = pa.dy - pts[b].dy;
        final double d2 = dx * dx + dy * dy;
        if (d2 > reach2) continue; // same test as d > reach, without a square root
        final double d = math.sqrt(d2);
        _line.color = Color.fromRGBO(240, 190, 110, 0.16 * (1 - d / reach));
        canvas.drawLine(pa, pts[b], _line);
      }
    }
    for (int k = 0; k < pts.length; k++) {
      final _Spark s = sparks[k];
      final double tw = 0.55 + 0.45 * math.sin(t * 60 * 7 + s.ph);
      final Color c = s.warm ? const Color(0xFFF5C478) : const Color(0xFF78AFFF);
      canvas.drawCircle(pts[k], s.size * 5, _dot..color = c.withValues(alpha: 0.10 * tw));
      canvas.drawCircle(pts[k], s.size, _dot..color = c.withValues(alpha: 0.75 * tw));
    }
  }

  @override
  bool shouldRepaint(_SparksPainter old) => old.anim != anim || old.sparks.length != sparks.length;
}

// ---------------------------------------------------------------------------
// Copy: every slide is laid out (so the hero keeps the height of the
// tallest one and nothing jumps); only the current one is visible.
// ---------------------------------------------------------------------------

class _CopyStack extends StatelessWidget {
  const _CopyStack({required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: AlignmentDirectional.centerStart,
      children: <Widget>[
        for (int i = 0; i < heroSlides.length; i++)
          Visibility(
            visible: i == index,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: ExcludeSemantics(
              excluding: i != index,
              child: _SlideCopy(slide: heroSlides[i], active: i == index),
            ),
          ),
      ],
    );
  }
}

class _SlideCopy extends StatefulWidget {
  const _SlideCopy({required this.slide, required this.active});
  final HeroSlide slide;
  final bool active;

  @override
  State<_SlideCopy> createState() => _SlideCopyState();
}

class _SlideCopyState extends State<_SlideCopy> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.forward();
  }

  @override
  void didUpdateWidget(_SlideCopy old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      // Hidden until the old slide has faded out, then the entrance plays.
      _c.value = 0;
      Future<void>.delayed(reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 440), () {
        if (mounted && widget.active) _c.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _in(double from, double to, Widget child, {double dy = 16}) {
    if (reduceMotion(context)) return child;
    final Animation<double> a = CurvedAnimation(parent: _c, curve: Interval(from, to, curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: a,
      builder: (BuildContext context, Widget? c) => Opacity(
        opacity: a.value,
        child: Transform.translate(offset: Offset(0, (1 - a.value) * dy), child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final HeroSlide s = widget.slide;
    final double w = MediaQuery.of(context).size.width;
    final bool phone = w < 760;
    final double hSize = w >= 1200 ? 56 : (w >= 1000 ? 50 : (w >= 760 ? 42 : (w >= 400 ? 34 : 30)));
    final TextStyle hs = headStyle(hSize, weight: FontWeight.w800, color: Colors.white, height: 1.08);

    Widget heading;
    final String? hi = s.highlight;
    if (hi != null && s.heading.contains(hi)) {
      final int at = s.heading.indexOf(hi);
      heading = Text.rich(
        TextSpan(children: <InlineSpan>[
          TextSpan(text: s.heading.substring(0, at)),
          TextSpan(
            text: hi,
            // Golden gradient; a paint shader keeps the words able to wrap.
            style: hs.copyWith(
              color: null,
              foreground: Paint()
                ..shader = const LinearGradient(colors: <Color>[Color(0xFFF3D58B), Color(0xFFE2B055), Color(0xFFC98F2E)])
                    .createShader(Rect.fromLTWH(0, 0, 640, hSize * 3.3)),
            ),
          ),
          TextSpan(text: s.heading.substring(at + hi.length)),
        ]),
        style: hs,
      );
    } else {
      heading = Text(s.heading, style: hs);
    }

    final Widget button =
        _GoldButton(s.cta, onTap: () => goTo(context, s.route, section: s.arg is String ? s.arg as String : null));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _in(0.0, 0.35, _Badge(s.label), dy: 10),
        const SizedBox(height: 22),
        _in(0.06, 0.5, Semantics(header: true, child: heading), dy: 22),
        const SizedBox(height: 18),
        _in(0.2, 0.6, ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Text(s.text, style: bodyStyle(phone ? 16.5 : 19, color: const Color(0xFFBFD3F5), height: 1.6)))),
        const SizedBox(height: 32),
        _in(
          0.35,
          0.85,
          // Full width on phones, as before; natural width on larger screens.
          phone
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[button])
              : Wrap(spacing: 14, runSpacing: 12, children: <Widget>[button]),
          dy: 10,
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x14E2BC69),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x8CE2BC69)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFFE2BC69),
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[BoxShadow(color: Color(0xFFE2BC69), blurRadius: 8)],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(text, style: bodyStyle(13, weight: FontWeight.w600, color: const Color(0xFFEBCB86), height: 1.3, spacing: 0.2))),
        ],
      ),
    );
  }
}

class _GoldButton extends StatefulWidget {
  const _GoldButton(this.label, {required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  State<_GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<_GoldButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 52),
            transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: <Color>[Color(0xFFF0CF7E), Color(0xFFD9A848), Color(0xFFB8863A)]),
              borderRadius: BorderRadius.circular(999),
              boxShadow: <BoxShadow>[BoxShadow(color: Color.fromRGBO(197, 155, 70, _hover ? 0.45 : 0.3), blurRadius: _hover ? 26 : 20, offset: const Offset(0, 8))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(child: Text(widget.label, textAlign: TextAlign.center, style: bodyStyle(15, weight: FontWeight.w700, color: C.navy, height: 1.2))),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 17, color: C.navy),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Slide dots
// ---------------------------------------------------------------------------

class _Dot extends StatelessWidget {
  const _Dot({required this.active, required this.progress, required this.label, required this.onTap});
  final bool active;
  final Animation<double> progress;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          // 44px tall hit area around a small dot.
          child: SizedBox(
            height: 44,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                width: active ? 34 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active ? const Color(0x2EFFFFFF) : const Color(0x59FFFFFF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: active
                    ? AnimatedBuilder(
                        animation: progress,
                        builder: (BuildContext context, Widget? _) => Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: math.max(0.15, progress.value),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: <Color>[Color(0xFFF0CF7E), Color(0xFFD9A848)]),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

