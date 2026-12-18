import 'dart:math' as math;

// EqualHeightGrid's render object needs these, which material_ui does not re-export.
import 'package:flutter/rendering.dart'
    show BoxHitTestResult, ContainerBoxParentData, ContainerRenderObjectMixin, RenderBoxContainerDefaultsMixin;
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Widest the page content gets.
const double kMax = 1200;

String img(String name) => 'assets/images/$name.webp';

// ---------------------------------------------------------------------------
// Layout
// ---------------------------------------------------------------------------

/// Centres content and applies the page gutter.
class MaxW extends StatelessWidget {
  const MaxW({super.key, required this.child, this.max = kMax});
  final Widget child;
  final double max;

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.of(context).size.width;
    final double gutter = w >= 1000 ? 32 : (w >= 640 ? 24 : 18);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: Padding(padding: EdgeInsets.symmetric(horizontal: gutter), child: child),
      ),
    );
  }
}

/// A full-width band. [alt] gives it the off-white ground.
class Section extends StatelessWidget {
  const Section({super.key, required this.child, this.alt = false, this.top = 64, this.bottom = 64, this.background});
  final Widget child;
  final bool alt;

  /// Overrides the white / off-white ground (e.g. transparent on dark).
  final Color? background;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final double k = isWide(context) ? 1.0 : (isPhone(context) ? 0.6 : 0.78);
    return Container(
      width: double.infinity,
      color: background ?? (alt ? C.bg2 : C.bg),
      padding: EdgeInsets.only(top: top * k, bottom: bottom * k),
      child: MaxW(child: child),
    );
  }
}

/// Lays children out in as many equal columns as fit.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItem = 280,
    this.maxCols = 3,
    this.gap = 24,
    this.equalHeight = false,
    this.breakpointCols = false,
  });
  final List<Widget> children;
  final double minItem;
  final int maxCols;
  final double gap;

  /// Every item gets the height of the tallest one (across all rows), so
  /// rows line up and bottoms align. Items should fill the height they are
  /// given (e.g. a Column with MainAxisAlignment.spaceBetween).
  final bool equalHeight;

  /// Use the site breakpoints instead of [minItem]: 3 columns on desktop,
  /// 2 on tablet, 1 on phones (never more than [maxCols]).
  final bool breakpointCols;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
      final double w = box.maxWidth;
      int cols = breakpointCols
          ? (isWide(context) ? 3 : (isPhone(context) ? 1 : 2))
          : ((w + gap) / (minItem + gap)).floor();
      cols = cols.clamp(1, maxCols).toInt();
      if (cols > children.length && children.isNotEmpty) cols = children.length;
      if (equalHeight) return EqualHeightGrid(columns: cols, gap: gap, children: children);
      final double itemW = (w - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: <Widget>[for (final Widget c in children) SizedBox(width: itemW, child: c)],
      );
    });
  }
}

/// A grid whose items all share one height: that of the tallest item at the
/// current column width. Nothing is given a fixed height, so text never
/// clips, and the height is worked out again whenever the width changes.
class EqualHeightGrid extends MultiChildRenderObjectWidget {
  const EqualHeightGrid({super.key, required this.columns, this.gap = 24, required super.children});
  final int columns;
  final double gap;

  @override
  RenderEqualHeightGrid createRenderObject(BuildContext context) => RenderEqualHeightGrid(columns: columns, gap: gap);

  @override
  void updateRenderObject(BuildContext context, RenderEqualHeightGrid renderObject) {
    renderObject
      ..columns = columns
      ..gap = gap;
  }
}

class _GridData extends ContainerBoxParentData<RenderBox> {}

class RenderEqualHeightGrid extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _GridData>, RenderBoxContainerDefaultsMixin<RenderBox, _GridData> {
  RenderEqualHeightGrid({required int columns, required double gap})
      : _columns = columns,
        _gap = gap;

  int _columns;
  int get columns => _columns;
  set columns(int v) {
    if (v == _columns) return;
    _columns = v;
    markNeedsLayout();
  }

