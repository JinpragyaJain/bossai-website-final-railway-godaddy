import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import '../theme.dart';
import 'common.dart';

// ===========================================================================
// Navigation helpers
// ===========================================================================

class NavItem {
  const NavItem(this.label, this.route);
  final String label;
  final String route;
}

const List<NavItem> navItems = <NavItem>[
  NavItem('Home', Routes.home),
  NavItem('Product', Routes.product),
  NavItem('Offshore GCC Model', Routes.gcc),
  NavItem('Contact', Routes.contact),
];

/// Height of the fixed navbar. Sections are scrolled to just below it.
double navHeight(BuildContext c) => isWide(c) ? 78 : 66;

/// Scrolls to a section of the single-page site.
///
/// [route] is a section id from [Routes]; [section] (an offering id such as
/// 'clinical-data') narrows it to a part of the
/// Product section. [interest] preselects "Service interest" on the enquiry
/// form and scrolls to the form.
void goTo(BuildContext context, String route, {String? section, int? interest}) {
  final SinglePageScope? scope = SinglePageScope.maybeOf(context);
  if (scope == null) return;
  if (interest != null) scope.interest.value = interest;
  scope.scrollTo(section ?? (interest != null ? Routes.enquiry : route));
}

/// Opens an external link (mailto:, https:) in a new tab or the mail app.
Future<void> openLink(BuildContext context, String url) async {
  final Uri uri = Uri.parse(url.startsWith('http') || url.contains(':') ? url : 'https://$url');
  bool ok = false;
  try {
    ok = await launchUrl(uri, webOnlyWindowName: uri.scheme == 'mailto' ? '_self' : '_blank');
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) toast(context, 'Could not open $url');
}

// ===========================================================================
// Single-page shell: fixed navbar over one scrolling page of sections,
// footer at the end. Navbar links scroll to sections; the active link
// follows the section in view.
// ===========================================================================

/// Gives any widget on the page a way to scroll to a section and to preset
/// the enquiry form's service interest.
class SinglePageScope extends InheritedWidget {
  const SinglePageScope({super.key, required this.scrollTo, required this.interest, required super.child});

  final void Function(String id) scrollTo;
  final ValueNotifier<int?> interest;

  static SinglePageScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SinglePageScope>();

  @override
  bool updateShouldNotify(SinglePageScope old) => false;
}

/// One section of the page, registered under [id] so it can be scrolled to.
class PageSection {
  const PageSection(this.id, this.child, {this.inNav = true, this.dark = false});
  final String id;
  final Widget child;

  /// Dark background: the navbar turns dark with light text while this
  /// section sits right under it.
  final bool dark;

  /// Counts for the navbar's active state (sub-anchors such as offerings
  /// don't).
  final bool inNav;
}

class SinglePageShell extends StatefulWidget {
  const SinglePageShell({
    super.key,
    required this.title,
    required this.sections,
    required this.anchors,
    this.initialSection,
    this.darkTop = false,
  });

  /// Browser-tab title (SEO).
  final String title;
  final List<PageSection> sections;

  /// Extra scroll targets inside sections (e.g. an offering or the enquiry
  /// form), keyed by id. The widgets using them must attach the same keys.
  final Map<String, GlobalKey> anchors;

  /// Section to scroll to when the page opens (from #/?section=...).
  final String? initialSection;

  /// Kept for older call sites; the navbar now follows each section's
  /// [PageSection.dark] flag (the footer counts as dark).
  final bool darkTop;

  @override
  State<SinglePageShell> createState() => _SinglePageShellState();
}

class _SinglePageShellState extends State<SinglePageShell> {
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<int?> _interest = ValueNotifier<int?>(null);
  late final Map<String, GlobalKey> _keys = <String, GlobalKey>{
    for (final PageSection s in widget.sections) s.id: GlobalKey(debugLabel: s.id),
  };
  final GlobalKey _footerKey = GlobalKey(debugLabel: 'footer');
  bool _scrolled = false;
  bool _navDark = true; // theme of the section right under the navbar
  String _active = Routes.home;
  bool _jumping = false; // while a nav click animates, don't fight it

  // Start-up in steps: the first frame builds only the hero; each following
  // frame adds one more section (then the footer). Building and laying out
  // the whole page at once was one long main-thread task; split up, the
  // browser stays responsive in between. Everything below the hero is off
  // screen during these few frames, so nothing visible changes.
  int _mounted = 1;
  int get _total => widget.sections.length + 1; // sections + footer
  bool get _allMounted => _mounted >= _total;

