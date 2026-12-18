import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../theme.dart';
import 'common.dart';

// Accents: electric blue, cyan, violet and magenta. The background comes
// from the Offshore GCC section (see sections/gcc_section.dart).
const Color _blue = Color(0xFF5B86FF);
const Color _cyan = Color(0xFF22D3EE);
const Color _violet = Color(0xFFA065FF);
const Color _magenta = Color(0xFFE85BCB);
const Color _soft = Color(0xFFB4B9DC); // descriptions

/// "Strategic Client Partnership & Transparent Cost-Plus Delivery Model".
///
/// Dark section with a drifting particle network, centred headings, an
/// animated diagram (BossAi linked to AI Solutions, Engineering and Product
/// Systems) and three transparency columns. First part of the Offshore GCC
/// Model section.
class GccPartnership extends StatelessWidget {
  const GccPartnership({super.key});

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.of(context).size.width;
    final double hSize = w >= 1000 ? 34 : (w >= 640 ? 28 : 22);

    return Container(
      width: double.infinity,
      // Sits on the Offshore GCC section's navy-to-purple gradient.
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.2),
          radius: 0.9,
          colors: <Color>[Color(0x1FA065FF), Color(0x00A065FF)],
        ),
      ),
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: IgnorePointer(child: _ParticleNetwork())),
          Padding(
            padding: EdgeInsets.only(top: pick(context, 28.0, 24.0), bottom: pick(context, 32.0, 24.0)),
            child: MaxW(
              child: Column(
                children: <Widget>[
                  Reveal(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: Semantics(
                        header: true,
                        child: Text(
                          gccHeadline,
                          textAlign: TextAlign.center,
                          style: headStyle(hSize, weight: FontWeight.w800, color: Colors.white, height: 1.15),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // One gradient sentence, centred, at most two lines on desktop.
                  Reveal(
                    delay: const Duration(milliseconds: 80),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: GradientText(
                        gccSubheadline,
                        textAlign: TextAlign.center,
                        style: headStyle(isWide(context) ? 20.0 : (isPhone(context) ? 16.5 : 18.0), weight: FontWeight.w700, height: 1.5),
                        colors: const <Color>[_blue, _violet, _magenta],
                      ),
                    ),
                  ),
                  SizedBox(height: pick(context, 36.0, 24.0)),
                  if (isWide(context))
                    // Desktop: smaller diagram on the left (about 38%), the
                    // three metrics in one row on the right, centred together.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: const <Widget>[
                        Expanded(
                          flex: 38,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 28),
                            child: SizedBox(height: 330, child: PartnershipDiagram()),
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(flex: 62, child: _Pillars(compact: true)),
                      ],
                    )
                  else ...<Widget>[
                    // Tablet: diagram a little smaller, metrics below. Phone:
                    // stacked as before.
                    SizedBox(height: isPhone(context) ? 300 : 340, child: const PartnershipDiagram()),
                    SizedBox(height: pick(context, 32.0, 16.0)),
                    const _Pillars(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Text filled with a left-to-right gradient.
class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, required this.style, required this.colors, this.textAlign});
  final String text;
  final TextStyle style;
  final List<Color> colors;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (Rect r) => LinearGradient(colors: colors).createShader(r),
      child: Text(text, style: style, textAlign: textAlign),
    );
  }
}

// ===========================================================================
// Background: glowing particles joined by thin lines, drifting slowly.
// ===========================================================================

class _ParticleNetwork extends StatefulWidget {
  const _ParticleNetwork();

  @override
  State<_ParticleNetwork> createState() => _ParticleNetworkState();
}

class _ParticleNetworkState extends State<_ParticleNetwork> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();
  late final List<_P> _dots = () {
    final math.Random r = math.Random(11);
    return List<_P>.generate(60, (int i) {
      return _P(
        x: r.nextDouble(),
        y: r.nextDouble(),
        ax: 0.015 + r.nextDouble() * 0.03,
        ay: 0.02 + r.nextDouble() * 0.04,
        f: (1 + r.nextInt(2)).toDouble(),
        ph: r.nextDouble(),
        size: 1.2 + r.nextDouble() * 2.2,
        c: <Color>[_blue, _cyan, _violet, _magenta][r.nextInt(4)],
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
    final int n = isPhone(context) ? 28 : _dots.length;
    // Own layer: the particles repaint every frame without repainting the
    // headline, diagram and pillars around them.
    return RepaintBoundary(
      child: CustomPaint(painter: _NetworkPainter(n == _dots.length ? _dots : _dots.sublist(0, n), _t)),
    );
  }
}

class _P {
  const _P({
    required this.x,
    required this.y,
    required this.ax,
    required this.ay,
    required this.f,
    required this.ph,
    required this.size,
    required this.c,
  });
  final double x, y, ax, ay, f, ph, size;
  final Color c;
}

/// Repaints straight from the controller (no widget rebuild per frame) and
/// reuses its paints and point list. Same drawing as before.
class _NetworkPainter extends CustomPainter {
  _NetworkPainter(this.dots, this.anim) : super(repaint: anim);
  final List<_P> dots;
  final Animation<double> anim;

  final Paint _line = Paint()..strokeWidth = 0.8;
  final Paint _dot = Paint();
  late final List<Offset> _pts = List<Offset>.filled(dots.length, Offset.zero);

  @override
  void paint(Canvas canvas, Size size) {
    const double tau = math.pi * 2;
    final double t = anim.value;
    final List<Offset> pts = _pts;
    for (int i = 0; i < dots.length; i++) {
      final _P d = dots[i];
      pts[i] = Offset(
        (d.x + d.ax * math.sin(tau * (t * d.f + d.ph))) * size.width,
        (d.y + d.ay * math.cos(tau * (t * d.f + d.ph))) * size.height,
      );
    }
    final double reach = math.min(200.0, size.width * 0.15);
    final double reach2 = reach * reach;
    for (int i = 0; i < pts.length; i++) {
      final Offset p0 = pts[i];
      for (int j = i + 1; j < pts.length; j++) {
        final double dx = p0.dx - pts[j].dx, dy = p0.dy - pts[j].dy;
        final double d2 = dx * dx + dy * dy;
        if (d2 > reach2) continue;
        final double d = math.sqrt(d2);
        _line.color = Color.fromRGBO(140, 150, 255, 0.14 * (1 - d / reach));
        canvas.drawLine(p0, pts[j], _line);
      }
    }
    for (int i = 0; i < pts.length; i++) {
      final _P d = dots[i];
      final double twinkle = 0.6 + 0.4 * math.sin(tau * (t * 3 + d.ph));
      canvas.drawCircle(pts[i], d.size * 4, _dot..color = d.c.withValues(alpha: 0.08 * twinkle));
      canvas.drawCircle(pts[i], d.size, _dot..color = d.c.withValues(alpha: 0.7 * twinkle));
    }
  }

  @override
  bool shouldRepaint(_NetworkPainter old) => old.anim != anim || old.dots.length != dots.length;
}

// ===========================================================================
// Diagram
// ===========================================================================

class _Node {
  const _Node(this.label, this.icon, this.color, this.pos);
  final String label;
  final IconData icon;
  final Color color;
  final Offset pos; // fraction of the box
}

const Offset _core = Offset(0.5, 0.5);
/// On small diagrams the side nodes sit a little further in, so the longer
/// labels ("Product Development") stay inside the diagram's width.
Offset _posFor(_Node n, bool small) => small ? Offset(0.5 + (n.pos.dx - 0.5) * 0.82, n.pos.dy) : n.pos;

const List<_Node> _nodes = <_Node>[
  _Node('AI Solutions', Icons.auto_awesome_outlined, _violet, Offset(0.5, 0.13)),
  _Node('Engineering', Icons.code_rounded, _blue, Offset(0.15, 0.72)),
  _Node('Product Development', Icons.dashboard_customize_outlined, _magenta, Offset(0.85, 0.72)),
];

/// BossAi in the centre with a slow pulse, linked by glowing lines to the
/// three pillars; light particles travel along every link and the pillars
/// float gently. Hovering a pillar brightens its link.
class PartnershipDiagram extends StatefulWidget {
  const PartnershipDiagram({super.key});

  @override
  State<PartnershipDiagram> createState() => _PartnershipDiagramState();
}

class _PartnershipDiagramState extends State<PartnershipDiagram> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  int? _hot;

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    syncMotion(context, _t);
    return Semantics(
      label: 'Diagram: BossAi at the centre, connected to three talent pillars: AI Solutions, Engineering and Product Development.',
      excludeSemantics: true,
      child: LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
        final double w = math.min(box.maxWidth, 760);
        final double h = box.maxHeight;
        final bool small = w < 520;
        final double coreR = small ? 38 : 50;
        final double nodeR = small ? 26 : 32;
        Offset at(Offset f) => Offset(f.dx * w, f.dy * h);
        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: RepaintBoundary(
              child: AnimatedBuilder(
              animation: _t,
              builder: (BuildContext context, Widget? _) {
                final double t = _t.value;
                final double pulse = 0.5 + 0.5 * math.sin(t * math.pi * 2 * 2);
                final Offset c = at(_core);
                return Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(child: CustomPaint(painter: _DiagramPainter(t: t, coreR: coreR, nodeR: nodeR, hot: _hot))),
                    // Core
                    Positioned(
                      left: c.dx - coreR,
                      top: c.dy - coreR,
                      width: coreR * 2,
                      height: coreR * 2,
                      child: Container(
                        alignment: Alignment.center,
                        padding: EdgeInsets.all(coreR * 0.3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF121638),
                          border: Border.all(color: _violet.withValues(alpha: 0.45 + 0.3 * pulse), width: 1.5),
                          boxShadow: <BoxShadow>[
                            BoxShadow(color: _violet.withValues(alpha: 0.2 + 0.2 * pulse), blurRadius: 30 + 14 * pulse),
                          ],
                        ),
                        child: Image.asset('assets/images/logo_light.png', fit: BoxFit.contain),
                      ),
                    ),
                    for (int k = 0; k < _nodes.length; k++) ..._node(k, at(_posFor(_nodes[k], small)), nodeR, small, t),
                  ],
                );
              },
              ),
            ),
          ),
        );
      }),
    );
  }

  List<Widget> _node(int k, Offset p, double r, bool small, double t) {
    final _Node n = _nodes[k];
    final double bob = reduceMotion(context) ? 0 : math.sin((t + k / 3) * math.pi * 2) * 4;
    final bool hot = _hot == k;
    return <Widget>[
      Positioned(
        left: p.dx - r,
        top: p.dy - r + bob,
        width: r * 2,
        height: r * 2,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hot = k),
          onExit: (_) => setState(() => _hot = null),
          child: AnimatedScale(
            scale: hot ? 1.1 : 1,
            duration: const Duration(milliseconds: 200),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF121638),
                border: Border.all(color: n.color.withValues(alpha: hot ? 1 : 0.75), width: 1.5),
                boxShadow: <BoxShadow>[BoxShadow(color: n.color.withValues(alpha: hot ? 0.55 : 0.32), blurRadius: hot ? 28 : 20)],
              ),
              child: Icon(n.icon, color: n.color, size: r * 0.85),
            ),
          ),
        ),
      ),
      Positioned(
        left: p.dx - 90,
        width: 180,
        top: p.dy + r + 8 + bob,
        child: Text(
          n.label,
          textAlign: TextAlign.center,
          style: headStyle(small ? 14 : 17, weight: FontWeight.w700, color: Colors.white, height: 1.2),
        ),
      ),
    ];
  }
}