  double _gap;
  double get gap => _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _GridData) child.parentData = _GridData();
  }

  double _itemWidth(double w) => math.max(0.0, (w - _gap * (_columns - 1)) / _columns);

  int get _rows => (childCount / _columns).ceil();

  double _total(double itemH) => childCount == 0 ? 0.0 : _rows * itemH + _gap * (_rows - 1);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final double w = constraints.maxWidth;
    final double iw = _itemWidth(w);
    double h = 0;
    RenderBox? c = firstChild;
    while (c != null) {
      h = math.max(h, c.getDryLayout(BoxConstraints(minWidth: iw, maxWidth: iw)).height);
      c = childAfter(c);
    }
    return constraints.constrain(Size(w, _total(h)));
  }

  @override
  void performLayout() {
    final double w = constraints.maxWidth;
    final double iw = _itemWidth(w);
    // Pass 1: natural height of every item at this width.
    double h = 0;
    RenderBox? c = firstChild;
    while (c != null) {
      c.layout(BoxConstraints(minWidth: iw, maxWidth: iw), parentUsesSize: true);
      h = math.max(h, c.size.height);
      c = childAfter(c);
    }
    // Pass 2: every item at the tallest height, placed in rows.
    int i = 0;
    c = firstChild;
    while (c != null) {
      c.layout(BoxConstraints.tightFor(width: iw, height: h), parentUsesSize: true);
      final int row = i ~/ _columns, col = i % _columns;
      (c.parentData! as _GridData).offset = Offset(col * (iw + _gap), row * (h + _gap));
      i++;
      c = childAfter(c);
    }
    size = constraints.constrain(Size(w, _total(h)));
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) => _intrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _intrinsicHeight(width);

  double _intrinsicHeight(double width) {
    final double iw = _itemWidth(width);
    double h = 0;
    RenderBox? c = firstChild;
    while (c != null) {
      h = math.max(h, c.getMaxIntrinsicHeight(iw));
      c = childAfter(c);
    }
    return _total(h);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}

/// Two columns on wide screens, stacked on narrow ones.
class TwoCol extends StatelessWidget {
  const TwoCol({
    super.key,
    required this.left,
    required this.right,
    this.leftFlex = 1,
    this.rightFlex = 1,
    this.gap = 64,
    this.breakAt = 1000,
    this.align = CrossAxisAlignment.center,
    this.stackRightFirst = false,
  });
  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;
  final double gap;
  final double breakAt;
  final CrossAxisAlignment align;
  final bool stackRightFirst;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).size.width < breakAt) {
      final List<Widget> kids = stackRightFirst ? <Widget>[right, left] : <Widget>[left, right];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[kids[0], SizedBox(height: gap * 0.55), kids[1]],
      );
    }
    return Row(
      crossAxisAlignment: align,
      children: <Widget>[
        Expanded(flex: leftFlex, child: left),
        SizedBox(width: gap),
        Expanded(flex: rightFlex, child: right),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Text
// ---------------------------------------------------------------------------

/// Small sentence-case label above a heading.
class Label extends StatelessWidget {
  const Label(this.text, {super.key, this.color = C.blue});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 10),
        Flexible(child: Text(text, style: bodyStyle(14, weight: FontWeight.w600, color: color, height: 1.3))),
      ],
    );
  }
}

class SectionHead extends StatelessWidget {
  const SectionHead({super.key, required this.title, this.text, this.maxW = 720, this.onDark = false, this.titleScale = 1.0, this.textOneLine = false, this.textScale = 1.0, this.gap});
  final String title;

  /// Shrinks the heading (e.g. 0.93 for a slightly smaller one).
  final double titleScale;

  /// On desktop, let the description use the full content width instead of
  /// the 720 px reading measure, so a short line stays on one line. Text
  /// still wraps if it is wider than the page, so it can never overflow.
  final bool textOneLine;

  /// Shrinks the description.
  final double textScale;

