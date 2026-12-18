import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// All site content lives here, so copy changes never touch layout code.
///
/// Sources:
///   [LS]    BossAI_Life_Sciences_Offerings-v2 deck
///   [PD]    BossAI_Client_Pitch_Deck
///   [BRIEF] the website brief (December 2026)
///   [SITE]  the current bossaitech.com
/// Nothing is invented: no customers, testimonials, case studies, logos,
/// certifications or standalone products.

// ===========================================================================
// Company and contact (configurable)
// ===========================================================================

const String companyName = 'BossAi Tech Pvt. Ltd.';
const String companyShort =
    'Intelligent data and AI offerings for life sciences, delivered by dedicated engineering teams in India.';

/// Contact details. Change them here; every page reads from these.
const String companyEmail = 'HR@bossaitech.com'; // [SITE]
const String companySite = 'www.bossaitech.com';
const String companySiteUrl = 'https://www.bossaitech.com';
const String companyAddressLines = "A-201, Kosmos by Chordia's\nGopalpura Bypass Road, Jaipur\nRajasthan 302019, India";
const String companyAddress = "A-201, Kosmos by Chordia's, Gopalpura Bypass Road, Jaipur, Rajasthan 302019, India";

/// Company LinkedIn page. Paste the URL here; until then the footer's
/// LinkedIn link opens a LinkedIn company search for BossAi Tech.
const String linkedInUrl = '';
String get linkedInLink =>
    linkedInUrl.isNotEmpty ? linkedInUrl : 'https://www.linkedin.com/search/results/companies/?keywords=BossAi%20Tech';

/// Map pin for the office (see README before launch).
const double officeLat = 26.8800;
const double officeLng = 75.7342;
const String mapsUrl =
    "https://www.google.com/maps/search/?api=1&query=Kosmos+by+Chordia%27s%2C+Gopalpura+Bypass+Road%2C+Jaipur+302019";

/// Backend API base URL. Override at build/run time with:
/// --dart-define=API_BASE_URL=https://api.yourdomain.com
const String _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8001',
);

/// Where the enquiry form POSTs JSON.
const String enquiryEndpoint = '$_apiBaseUrl/api/enquiry';

// ===========================================================================
// Routes
// ===========================================================================

/// The site is one page. These are the ids of its sections; the navbar,
/// buttons and links scroll to them (goTo in ui/shell.dart). A section can
/// also be opened directly with #/?section=<id>.
class Routes {
  Routes._();
  static const String home = 'home';
  static const String product = 'product';
  static const String gcc = 'offshore-gcc';
  static const String contact = 'contact';
  static const String enquiry = 'enquiry'; // the form inside Contact
}

/// Anchors inside the Product section:
/// goTo(context, Routes.product, section: Offering.cgt).
class Offering {
  Offering._();
  static const String mdm = 'pharma-mdm';
  static const String cdm = 'clinical-data';
  static const String cgt = 'cell-gene-therapy';
}

// ===========================================================================
// Home hero: four slides [BRIEF]
// ===========================================================================

class HeroSlide {
  const HeroSlide({
    required this.label,
    required this.heading,
    required this.text,
    required this.cta,
    required this.image,
    required this.imageAlt,
    required this.route,
    this.arg,
    this.points = const <String>[],
    this.highlight,
    this.accent = C.blue,
    this.cutout = false,
    this.focusX = 0.5,
  });
  final String label; // small line above the heading
  final String heading;
  final String text;
  final List<String> points; // not shown in the hero; kept for reference
  final String cta;

  /// Slide picture (.webp in assets/images, name without the extension).
  /// It sits on the right of the hero and fades into the background on its
  /// left edge, so keep the subject in its right half.
  final String image;
  final String imageAlt;
  final String route;
  final Object? arg;
  final String? highlight; // words in the heading shown in the accent colour
  final Color accent;


  /// True for a picture on a transparent background (shown whole, on a soft
  /// blue glow); false for a photo (fills the right side, cropped to fit).
  final bool cutout;