  void _mountNext() {
    if (!mounted || _allMounted) return;
    // A short timer (not a microtask) so each step is its own browser task.
    Future<void>.delayed(const Duration(milliseconds: 16), () {
      if (!mounted || _allMounted) return;
      setState(() => _mounted++);
      WidgetsBinding.instance.addPostFrameCallback((_) => _mountNext());
    });
  }

  /// Builds whatever is still missing at once (before navigating).
  Future<void> _mountAll() async {
    if (_allMounted) return;
    setState(() => _mounted = _total);
    await WidgetsBinding.instance.endOfFrame;
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _mountNext());
    final String? first = widget.initialSection;
    if (first != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          if (mounted) _scrollTo(first);
        });
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _interest.dispose();
    super.dispose();
  }

  GlobalKey? _keyFor(String id) => _keys[id] ?? widget.anchors[id];

  /// Distance from the top of the scroll view to the widget holding [key].
  double? _offsetOf(GlobalKey key) {
    final RenderObject? ro = key.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.attached) return null;
    final double dy = ro.localToGlobal(Offset.zero).dy;
    return _scroll.offset + dy;
  }

  /// Top of [key]'s widget on screen, or null while it isn't laid out.
  double? _topOf(GlobalKey? key) {
    final RenderObject? ro = key?.currentContext?.findRenderObject();
    return ro is RenderBox && ro.attached ? ro.localToGlobal(Offset.zero).dy : null;
  }

  void _onScroll() {
    if (!_allMounted) _mountAll(); // the visitor scrolled before start-up finished
    final bool s = _scroll.offset > 12;
    // The section that starts right under the bar sets its theme.
    final double probe = navHeight(context) + 2;
    bool dark = widget.sections.isEmpty || widget.sections.first.dark;
    for (final PageSection sec in widget.sections) {
      final double? t = _topOf(_keys[sec.id]);
      if (t != null && t <= probe) dark = sec.dark;
    }
    final double? ft = _topOf(_footerKey);
    if (ft != null && ft <= probe) dark = true;
    String active = _active;
    if (!_jumping) {
      final double line = navHeight(context) + 120;
      for (final PageSection sec in widget.sections) {
        if (!sec.inNav) continue;
        final RenderObject? ro = _keys[sec.id]?.currentContext?.findRenderObject();
        if (ro is RenderBox && ro.attached && ro.localToGlobal(Offset.zero).dy <= line) active = sec.id;
      }
      // At the very bottom the last section is the active one.
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 4) active = widget.sections.last.id;
    }
    if (s != _scrolled || active != _active || dark != _navDark) {
      setState(() {
        _scrolled = s;
        _active = active;
        _navDark = dark;
      });
    }
  }

  Future<void> _scrollTo(String id) async {
    await _mountAll();
    if (!mounted) return;
    final GlobalKey? key = _keyFor(id);
    if (key == null) return;
    final double? at = _offsetOf(key);
    if (at == null) return;
    // Land with the section's first line exactly under the fixed navbar.
    final double target = (id == Routes.home ? 0.0 : at - navHeight(context))
        .clamp(0.0, _scroll.position.maxScrollExtent)
        .roundToDouble();
    final String navId = _keys.containsKey(id)
        ? id
        : (id == Routes.enquiry ? Routes.contact : (widget.anchors.containsKey(id) ? Routes.product : _active));
    setState(() => _active = navId);
    _jumping = true;
    if (reduceMotion(context)) {
      _scroll.jumpTo(target);
    } else {
      await _scroll.animateTo(target, duration: const Duration(milliseconds: 750), curve: Curves.easeInOutCubic);
    }
    // Pictures above the target may have loaded during the scroll and moved
    // it; settle on the exact spot.
    if (mounted && id != Routes.home) {
      final double? again = _offsetOf(key);
      if (again != null) {
        final double fixed = (again - navHeight(context)).clamp(0.0, _scroll.position.maxScrollExtent).roundToDouble();
        if ((fixed - _scroll.offset).abs() > 1) _scroll.jumpTo(fixed);
      }
    }
    _jumping = false;
    _onScroll();
  }

  @override
  Widget build(BuildContext context) {
    return SinglePageScope(
      scrollTo: _scrollTo,
      interest: _interest,
      child: Title(
        title: widget.title,
        color: C.blue,
        child: Scaffold(
          backgroundColor: C.bg,
          body: Stack(
            children: <Widget>[
              Positioned.fill(
                child: SingleChildScrollView(
                  controller: _scroll,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < widget.sections.length && i < _mounted; i++)
                        KeyedSubtree(
                          key: _keys[widget.sections[i].id],
                          child: PauseWhenOffscreen(child: widget.sections[i].child),
                        ),
                      if (_allMounted) SiteFooter(key: _footerKey),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: NavBar(current: _active, solid: _scrolled, dark: _navDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Logo
// ===========================================================================

class Logo extends StatelessWidget {
  const Logo({super.key, this.height = 34, this.light = false});
  final bool light;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'BossAi home',
      link: true,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => goTo(context, Routes.home),
          child: Image.asset(light ? 'assets/images/logo_light.png' : 'assets/images/logo_dark.png', height: height, filterQuality: FilterQuality.medium),
        ),
      ),
    );
  }
}

// ===========================================================================
// Navbar
// ===========================================================================

class NavBar extends StatefulWidget {
  const NavBar({super.key, required this.current, required this.solid, this.dark = false});

  /// The section under the bar is dark: dark bar, white logo, light links.
  final bool dark;
  final String current;
  final bool solid;

  @override
  State<NavBar> createState() => _NavBarState();
}

class _NavBarState extends State<NavBar> {
  bool _open = false;

  void _go(String route) {
    setState(() => _open = false);
    goTo(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final bool desktop = MediaQuery.of(context).size.width >= 1000;
    if (desktop && _open) _open = false;
    final bool solid = widget.solid || _open;
    // The open mobile menu is always light so its links read clearly.
    final bool onDark = widget.dark && !_open;
    final double h = navHeight(context);
    const Color darkBar = Color(0xF00D1228);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: !solid ? C.a(Colors.white, 0.0) : (onDark ? darkBar : C.a(Colors.white, 0.97)),
        border: Border(
          bottom: BorderSide(color: !solid ? C.a(C.line, 0.0) : (onDark ? const Color(0x24A0AAFF) : C.line)),
        ),
        boxShadow: !solid
            ? null
            : <BoxShadow>[
                BoxShadow(color: onDark ? const Color(0x40000000) : const Color(0x0D0B1B33), blurRadius: 16, offset: const Offset(0, 4)),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            height: h,
            child: MaxW(
              child: Row(
                children: <Widget>[
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Logo(key: ValueKey<bool>(onDark), height: desktop ? 36 : 30, light: onDark),
                  ),
                  const Spacer(),
                  if (desktop) ...<Widget>[
                    for (final NavItem n in navItems)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _NavLink(n.label, active: n.route == widget.current, onDark: onDark, onTap: () => _go(n.route)),
                      ),
                    const SizedBox(width: 16),
                    PrimaryButton('Enquiry', small: true, arrow: false, onTap: () => _go(Routes.enquiry)),
                  ] else ...<Widget>[
                    PrimaryButton('Enquiry', small: true, arrow: false, onTap: () => _go(Routes.enquiry)),
                    const SizedBox(width: 6),
                    Semantics(
                      button: true,
                      label: _open ? 'Close menu' : 'Open menu',
                      excludeSemantics: true,
                      child: IconButton(
                        onPressed: () => setState(() => _open = !_open),
                        icon: Icon(_open ? Icons.close_rounded : Icons.menu_rounded, color: onDark ? Colors.white : C.navy, size: 26),
                        tooltip: _open ? 'Close menu' : 'Menu',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
                    padding: const EdgeInsets.only(top: 8, bottom: 20),
                    child: MaxW(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (final NavItem n in navItems)
                            _MobileLink(n.label, active: n.route == widget.current, onTap: () => _go(n.route)),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  const _NavLink(this.label, {required this.active, required this.onTap, this.onDark = false});
  final bool onDark;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final bool on = widget.active || _hover;
    return Semantics(
      link: true,
      selected: widget.active,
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 350),
                  style: bodyStyle(15, weight: widget.active ? FontWeight.w600 : FontWeight.w500, color: widget.onDark ? (on ? Colors.white : const Color(0xC7FFFFFF)) : (on ? C.navy : C.muted), height: 1.2),
                  child: Text(widget.label),
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 2,
                  width: widget.active ? 22 : (_hover ? 14 : 0),
                  decoration: BoxDecoration(color: widget.onDark ? const Color(0xFF8EC3FF) : C.blue, borderRadius: BorderRadius.circular(2)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileLink extends StatelessWidget {
  const _MobileLink(this.label, {required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      selected: active,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: active ? C.a(C.blue, 0.07) : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(label, style: bodyStyle(17, weight: FontWeight.w600, color: active ? C.blue : C.navy, height: 1.3)),
        ),
      ),
    );
  }
}

// ===========================================================================
// Footer
// ===========================================================================

class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.of(context).size.width;
    final int cols = w >= 1000 ? 4 : (w >= 640 ? 2 : 1);

    final Widget brand = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Logo(height: 34, light: true),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Text(companyShort, style: bodyStyle(15, color: _footSoft, height: 1.6)),
        ),
        const SizedBox(height: 18),
        _FootLink('LinkedIn', onTap: () => openLink(context, linkedInLink), external: true),
      ],
    );

    final List<Widget> columns = <Widget>[
      brand,
      _FootCol('Quick links', <Widget>[
        for (final NavItem n in navItems) _FootLink(n.label, onTap: () => goTo(context, n.route)),
      ]),
      _FootCol('Offerings', <Widget>[
        for (final OfferingInfo o in offerings) _FootLink(o.name, onTap: () => goTo(context, Routes.product, section: o.id)),
        _FootLink('Offshore GCC Model', onTap: () => goTo(context, Routes.gcc)),
      ]),
      _FootCol('Contact', <Widget>[
        Text(companyAddressLines, style: bodyStyle(15, color: _footSoft, height: 1.6)),
        const SizedBox(height: 10),
        _FootLink(companyEmail, onTap: () => openLink(context, 'mailto:$companyEmail')),
        _FootLink('Send an enquiry', onTap: () => goTo(context, Routes.enquiry)),
      ]),
    ];

    return Container(
      width: double.infinity,
      // Dark footer with a faint blue line along the top.
      decoration: const BoxDecoration(color: C.footerBg, border: Border(top: BorderSide(color: Color(0x405B86FF)))),
      padding: EdgeInsets.only(top: pick(context, 56.0, 40.0), bottom: 24),
      child: MaxW(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ResponsiveGrid(minItem: 200, maxCols: cols, gap: 40, children: columns),
            const SizedBox(height: 48),
            Container(height: 1, color: const Color(0x1AFFFFFF)),
            const SizedBox(height: 22),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 20,
              runSpacing: 8,
              children: <Widget>[
                Text('© ${DateTime.now().year} $companyName. All rights reserved.', style: bodyStyle(14, color: const Color(0xFF8E99B5))),
                Text('Engineering · AI Solutions · Veeva Systems', style: bodyStyle(14, color: const Color(0xFF8E99B5))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FootCol extends StatelessWidget {
  const _FootCol(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: headStyle(16, color: Colors.white, height: 1.3)),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }
}

class _FootLink extends StatefulWidget {
  const _FootLink(this.label, {required this.onTap, this.external = false});
  final String label;
  final VoidCallback onTap;
  final bool external;

  @override
  State<_FootLink> createState() => _FootLinkState();
}

class _FootLinkState extends State<_FootLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        link: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: Text(
              widget.label + (widget.external ? ' ↗' : ''),
              // Electric blue on hover; magenta for external links (LinkedIn).
              style: bodyStyle(15, color: _hover ? (widget.external ? const Color(0xFFE85BCB) : const Color(0xFF6EA8FF)) : _footSoft, height: 1.45),
            ),
          ),
        ),
      ),
    );
  }
}

const Color _footSoft = Color(0xFFA9B3CC); // footer text on dark

/// Simple fade between routes (instant when reduced motion is on). The site
/// is a single page, so this only runs when an address opens it.
class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute({required Widget child, required RouteSettings settings})
      : super(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 320),
          reverseTransitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) => child,
          transitionsBuilder: (BuildContext context, Animation<double> a, Animation<double> b, Widget child) {
            if (reduceMotion(context)) return child;
            return FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOut), child: child);
          },
        );
}
