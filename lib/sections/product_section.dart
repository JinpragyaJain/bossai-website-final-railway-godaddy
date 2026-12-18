import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../theme.dart';
import '../ui/common.dart';
import '../ui/shell.dart';

/// Product section of the single page: six service cards, then the three
/// and the solution offerings.
///
/// [anchors] holds keys for the parts that can be scrolled to directly: the
/// offering ids (shared with SinglePageShell).
class ProductSection extends StatelessWidget {
  const ProductSection({super.key, required this.anchors});
  final Map<String, GlobalKey> anchors;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Section(
          alt: true,
          top: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Compact so the heading and the first row of cards fit the first screen.
              SectionHead(
                title: 'Products and capabilities',
                titleScale: 0.85,
                textScale: 0.92,
                gap: pick(context, 22.0, 20.0),
                text: 'Engineering, AI and data services for pharmaceutical and healthcare companies.',
              ),
              // 3 / 2 / 1 columns; every card as tall as the tallest one.
              ResponsiveGrid(
                maxCols: 3,
                gap: 20,
                breakpointCols: true,
                equalHeight: true,
                children: <Widget>[
                  for (int i = 0; i < services.length; i++)
                    Reveal(delay: Duration(milliseconds: 90 * (i % 3)), child: _ServiceCard(services[i])),
                ],
              ),
            ],
          ),
        ),
        Section(
          bottom: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHead(
                title: 'Solution offerings',
                titleScale: 0.95, // 38 px on desktop (was 40)
                textOneLine: true,
                text: 'Pharma Master Data Management, Clinical Data Management and Cell & Gene Therapy orchestration. '
                    'Each brings together data engineering, domain standards and AI for one part of the life sciences '
                    'value chain.',
              ),
              // Three equal-width cards across the full width, same height;
              // stacked on phones.
              _EqualRow(
                gap: pick(context, 16.0, 12.0),
                children: <Widget>[
                  for (final OfferingInfo o in offerings)
                    _JumpChip(o.name, color: o.accent, onTap: () => goTo(context, Routes.product, section: o.id)),
                ],
              ),
            ],
          ),
        ),
        for (int i = 0; i < offerings.length; i++)
          KeyedSubtree(key: anchors[offerings[i].id], child: _OfferingSection(offerings[i], flip: i.isOdd, alt: i.isOdd)),
      ],
    );
  }
}

/// A service card: picture (or a drawn header), name, short text, two lines
/// of detail and a link to the enquiry form with the service preselected.
class _ServiceCard extends StatefulWidget {
  const _ServiceCard(this.s);
  final Service s;

  @override
  State<_ServiceCard> createState() => _ServiceCardState();
}

class _ServiceCardState extends State<_ServiceCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final Service s = widget.s;
    final int interest = services.indexOf(s);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        transform: Matrix4.translationValues(0, _hover ? -5 : 0, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _hover ? s.accent.withValues(alpha: 0.45) : C.line),
          boxShadow: C.shadow(_hover ? 1.6 : 0.7),
        ),
        clipBehavior: Clip.antiAlias,
        // Fills the height the grid gives it: picture and text at the top,
        // the enquiry link on the bottom edge, so links line up across a row.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
            SizedBox(
              height: 128,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: <Widget>[
                  // Picture zooms in slightly on hover (clipped to its box).
                  ClipRect(
                    child: AnimatedScale(
                    scale: _hover ? 1.06 : 1.0,
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    child: s.image != null
                        ? LazyMount(
                            placeholder: const SizedBox.expand(),
                            child: Image.asset(img(s.image!), fit: BoxFit.cover, semanticLabel: s.imageAlt),
                          )
                        : _DrawnHeader(icon: s.icon, color: s.accent),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: -1,
                    child: Container(
                      width: 40,
                      height: 40,
                      transform: Matrix4.translationValues(0, 19, 0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: C.shadow(),
                      ),
                      child: Icon(s.icon, color: s.accent, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 26, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(s.name, style: headStyle(18, height: 1.3)),
                  const SizedBox(height: 6),
                  Text(s.text, style: bodyStyle(14.5, color: C.muted, height: 1.55)),
                  const SizedBox(height: 10),
                  CheckList(s.points, color: s.accent, size: 14, gap: 6),
                ],
              ),
            ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: LinkBtn('Enquire about ${s.name}', onTap: () => goTo(context, Routes.contact, interest: interest)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Header art for a service without a suitable photo: a soft gradient with
/// a large faint icon and a few connected dots.
class _DrawnHeader extends StatelessWidget {
  const _DrawnHeader({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[const Color(0xFF0C2747), Color.lerp(const Color(0xFF14406F), color, 0.35)!],
        ),
      ),
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CustomPaint(painter: _Dots())),
          Center(child: Icon(icon, size: 72, color: Colors.white.withValues(alpha: 0.85))),
        ],
      ),
    );
  }
}

class _Dots extends CustomPainter {
  const _Dots();