  /// For photos: which part stays in view when the sides are cropped,
  /// from -1 (left edge) to 1 (right edge).
  final double focusX;
}

const List<HeroSlide> heroSlides = <HeroSlide>[
  HeroSlide(
    label: 'BossAi for life sciences',
    heading: 'Intelligent Data & AI Offerings for Life Sciences',
    highlight: 'Life Sciences',
    text: 'Accelerating trusted data governance, clinical trial velocity, and personalized vein-to-vein therapy orchestration.',
    cta: 'Explore Our Offerings',
    image: 'hero_s1',
    focusX: 0.5,
    imageAlt: 'Profile of a woman whose face turns into glowing blue and orange circuit pathways',
    route: Routes.product,
  ),
  HeroSlide(
    label: 'Pharma Master Data Management',
    heading: 'Build a Trusted Foundation for Pharmaceutical Data',
    text: 'Create a single source of truth across HCP, HCO, Patient, and Product domains through AI-driven master data management.',
    points: <String>[
      'AI-driven entity resolution',
      'Automated data stewardship',
      'Regulatory data standardization',
      'CRM and ERP data synchronization',
    ],
    cta: 'Explore Pharma MDM',
    image: 'hero_s2',
    cutout: true,
    imageAlt: 'A human profile made of circuit-board pathways',
    route: Routes.product,
    arg: Offering.mdm,
  ),
  HeroSlide(
    label: 'Clinical Data Management',
    heading: 'Accelerate Clinical Research Through Intelligent Data',
    text: 'Improve clinical data workflows with AI-assisted standardization, automated quality checks and efficient clinical data processing.',
    points: <String>[
      'EDC, eCOA and ePRO data integration',
      'AI-assisted SDTM and ADaM mapping',
      'Clinical anomaly detection',
      'Risk-Based Quality Management',
    ],
    cta: 'Explore Clinical Data',
    image: 'hero_s3',
    focusX: 0.24,
    imageAlt: 'A robotic hand with glowing wireframe fingers reaching over a lit data surface',
    route: Routes.product,
    arg: Offering.cdm,
    accent: C.cyan,
  ),
  HeroSlide(
    label: 'Cell & Gene Therapy',
    heading: 'Connect Every Step of the Cell & Gene Therapy Journey',
    text: 'Enable end-to-end vein-to-vein orchestration with reliable patient-product traceability and cold-chain visibility.',
    points: <String>[
      'Chain of Identity (COI)',
      'Chain of Custody (COC)',
      'Cryogenic cold-chain monitoring',
      'Long-term patient follow-up',
    ],
    cta: 'Explore Cell & Gene Therapy',
    image: 'hero_s4',
    focusX: -0.2,
    imageAlt: 'Two scientists studying a holographic DNA model beside a cryogenic sample chamber',
    route: Routes.product,
    arg: Offering.cgt,
    accent: C.cyan,
  ),
];

// ===========================================================================
// Product: services and capabilities [SITE][PD][LS]
// ===========================================================================

class Service {
  const Service(this.name, this.text, this.points, this.image, this.imageAlt, this.icon, this.accent);
  final String name;
  final String text;
  final List<String> points;
  final String? image; // null: drawn header (no suitable photo yet)
  final String imageAlt;
  final IconData icon;
  final Color accent;
}

