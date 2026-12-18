import 'package:material_ui/material_ui.dart';

import 'data.dart';
import 'pages/home_page.dart';
import 'theme.dart';
import 'ui/shell.dart';

void main() {
  runApp(const BossAiApp());
}

class BossAiApp extends StatelessWidget {
  const BossAiApp({super.key});

  /// The site is a single page. A section can be opened directly with
  /// yoursite.com/#/?section=product (or offshore-gcc, contact, enquiry, an
  /// offering id).
  ///
  /// Addresses from the earlier multi-page site (#/product, #/offshore-gcc,
  /// #/contact) still work: they open the same page at that section.
  static Widget pageFor(String name) {
    final Uri uri = Uri.tryParse(name) ?? Uri(path: '/');
    String? section = uri.queryParameters['section'];
    switch (uri.path.replaceAll(RegExp(r'/+$'), '')) {
      case '/product':
        section ??= Routes.product;
      case '/offshore-gcc':
        section ??= Routes.gcc;
      case '/contact':
        section ??= Routes.contact;
    }
    return HomePage(section: section);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BossAi',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      onGenerateRoute: (RouteSettings s) => FadeRoute<void>(settings: s, child: pageFor(s.name ?? '/')),
    );
  }
}