  /// Space under the block (default 36 desktop / 28 smaller).
  final double? gap;
  final bool onDark;
  final String? text;
  final double maxW;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: gap ?? pick(context, 36.0, 28.0)),
      child: Reveal(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: textOneLine && isWide(context) ? double.infinity : maxW),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: headStyle(pick(context, 40.0, 28.0) * titleScale, color: onDark ? C.onDark : C.navy, height: 1.15)),
              if (text != null) ...<Widget>[
                SizedBox(height: textScale < 1 ? 8 : 14),
                Text(
                  text!,
                  style: bodyStyle(pick(context, 18.0, 16.0) * textScale, color: onDark ? C.onDarkSoft : C.muted, height: 1.65),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

/// Solid electric-blue button. Darkens and lifts slightly on hover.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton(this.label, {super.key, required this.onTap, this.arrow = true, this.small = false, this.minWidth});
  final String label;
  final VoidCallback onTap;
  final bool arrow;
  final bool small;
  final double? minWidth;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (bool v) => setState(() => _hover = v),
        onShowFocusHighlight: (bool v) => setState(() => _hover = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            widget.onTap();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            constraints: BoxConstraints(minWidth: widget.minWidth ?? 0, minHeight: widget.small ? 42 : 52),
            transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
            padding: EdgeInsets.symmetric(horizontal: widget.small ? 18 : 26),
            decoration: BoxDecoration(
              color: _hover ? C.blueDark : C.blue,
              borderRadius: BorderRadius.circular(999),
              boxShadow: <BoxShadow>[
                BoxShadow(color: C.a(C.blue, _hover ? 0.32 : 0.22), blurRadius: _hover ? 22 : 14, offset: const Offset(0, 8)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: bodyStyle(widget.small ? 14.5 : 16, weight: FontWeight.w600, color: Colors.white, height: 1.2),
                  ),
                ),
                if (widget.arrow) ...<Widget>[
                  AnimatedContainer(duration: const Duration(milliseconds: 200), width: _hover ? 12 : 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White button with a fine border.
class SecondaryButton extends StatefulWidget {
  const SecondaryButton(this.label, {super.key, required this.onTap, this.small = false});
  final String label;
  final VoidCallback onTap;
  final bool small;

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton> {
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
            constraints: BoxConstraints(minHeight: widget.small ? 42 : 52),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: widget.small ? 18 : 24),
            decoration: BoxDecoration(
              color: _hover ? C.bg3 : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _hover ? C.blue : C.lineStrong),
            ),
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              style: bodyStyle(widget.small ? 14.5 : 16, weight: FontWeight.w600, color: C.navy, height: 1.2),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text link with an arrow.
class LinkBtn extends StatefulWidget {
  const LinkBtn(this.label, {super.key, required this.onTap, this.color = C.blue});
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  State<LinkBtn> createState() => _LinkBtnState();
}

class _LinkBtnState extends State<LinkBtn> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  widget.label,
                  style: bodyStyle(15, weight: FontWeight.w600, color: _hover ? C.blueDark : widget.color, height: 1.4),
                ),
              ),
              AnimatedContainer(duration: const Duration(milliseconds: 200), width: _hover ? 10 : 6),
              Icon(Icons.arrow_forward_rounded, size: 17, color: _hover ? C.blueDark : widget.color),
            ],
          ),
        ),
      ),
    );
  }
}

/// A light section that follows a dark one: a soft shadow fades down from
/// its top edge so the change from dark to light is gentle.
class LightSeam extends StatelessWidget {
  const LightSeam({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // A hairline only: the old 90 px shadow band read as empty space.
    return Stack(
      children: <Widget>[
        child,
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 1,
          child: IgnorePointer(child: ColoredBox(color: Color(0x14172B4D))),
        ),
      ],
    );
  }
}

/// A thin blue-to-magenta line along the top of a dark section.
class DarkSeam extends StatelessWidget {
  const DarkSeam({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: <Color>[Color(0x005B86FF), Color(0x805B86FF), Color(0x80E85BCB), Color(0x00E85BCB)]),
      ),
    );
  }
}

/// Stretches a child to the full width of its column.
class FullWidth extends StatelessWidget {
  const FullWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(width: double.infinity, child: child);
}

/// Full width on phones, natural width elsewhere.
class PhoneWide extends StatelessWidget {
  const PhoneWide({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => isPhone(context) ? FullWidth(child: child) : child;
}

// ---------------------------------------------------------------------------
// Small pieces
// ---------------------------------------------------------------------------

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = C.blue});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: C.a(color, 0.07),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: C.a(color, 0.22)),
      ),
      child: Text(text, style: bodyStyle(13, weight: FontWeight.w600, color: C.navy, height: 1.25)),
    );
  }
}