const List<Service> services = <Service>[
  Service(
    'Data Engineering',
    'Ingestion pipelines, golden records and standardised datasets, with lineage and audit trails throughout.',
    <String>['EDC, eCOA, ePRO and lab integration', 'Data lineage and audit trails'],
    'svc_data',
    'A glowing database stack linked to a cloud, servers, files and analytics charts',
    Icons.storage_outlined,
    C.blue,
  ),
  Service(
    'AI Solutions',
    'AI and machine learning for life sciences data: entity resolution, anomaly detection and AI-assisted standards mapping.',
    <String>['AI Match & Merge', 'AI-assisted SDTM and ADaM mapping'],
    'svc_ai',
    'A glowing brain with a processor chip at its centre, wired to circuit lines',
    Icons.psychology_outlined,
    Color(0xFF8B5CF6),
  ),
  Service(
    'Healthcare & Pharma IT',
    'Systems for pharmaceutical and healthcare companies, from master data and clinical trials to cell and gene therapy.',
    <String>['Pharma MDM and clinical data', 'Cell & Gene Therapy orchestration'],
    'svc_health',
    'A scientist in a lab coat looking through a microscope in a laboratory',
    Icons.local_hospital_outlined,
    C.cyan,
  ),
  Service(
    'Salesforce',
    'Salesforce work for life sciences and healthcare teams: setup, customisation and integration with your other systems.',
    <String>['Salesforce setup and customisation', 'Integration with your data platforms'],
    'salesforce',
    'The Salesforce cloud logo, glowing with wavy blue and pink lines on a purple background',
    Icons.contact_page_outlined,
    C.cyan,
  ),
  Service(
    'Cloud Engineering',
    'Multi-cloud deployment with security and governance built for regulated work.',
    <String>['Role-based access and HIPAA / GDPR controls', 'Immutable audit trails'],
    'svc_cloud',
    'A glowing cloud above rows of data-centre servers and a city at night',
    Icons.cloud_outlined,
    C.cyan,
  ),
  Service(
    'Veeva Systems',
    'Veeva talent for life sciences teams, including Veeva Vault work and reference data sync with Veeva OpenData.',
    <String>['Veeva Vault center of excellence', 'Veeva OpenData connectors'],
    'svc_veeva',
    'Smiling scientists in lab coats at a bench of flasks, with the Veeva logo on a cloud behind them',
    Icons.hub_outlined,
    Color(0xFF8B5CF6),
  ),
];

// ===========================================================================
// Product: three solution offerings [BRIEF][LS]
// ===========================================================================

class Detail {
  const Detail(this.title, this.text);
  final String title;
  final String text;
}

class OfferingInfo {
  const OfferingInfo({
    required this.id,
    required this.name,
    required this.tagline,
    required this.summary,
    required this.capabilities,
    required this.details,
    required this.outcomes,
    required this.standards,
    required this.image,
    required this.imageAlt,
    required this.accent,
  });
  final String id;
  final String name;
  final String tagline;
  final String summary;
  final List<String> capabilities; // [BRIEF]
  final List<Detail> details; // [LS]
  final List<String> outcomes; // [LS]
  final List<String> standards; // [LS]
  final String image;
  final String imageAlt;
  final Color accent;
}