class _DiagramPainter extends CustomPainter {
  _DiagramPainter({required this.t, required this.coreR, required this.nodeR, required this.hot});
  final double t;
  final double coreR;
  final double nodeR;
  final int? hot;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(Offset f) => Offset(f.dx * size.width, f.dy * size.height);
    final Offset core = at(_core);
    final List<Offset> n = <Offset>[for (final _Node x in _nodes) at(_posFor(x, nodeR < 30))];

    // Faint triangle joining the pillars.
    canvas.drawPath(
      Path()..addPolygon(n, true),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x268C96FF),
    );

    // Pulsing ring around the core.
    final double pulse = 0.5 + 0.5 * math.sin(t * math.pi * 2 * 2);
    canvas.drawCircle(
      core,
      coreR + 14 + 6 * pulse,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _violet.withValues(alpha: 0.3 * (1 - pulse) + 0.1),
    );

    // Glowing links from the core to each pillar.
    for (int k = 0; k < n.length; k++) {
      final Color c = _nodes[k].color;
      final bool isHot = hot == k;
      final Shader sh = LinearGradient(colors: <Color>[_violet.withValues(alpha: 0.5), c.withValues(alpha: 0.9)])
          .createShader(Rect.fromPoints(core, n[k]));
      canvas.drawLine(core, n[k], Paint()
        ..strokeWidth = isHot ? 6 : 4
        ..shader = sh
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      canvas.drawLine(core, n[k], Paint()
        ..strokeWidth = isHot ? 2 : 1.4
        ..shader = sh);
    }

    void particle(Offset a, Offset b, double u, Color c, double ra, double rb) {
      final double len = (b - a).distance;
      final double lo = ra / len;
      final double hi = 1 - rb / len;
      if (u < lo || u > hi) return;
      final double fade = math.sin((u - lo) / (hi - lo) * math.pi);
      for (int k = 3; k >= 0; k--) {
        final double uu = (u - k * 0.02).clamp(lo, hi).toDouble();
        final Offset q = Offset.lerp(a, b, uu)!;
        canvas.drawCircle(q, k == 0 ? 3 : 2.4 - k * 0.4, Paint()..color = (k == 0 ? Colors.white : c).withValues(alpha: fade * (k == 0 ? 1 : 0.5 - k * 0.1)));
      }
      canvas.drawCircle(Offset.lerp(a, b, u)!, 8, Paint()
        ..color = c.withValues(alpha: 0.25 * fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }

    for (int k = 0; k < n.length; k++) {
      final Color c = _nodes[k].color;
      for (int j = 0; j < 2; j++) {
        final double u = (t * 1.5 + j * 0.5 + k * 0.21) % 1.0;
        particle(core, n[k], k == 2 ? 1 - u : u, c, coreR + 4, nodeR + 4);
      }
      final int m = (k + 1) % n.length;
      particle(n[k], n[m], (t + k * 0.33) % 1.0, _cyan, nodeR + 4, nodeR + 4);
    }
  }

  @override
  bool shouldRepaint(_DiagramPainter old) => old.t != t || old.hot != hot || old.coreR != coreR;
}

// ===========================================================================
// Transparency pillars: three columns with thin separators (stacked on
// phones).
// ===========================================================================

class _Pillars extends StatelessWidget {
  const _Pillars({this.compact = false});

  /// Beside the diagram on desktop: full width of its column, narrower gaps.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool row = MediaQuery.of(context).size.width >= 760;
    final List<Widget> cols = <Widget>[
      for (int i = 0; i < gccMetrics.length; i++)
        Reveal(delay: Duration(milliseconds: 120 * i), child: _Pillar(gccMetrics[i], fill: row)),
    ];
    Widget sep(bool vertical) => Container(
          width: vertical ? 1 : 120,
          height: vertical ? 220 : 1,
          margin: vertical
              ? EdgeInsets.symmetric(horizontal: compact ? 10 : 20)
              : const EdgeInsets.symmetric(vertical: 26),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
              end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
              colors: const <Color>[Color(0x00A065FF), Color(0x66A065FF), Color(0x00A065FF)],
            ),
          ),
        );
    if (!row) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(children: <Widget>[cols[0], sep(false), cols[1], sep(false), cols[2]]),
      );
    }
    // Equal-height columns, so the three accent bars sit on one line.
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: compact ? double.infinity : 1080),
      child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: cols[0]),
          Center(child: sep(true)),
          Expanded(child: cols[1]),
          Center(child: sep(true)),
          Expanded(child: cols[2]),
        ],
      ),
      ),
    );
  }
}