  @override
  void paint(Canvas canvas, Size size) {
    final List<Offset> pts = <Offset>[
      Offset(size.width * 0.12, size.height * 0.3),
      Offset(size.width * 0.28, size.height * 0.7),
      Offset(size.width * 0.75, size.height * 0.22),
      Offset(size.width * 0.88, size.height * 0.66),
      Offset(size.width * 0.62, size.height * 0.85),
    ];
    final Paint line = Paint()
      ..color = const Color(0x3399CCFF)
      ..strokeWidth = 1;
    for (int i = 0; i < pts.length - 1; i++) {
      canvas.drawLine(pts[i], pts[i + 1], line);
    }
    for (final Offset p in pts) {
      canvas.drawCircle(p, 3, Paint()..color = const Color(0x9999CCFF));
    }
  }

  @override
  bool shouldRepaint(_Dots old) => false;
}

/// Children side by side at equal widths and equal heights (the tallest
/// sets it); one per line on phones.
class _EqualRow extends StatelessWidget {
  const _EqualRow({required this.children, this.gap = 16});
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (isPhone(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}

class _JumpChip extends StatefulWidget {
  const _JumpChip(this.label, {required this.color, required this.onTap});
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_JumpChip> createState() => _JumpChipState();
}

class _JumpChipState extends State<_JumpChip> {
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
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 52),
            padding: EdgeInsets.symmetric(horizontal: pick(context, 20.0, 16.0), vertical: 12),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: _hover ? C.a(widget.color, 0.08) : Colors.white,
              // Fully round on one line; softer corners when a label wraps on tablets.
              borderRadius: BorderRadius.circular(isWide(context) || isPhone(context) ? 999 : 18),
              border: Border.all(color: _hover ? widget.color : C.line),
            ),
            child: Row(
              children: <Widget>[
                Container(width: 8, height: 8, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
                const SizedBox(width: 10),
                Expanded(child: Text(widget.label, style: bodyStyle(14.5, weight: FontWeight.w600, color: C.navy, height: 1.3))),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_downward_rounded, size: 16, color: C.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfferingSection extends StatelessWidget {
  const _OfferingSection(this.o, {required this.flip, required this.alt});
  final OfferingInfo o;
  final bool flip;
  final bool alt;

  @override
  Widget build(BuildContext context) {
    final Widget intro = Reveal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(header: true, child: Text(o.name, style: headStyle(pick(context, 40.0, 29.0)))),
          const SizedBox(height: 10),
          Text(o.tagline, style: bodyStyle(18, weight: FontWeight.w600, color: C.navy, height: 1.45)),
          const SizedBox(height: 14),
          Text(o.summary, style: bodyStyle(17, color: C.muted, height: 1.65)),
          const SizedBox(height: 24),
          Text('Capabilities', style: headStyle(16, height: 1.3)),
          const SizedBox(height: 14),
          CheckList(o.capabilities, color: o.accent),
        ],
      ),
    );

    final Widget visual = Reveal(
      delay: const Duration(milliseconds: 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Photo(o.image, height: pick(context, 380.0, 240.0), alt: o.imageAlt),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Standards and regulations', style: headStyle(15, height: 1.3)),
                const SizedBox(height: 12),
                Tags(o.standards, color: o.accent),
              ],
            ),
          ),
        ],
      ),
    );

    return Section(
      alt: alt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TwoCol(
            left: flip ? visual : intro,
            right: flip ? intro : visual,
            align: CrossAxisAlignment.start,
            stackRightFirst: flip,
          ),
          SizedBox(height: pick(context, 56.0, 36.0)),
          Text('How it works', style: headStyle(20, height: 1.3)),
          const SizedBox(height: 18),
          ResponsiveGrid(
            minItem: 240,
            maxCols: 4,
            gap: 18,
            equalHeight: true,
            children: <Widget>[
              for (int i = 0; i < o.details.length; i++)
                Reveal(delay: Duration(milliseconds: 80 * i), child: _DetailCard(o.details[i], o.accent)),
            ],
          ),
          SizedBox(height: pick(context, 40.0, 28.0)),
          Reveal(
            child: Container(
              padding: EdgeInsets.all(pick(context, 28.0, 20.0)),
              decoration: BoxDecoration(
                color: C.a(o.accent, 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: C.a(o.accent, 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Targeted outcomes', style: headStyle(16, height: 1.3)),
                  const SizedBox(height: 14),
                  ResponsiveGrid(
                    minItem: 280,
                    maxCols: 2,
                    gap: 18,
                    children: <Widget>[
                      for (final String t in o.outcomes)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Icon(Icons.trending_up_rounded, size: 20, color: o.accent),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(t, style: bodyStyle(16, weight: FontWeight.w500, color: C.ink, height: 1.55))),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 14,
            runSpacing: 12,
            children: <Widget>[
              PrimaryButton(
                'Enquire about ${o.name}',
                onTap: () => goTo(context, Routes.contact, interest: pharmaItInterest),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard(this.d, this.accent);
  final Detail d;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.line),
        boxShadow: C.shadow(0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(width: 28, height: 3, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text(d.title, style: headStyle(17, height: 1.3)),
          const SizedBox(height: 8),
          Text(d.text, style: bodyStyle(15, color: C.muted, height: 1.55)),
        ],
      ),
    );
  }
}