const List<OfferingInfo> offerings = <OfferingInfo>[
  OfferingInfo(
    id: Offering.mdm,
    name: 'Pharma Master Data Management',
    tagline: 'Trusted multi-domain golden records, powered by AI',
    summary: 'A single source of truth across HCP, HCO, patient and product data, with AI-driven entity resolution, '
        'automated stewardship and built-in regulatory standards.',
    capabilities: <String>[
      'Multi-domain golden records',
      'HCP, HCO, Payer, Account and Product hierarchies',
      'AI Match & Merge',
      'Reference data synchronization',
      'Data lineage and audit trails',
    ],
    details: <Detail>[
      Detail('AI Match & Merge', 'ML models resolve fuzzy duplicates across fragmented CRM and ERP feeds.'),
      Detail('Reference data sync', 'Direct connectors to Veeva OpenData, IQVIA OneKey and NPI.'),
      Detail('Smart data stewardship', 'Auto-approves high-confidence matches and routes exceptions to a data steward.'),
      Detail('Lineage and audit trails', 'Full 21 CFR Part 11 compliant change tracking.'),
    ],
    outcomes: <String>[
      '40–60% reduction in manual data stewardship effort through self-learning match rules',
      '99.5%+ golden record accuracy for omnichannel HCP engagement and territory alignment',
    ],
    standards: <String>['ISO IDMP', 'xEVMPD', 'Sunshine Act', 'Open Payments / EFPIA'],
    image: 'pharma_lab',
    imageAlt: 'A scientist in a lab coat checks a tablet beside screens of product data, next to a pharmaceutical filling line',
    accent: C.blue,
  ),
  OfferingInfo(
    id: Offering.cdm,
    name: 'Clinical Data Management',
    tagline: 'From first patient in to database lock',
    summary: 'Clinical data ingested from every source, standardised to CDISC and checked continuously, so studies '
        'reach database lock sooner and stay inspection-ready.',
    capabilities: <String>[
      'Data ingestion and standardization',
      'EDC, eCOA, ePRO and laboratory integration',
      'SDTM and ADaM mapping',
      'Anomaly detection',
      'Medical coding and RBQM',
    ],
    details: <Detail>[
      Detail('Universal connectors', 'Harmonise EDC (Medidata, Veeva), labs, imaging and ePRO.'),
      Detail('Automated CDISC mapping', 'AI speeds up SDTM and ADaM dataset generation, with a reusable metadata repository.'),
      Detail('Smart discrepancy detection', 'Flags cross-form anomalies and protocol deviations early.'),
      Detail('AI medical coding and RBQM', 'Auto-coding for MedDRA and WHODrug terms; central statistical monitoring and KRI alerts.'),
    ],
    outcomes: <String>[
      'Up to 35% faster database lock through continuous, automated data cleaning',
      '70% reduction in manual query generation and repetitive medical coding review',
    ],
    standards: <String>['CDISC SDTM', 'CDISC ADaM', 'MedDRA', 'WHODrug'],
    image: 'lab_woman',
    imageAlt: 'A scientist in safety glasses working in a laboratory',
    accent: C.cyan,
  ),
  OfferingInfo(
    id: Offering.cgt,
    name: 'Cell & Gene Therapy',
    tagline: 'End-to-end vein-to-vein orchestration and traceability',
    summary: 'An unbroken digital thread from apheresis through manufacturing to infusion, linking every handoff, '
        'schedule and temperature reading to the right patient.',
    capabilities: <String>[
      'Vein-to-vein orchestration',
      'Chain of Identity and Chain of Custody',
      'Dynamic scheduling',
      'Cryogenic IoT telemetry',
      'Long-term follow-up registries',
    ],
    details: <Detail>[
      Detail('Cryptographic COI / COC', 'An unbroken digital thread linking apheresis, manufacturing and infusion.'),
      Detail('Dynamic scheduling engine', 'Aligns treatment centres, couriers and cleanroom capacity, for autologous and allogeneic therapies.'),
      Detail('Cryogenic IoT telemetry', 'Real-time LN2 temperature, shock and GPS excursion monitoring.'),
      Detail('15-year LTFU registries', 'Automated post-infusion safety tracking, with MES / LIMS batch records linked to patients.'),
    ],
    outcomes: <String>[
      'Zero-defect patient-product matching at the point of care',
      'Predictive slot optimization reduces vein-to-vein turnaround time',
    ],
    standards: <String>['FDA / EMA ATMP traceability', 'Electronic batch records', 'GS1 Serialization'],
    image: 'pill_dna',
    imageAlt: 'A glass capsule holding a glowing DNA helix beside circuit patterns',
    accent: C.magenta,
  ),
];

OfferingInfo offeringById(String id) => offerings.firstWhere((OfferingInfo o) => o.id == id);


// ===========================================================================
// Offshore GCC model [BRIEF][PD][SITE][LS]
// Items the brief listed but that are not yet confirmed (team-size range,
// hardware/insurance/statutory cost lines, HIPAA-aware practices, 21 CFR
// Part 11 training) are deliberately left out until confirmed.
// ===========================================================================

class GccBlock {
  const GccBlock(this.title, this.intro, this.points, this.icon);
  final String title;
  final String intro;
  final List<String> points;
  final IconData icon;
}