class _Pillar extends StatefulWidget {
  const _Pillar(this.m, {this.fill = false});
  final GccMetric m;

  /// In the desktop row: fill the column height so the bar sits at the bottom.
  final bool fill;

  @override
  State<_Pillar> createState() => _PillarState();
}

class _PillarState extends State<_Pillar> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final GccMetric m = widget.m;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        child: Column(
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF121638),
                border: Border.all(color: m.color.withValues(alpha: _hover ? 0.9 : 0.5), width: 1.5),
                boxShadow: <BoxShadow>[BoxShadow(color: m.color.withValues(alpha: _hover ? 0.4 : 0.2), blurRadius: _hover ? 24 : 16)],
              ),
              child: Icon(m.icon, color: m.color, size: 26),
            ),
            const SizedBox(height: 16),
            // One fixed size for all three values (no FittedBox, which could
            // shrink one of them more than the others): 42 / 38 / 36 px.
            GradientText(
              m.value,
              textAlign: TextAlign.center,
              style: headStyle(isWide(context) ? 42.0 : (isPhone(context) ? 36.0 : 38.0), weight: FontWeight.w800, height: 1.05),
              colors: m.gradient,
            ),
            const SizedBox(height: 10),
            Text(m.title, textAlign: TextAlign.center, style: headStyle(isWide(context) ? 18.0 : 16.5, color: Colors.white, height: 1.3)),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 270),
              child: Text(m.text, textAlign: TextAlign.center, style: bodyStyle(isWide(context) ? 15.0 : 14.5, color: _soft, height: 1.6)),
            ),
            const SizedBox(height: 18),
            if (widget.fill) const Spacer(),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: _hover ? 64 : 42,
              height: 3,
              decoration: BoxDecoration(
                color: m.color,
                borderRadius: BorderRadius.circular(2),
                boxShadow: <BoxShadow>[BoxShadow(color: m.color.withValues(alpha: 0.7), blurRadius: 8)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