class Tags extends StatelessWidget {
  const Tags(this.items, {super.key, this.color = C.blue});
  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: <Widget>[for (final String t in items) Tag(t, color: color)]);
  }
}

/// Short list with a check mark in a soft tinted circle.
class CheckList extends StatelessWidget {
  const CheckList(this.items, {super.key, this.color = C.blue, this.size = 16, this.textColor = C.ink, this.gap = 12});
  final List<String> items;

  /// Space under each item.
  final double gap;
  final Color textColor;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final String t in items)
          Padding(
            padding: EdgeInsets.only(bottom: gap),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  margin: EdgeInsets.only(top: size * 0.12),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(color: C.a(color, 0.1), shape: BoxShape.circle),
                  child: Icon(Icons.check_rounded, size: 15, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(t, style: bodyStyle(size, color: textColor, height: 1.55))),
              ],
            ),
          ),
      ],
    );
  }
}

/// Picture with rounded corners and no stretching.
class Photo extends StatelessWidget {
  const Photo(this.name, {super.key, this.height, this.radius = 20, this.alignment = Alignment.center, this.alt});
  final String name;
  final double? height;
  final double radius;
  final Alignment alignment;
  final String? alt;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: LazyMount(
        placeholder: SizedBox(width: double.infinity, height: height),
        child: Image.asset(
        img(name),
        fit: BoxFit.cover,
        alignment: alignment,
        width: double.infinity,
        height: height,
        semanticLabel: alt,
        excludeFromSemantics: alt == null,
        ),
      ),
    );
  }
}

/// A large figure with a label underneath.
class Figure extends StatelessWidget {
  const Figure({super.key, required this.value, required this.label, this.text, this.color = C.blue});
  final String value;
  final String label;
  final String? text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(value, style: headStyle(pick(context, 44.0, 36.0), weight: FontWeight.w800, color: color, height: 1.0)),
        const SizedBox(height: 10),
        Text(label, style: headStyle(17, weight: FontWeight.w700, height: 1.3)),
        if (text != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(text!, style: bodyStyle(15, color: C.muted, height: 1.55)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Motion
// ---------------------------------------------------------------------------

/// Pauses a looping controller when the visitor asks for reduced motion.
/// Call at the top of build().
void syncMotion(BuildContext context, AnimationController c, {bool reverse = false}) {
  if (reduceMotion(context)) {
    if (c.isAnimating) c.stop();
  } else if (!c.isAnimating) {
    c.repeat(reverse: reverse);
  }
}

/// Fades and lifts its child in the first time it scrolls into view.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = Duration.zero});
  final Widget child;
  final Duration delay;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _shown = false;
  ScrollPosition? _pos;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pos?.removeListener(_check);
    _pos = Scrollable.maybeOf(context)?.position;
    _pos?.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_shown || !mounted) return;
    if (reduceMotion(context)) {
      setState(() => _shown = true);
      return;
    }
    final RenderObject? ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;
    if (ro.localToGlobal(Offset.zero).dy < MediaQuery.of(context).size.height * 0.92) {
      _shown = true;
      Future<void>.delayed(widget.delay, () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Before reveal the child rests at low opacity so nothing is ever blank.
    final bool on = _shown;
    return AnimatedOpacity(
      opacity: on ? 1.0 : 0.2,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: on ? Offset.zero : const Offset(0, 0.04),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Gentle floating motion.
class Bob extends StatefulWidget {
  const Bob({super.key, required this.child, this.amp = 8, this.seconds = 7, this.phase = 0});
  final Widget child;
  final double amp;
  final double seconds;
  final double phase;

  @override
  State<Bob> createState() => _BobState();
}

class _BobState extends State<Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: Duration(milliseconds: (widget.seconds * 1000).round()))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    syncMotion(context, _c);
    return AnimatedBuilder(
      animation: _c,
      builder: (BuildContext context, Widget? child) {
        final double t = (_c.value + widget.phase) % 1.0;
        return Transform.translate(offset: Offset(0, math.sin(t * math.pi * 2) * widget.amp), child: child);
      },
      child: widget.child,
    );
  }
}

// ---------------------------------------------------------------------------
// Forms and toasts
// ---------------------------------------------------------------------------

final RegExp kEmailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// Phone numbers: digits with optional +, spaces, dots, dashes and brackets;
/// 7 to 15 digits in all (the international maximum).
final RegExp kPhoneRe = RegExp(r'^\+?[0-9\s().-]+$');

/// Error text for a phone field, or null when it is fine.
String? phoneError(String? v) {
  final String t = (v ?? '').trim();
  if (t.isEmpty) return 'Enter your phone number.';
  final int digits = t.replaceAll(RegExp(r'[^0-9]'), '').length;
  if (!kPhoneRe.hasMatch(t) || digits < 7 || digits > 15) {
    return 'Enter a valid phone number: 7 to 15 digits, with an optional + and country code.';
  }
  return null;
}

OutlineInputBorder _outline(Color c, [double w = 1.2]) {
  return OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));
}

