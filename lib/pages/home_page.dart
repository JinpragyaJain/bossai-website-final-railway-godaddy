import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../sections/contact_section.dart';
import '../sections/gcc_section.dart';
import '../sections/product_section.dart';
import '../ui/common.dart';
import '../ui/hero_slider.dart';
import '../ui/shell.dart';

/// The whole site: one page with Home (hero), Product, Offshore GCC Model and
/// Contact sections, then the footer. The navbar scrolls between them.
///
/// [section] (from #/?section=<id>) scrolls to a section or anchor when the
/// page opens.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.section});
  final String? section;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Scroll targets inside sections.
  final Map<String, GlobalKey> _anchors = <String, GlobalKey>{
    for (final OfferingInfo o in offerings) o.id: GlobalKey(debugLabel: o.id),
    Routes.enquiry: GlobalKey(debugLabel: Routes.enquiry),
  };

  @override
  Widget build(BuildContext context) {
    return SinglePageShell(
      title: 'BossAi | Intelligent Data & AI Offerings for Life Sciences',
      darkTop: true,
      initialSection: widget.section,
      anchors: _anchors,
      sections: <PageSection>[
        const PageSection(Routes.home, HeroSlider(), dark: true),
        PageSection(Routes.product, LightSeam(child: ProductSection(anchors: _anchors))),
        const PageSection(Routes.gcc, GccSection(), dark: true),
        PageSection(Routes.contact, LightSeam(child: ContactSection(formKey: _anchors[Routes.enquiry]!))),
      ],
    );
  }
}