const List<GccBlock> gccBlocks = <GccBlock>[
  GccBlock(
    'Dedicated Engineering Teams',
    'Engineers assigned to your programmes, not shared across clients, with a focus on long-term team stability.',
    <String>['Dedicated engineering resources', 'Scalable team structures', 'Long-term engineering partnerships'],
    Icons.groups_outlined,
  ),
  GccBlock(
    'Open-Book Commercial Model',
    'You pay actual cost, fully visible, plus a fixed management margin.',
    <String>[
      '100% open-book cost visibility',
      'Fixed management margin',
      'Zero hidden blended-rate markups',
      'Transparent team and delivery costs',
    ],
    Icons.receipt_long_outlined,
  ),
  GccBlock(
    'India Delivery Model',
    'An India-based engineering team working with US pharmaceutical and healthcare clients.',
    <String>['India-based engineering team', 'Collaboration with US-based clients', 'Structured communication and delivery', 'Scalable offshore operations'],
    Icons.public_outlined,
  ),
  GccBlock(
    'Domain-Aligned Engineering',
    'Engineers who work in the systems and standards of pharma and healthcare.',
    <String>['Pharma and Healthcare IT', 'AI/ML Engineering', 'Data Engineering', 'Cloud Engineering', 'Software Development', 'Veeva Systems'],
    Icons.hub_outlined,
  ),
  GccBlock(
    'Compliance-Aware Engineering',
    'Delivery planned around regulated work, on a platform built for it.',
    <String>[
      'GxP validation planning, with IQ/OQ/PQ and compliance sign-off',
      '21 CFR Part 11 compliant audit trails and change tracking',
      'HIPAA / GDPR controls and role-based access',
    ],
    Icons.fact_check_outlined,
  ),
];

// ===========================================================================
// Offshore GCC partnership section (Home + Offshore GCC page) [PD]
// ===========================================================================
const String gccHeadline = 'Strategic Client Partnership & Transparent Cost-Plus Delivery Model';
/// One sentence under the headline (was a subtitle plus a two-line paragraph).
const String gccSubheadline = 'Build your offshore engineering, AI and product development center in India with complete '
    'transparency, zero hidden markups and full open-book cost visibility.';

class GccMetric {
  const GccMetric(this.value, this.title, this.text, this.icon, this.color, this.gradient);
  final String value;
  final String title;
  final String text;
  final IconData icon;
  final Color color; // icon ring and accent line
  final List<Color> gradient; // the large figure
}

const List<GccMetric> gccMetrics = <GccMetric>[
  GccMetric('100%', 'Open-Book Cost Visibility', 'Complete visibility into delivery costs and pricing.',
      Icons.visibility_outlined, Color(0xFF5B86FF), <Color>[Color(0xFF5B7CFA), Color(0xFFC86BE0), Color(0xFF22D3EE)]),
  GccMetric('Fixed', 'Predictable Management Margin', 'A transparent, predictable management margin.',
      Icons.balance_rounded, Color(0xFFA065FF), <Color>[Color(0xFFA065FF), Color(0xFFE255B5), Color(0xFF22D3EE)]),
  GccMetric('Zero', 'Hidden Blended Rate Markups', 'No hidden blended rate markups.',
      Icons.block_rounded, Color(0xFFE85BCB), <Color>[Color(0xFFE85BCB), Color(0xFF22D3EE)]),
];

// ===========================================================================
// Enquiry form
// ===========================================================================

/// "Service interest" options on the enquiry form.
const List<String> interests = <String>[
  'Data Engineering',
  'AI Solutions',
  'Healthcare & Pharma IT',
  'Salesforce',
  'Cloud Engineering',
  'Veeva Systems',
  'Offshore GCC Model',
  'Something else',
];

/// Indexes into [interests] used by buttons that preselect an option.
const int pharmaItInterest = 2;
const int gccInterest = 6;