InputDecoration fieldDeco(String label, {String? hint}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    labelStyle: bodyStyle(15, color: C.muted),
    floatingLabelStyle: bodyStyle(14, weight: FontWeight.w600, color: C.blue),
    hintStyle: bodyStyle(15, color: const Color(0xFF8A94A6)),
    errorStyle: bodyStyle(13, color: C.err, height: 1.3),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: _outline(C.lineStrong),
    enabledBorder: _outline(C.lineStrong),
    focusedBorder: _outline(C.blue, 1.8),
    errorBorder: _outline(C.err),
    focusedErrorBorder: _outline(C.err, 1.8),
  );
}

void toast(BuildContext context, String message) {
  final ScaffoldMessengerState m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(content: Text(message), duration: const Duration(milliseconds: 2800)));
}


/// Pauses every animation inside [child] while it is scrolled out of view
/// (with a margin), and resumes it when it comes back. Ambient effects such
/// as particles and pulses then cost nothing off screen, which keeps
/// scrolling and input responsive. Nothing changes on screen.
class PauseWhenOffscreen extends StatefulWidget {
  const PauseWhenOffscreen({super.key, required this.child, this.margin = 200});
  final Widget child;

  /// Extra distance above and below the viewport that still counts as visible.
  final double margin;

  @override
  State<PauseWhenOffscreen> createState() => _PauseWhenOffscreenState();
}

class _PauseWhenOffscreenState extends State<PauseWhenOffscreen> {
  ScrollPosition? _pos;
  bool _on = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ScrollPosition? p = Scrollable.maybeOf(context)?.position;
    if (p != _pos) {
      _pos?.removeListener(_check);
      _pos = p?..addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (!mounted) return;
    final RenderObject? ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;
    final double top = ro.localToGlobal(Offset.zero).dy;
    final double h = MediaQuery.sizeOf(context).height;
    final bool on = top + ro.size.height > -widget.margin && top < h + widget.margin;
    if (on != _on) setState(() => _on = on);
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TickerMode(enabled: _on, child: widget.child);
}


/// Builds [child] only once its place on the page comes within [margin] of
/// the screen, and keeps it from then on. Until then [placeholder] holds the
/// exact same space, so nothing moves. The whole page is built at start-up,
/// so without this every picture below the fold (and the map's satellite
/// tiles) would be downloaded before the visitor scrolls.
class LazyMount extends StatefulWidget {
  const LazyMount({super.key, required this.child, required this.placeholder, this.margin = 900});
  final Widget child;
  final Widget placeholder;

  /// Distance below (and above) the screen at which loading starts.
  final double margin;

  @override
  State<LazyMount> createState() => _LazyMountState();
}

class _LazyMountState extends State<LazyMount> {
  ScrollPosition? _pos;
  bool _on = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_on) return;
    final ScrollPosition? p = Scrollable.maybeOf(context)?.position;
    if (p != _pos) {
      _pos?.removeListener(_check);
      _pos = p?..addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_on || !mounted) return;
    final RenderObject? ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;
    final double top = ro.localToGlobal(Offset.zero).dy;
    final double h = MediaQuery.sizeOf(context).height;
    if (top + ro.size.height > -widget.margin && top < h + widget.margin) {
      _pos?.removeListener(_check);
      _pos = null;
      setState(() => _on = true);
    }
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _on ? widget.child : widget.placeholder;
}
