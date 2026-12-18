import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../theme.dart';
import '../ui/common.dart';
import '../ui/gcc_partnership.dart';
import '../ui/shell.dart';

/// Offshore GCC Model section of the single page: the partnership section
/// (dark, animated) and how the engagement works.
/// Presented as an engagement and delivery offering, not as an established
/// GCC operation.
class GccSection extends StatelessWidget {
  const GccSection({super.key});

  @override
  Widget build(BuildContext context) {
    // Dark section: deep navy to dark purple behind all three parts.
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[C.gccTop, C.gccBottom],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DarkSeam(),
          GccPartnership(),
          _Blocks(),
        ],
      ),
    );
  }
}

/// Sections A–E of the brief.
class _Blocks extends StatelessWidget {
  const _Blocks();

  @override
  Widget build(BuildContext context) {
    return Section(
      background: Colors.transparent,
      top: 24,
      bottom: 56,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SectionHead(
            onDark: true,
            title: 'An engagement model built around your teams',
            titleScale: 0.75, // 30 px on desktop, matching the compact Offshore GCC type
            textOneLine: true,
            text: 'Dedicated engineering, AI and Veeva teams in India for US pharmaceutical and healthcare companies.',
          ),
          ResponsiveGrid(
            minItem: 320,
            maxCols: 2,
            children: <Widget>[
              for (int i = 0; i < gccBlocks.length; i++)
                Reveal(delay: Duration(milliseconds: 80 * (i % 2)), child: _BlockCard(gccBlocks[i])),
            ],
          ),
          const SizedBox(height: 36),
          Center(
            child: PhoneWide(
              child: PrimaryButton(
                'Discuss Your Offshore Team Requirements',
                onTap: () => goTo(context, Routes.contact, interest: gccInterest),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockCard extends StatelessWidget {
  const _BlockCard(this.b);
  final GccBlock b;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(pick(context, 30.0, 22.0)),
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x24A0AAFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: const Color(0x265B86FF), borderRadius: BorderRadius.circular(12)),
            child: Icon(b.icon, color: const Color(0xFF8FB0FF), size: 24),
          ),
          const SizedBox(height: 18),
          Text(b.title, style: headStyle(19, color: C.onDark, height: 1.3)),
          const SizedBox(height: 8),
          Text(b.intro, style: bodyStyle(14.5, color: C.onDarkSoft, height: 1.6)),
          const SizedBox(height: 18),
          CheckList(b.points, size: 14.5, color: const Color(0xFF8FB0FF), textColor: const Color(0xFFDCE1F5)),
        ],
      ),
    );
  }
}
