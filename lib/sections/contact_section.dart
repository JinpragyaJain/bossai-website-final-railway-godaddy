import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../data/countries_data.dart';
import '../services/enquiry_service.dart';
import '../theme.dart';
import '../ui/common.dart';
import '../ui/shell.dart';
// The map and its packages (flutter_map, latlong2) are a separate chunk,
// fetched only when the Contact section nears the screen.
import '../ui/site_map.dart' deferred as site_map;

/// Contact section of the single page: introduction, contact details and
/// map on the left, the enquiry form on the right. [formKey] marks the form
/// so the navbar's Enquiry button can scroll to it.
class ContactSection extends StatelessWidget {
  const ContactSection({super.key, required this.formKey});
  final GlobalKey formKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: C.bg2, // light section: soft icy blue
      padding: EdgeInsets.symmetric(vertical: pick(context, 64.0, 48.0)),
      child: MaxW(
        child: TwoCol(
          leftFlex: 9,
          rightFlex: 11,
          gap: 56,
          align: CrossAxisAlignment.start,
          left: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Intro(),
              SizedBox(height: 28),
              _Details(),
              SizedBox(height: 12),
              _DeferredMap(height: 280),
            ],
          ),
          right: KeyedSubtree(key: formKey, child: const _EnquiryForm()),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    return Reveal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              "Let's Build Something Meaningful Together.",
              style: headStyle(
                pick(context, 50.0, 34.0),
                weight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Connect with our team to discuss your Life Sciences technology requirements and engineering needs.',
            style: bodyStyle(pick(context, 19.0, 16.5), color: C.muted, height: 1.65),
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details();

  @override
  Widget build(BuildContext context) {
    return Reveal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Contact details', style: headStyle(pick(context, 32.0, 26.0))),
          const SizedBox(height: 26),
          _DetailRow(
            icon: Icons.mail_outline_rounded,
            label: 'Email',
            value: companyEmail,
            onTap: () => openLink(context, 'mailto:$companyEmail'),
          ),
          _DetailRow(
            icon: Icons.location_on_outlined,
            label: 'Office',
            value: companyAddressLines,
            onTap: () => openLink(context, mapsUrl),
          ),
          _DetailRow(
            icon: Icons.language_rounded,
            label: 'Website',
            value: companySite,
            onTap: () => openLink(context, companySiteUrl),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatefulWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  State<_DetailRow> createState() => _DetailRowState();
}

class _DetailRowState extends State<_DetailRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        link: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _hover ? C.blue : C.line),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: C.a(C.blue, 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(widget.icon, size: 20, color: C.blue),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.label,
                          style: bodyStyle(
                            13.5,
                            weight: FontWeight.w600,
                            color: C.muted,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.value,
                          style: bodyStyle(
                            15.5,
                            weight: FontWeight.w600,
                            color: C.navy,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Enquiry form (ported from contact_page.dart, wired to HttpEnquiryService)
// ===========================================================================

enum _Status { editing, sending, sent, failed }

class _EnquiryForm extends StatefulWidget {
  const _EnquiryForm();

  @override
  State<_EnquiryForm> createState() => _EnquiryFormState();
}

class _EnquiryFormState extends State<_EnquiryForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final EnquiryService _enquiryService = HttpEnquiryService();

  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _jobTitle = TextEditingController();
  final TextEditingController _company = TextEditingController();
  final TextEditingController _pincode = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _comments = TextEditingController();

  String _selectedDialCode = '+91';
  String? _selectedCountry;
  String? _selectedInquiryType;

  ValueNotifier<int?>? _preset; // set by buttons elsewhere on the page
  bool _tried = false;
  _Status _status = _Status.editing;
  EnquiryResult? _submittedResult;
  String? _errorMessage;

  static const List<String> _inquiryOptions = <String>[
    'Business / Platform Inquiry',
    'Clinical Trials & R&D Engineering',
    'Pharma Compliance & Data Lakehouse',
    'Partnerships',
    'Career Question',
    'Media Query',
    'Other',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ValueNotifier<int?>? n = SinglePageScope.maybeOf(context)?.interest;
    if (n != _preset) {
      _preset?.removeListener(_onPreset);
      _preset = n?..addListener(_onPreset);
    }
  }

  void _onPreset() {
    final int? i = _preset?.value;
    if (i != null && i >= 0 && i < interests.length) {
      final String presetLabel = interests[i];
      setState(() {
        _selectedInquiryType = _inquiryOptions.contains(presetLabel)
            ? presetLabel
            : _inquiryOptions.first;
        if (_status != _Status.sending) _status = _Status.editing;
      });
    }
  }

  @override
  void dispose() {
    _preset?.removeListener(_onPreset);
    for (final TextEditingController c in <TextEditingController>[
      _firstName,
      _lastName,
      _email,
      _phone,
      _jobTitle,
      _company,
      _pincode,
      _address,
      _comments,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _emailBody =>
      'Name: ${_firstName.text.trim()} ${_lastName.text.trim()}\n'
      'Email: ${_email.text.trim()}\n'
      'Phone: $_selectedDialCode ${_phone.text.trim()}\n'
      'Job Title: ${_jobTitle.text.trim()}\n'
      'Company: ${_company.text.trim()}\n'
      'Country: ${_selectedCountry ?? ''}\n'
      'Pincode: ${_pincode.text.trim()}\n'
      'Address: ${_address.text.trim()}\n'
      'Inquiry Type: ${_selectedInquiryType ?? ''}\n\n'
      '${_comments.text.trim()}';

  String get _mailto {
    final String subject = Uri.encodeComponent(
      'Enquiry: ${_selectedInquiryType ?? 'General'} (${_company.text.trim()})',
    );
    return 'mailto:$companyEmail?subject=$subject&body=${Uri.encodeComponent(_emailBody)}';
  }

  Future<void> _submit() async {
    setState(() {
      _tried = true;
      _errorMessage = null;
    });

    if (!(_form.currentState?.validate() ?? false)) {
      toast(context, 'Please check the highlighted fields.');
      return;
    }

    setState(() => _status = _Status.sending);

    try {
      final EnquiryResult result = await _enquiryService.submitEnquiry(
        EnquiryPayload(
          firstName: _firstName.text.trim(),
          lastName: _lastName.text.trim(),
          email: _email.text.trim(),
          countryCode: _selectedDialCode,
          phoneNumber: _phone.text.trim(),
          jobTitle: _jobTitle.text.trim(),
          company: _company.text.trim(),
          country: _selectedCountry!,
          pincode: _pincode.text.trim(),
          address: _address.text.trim(),
          inquiryType: _selectedInquiryType!,
          comments: _comments.text.trim(),
        ),
      );

      if (!mounted) return;
      setState(() {
        _submittedResult = result;
        _status = _Status.sent;
      });
    } on EnquiryException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _status = _Status.failed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Something went wrong while sending your enquiry.';
        _status = _Status.failed;
      });
    }
  }

  void _reset() {
    _form.currentState?.reset();
    for (final TextEditingController c in <TextEditingController>[
      _firstName,
      _lastName,
      _email,
      _phone,
      _jobTitle,
      _company,
      _pincode,
      _address,
      _comments,
    ]) {
      c.clear();
    }
    setState(() {
      _selectedDialCode = '+91';
      _selectedCountry = null;
      _selectedInquiryType = null;
      _submittedResult = null;
      _errorMessage = null;
      _tried = false;
      _status = _Status.editing;
    });
  }

  AutovalidateMode get _auto =>
      _tried ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled;

  Widget _field(
    TextEditingController c,
    String label, {
    String? Function(String?)? validator,
    TextInputType? type,
    int lines = 1,
    String? hint,
    List<String>? autofill,
    List<TextInputFormatter>? formatters,
  }) {
    return TextFormField(
      controller: c,
      keyboardType: type,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 4,
      textInputAction: lines == 1 ? TextInputAction.next : TextInputAction.newline,
      autofillHints: autofill,
      inputFormatters: formatters,
      style: bodyStyle(16, color: C.navy),
      decoration: fieldDeco(label, hint: hint),
      validator: validator,
      autovalidateMode: _auto,
    );
  }

  String? _required(String? v, String message) =>
      (v == null || v.trim().isEmpty) ? message : null;

  @override
  Widget build(BuildContext context) {
    Widget body = const SizedBox.shrink();
    switch (_status) {
      case _Status.editing:
      case _Status.sending:
        body = _formBody(context);
      case _Status.sent:
        final String refId = _submittedResult?.referenceId ?? 'BOSS-CONFIRMED';
        final String firstName = _firstName.text.trim();
        body = _result(
          icon: Icons.check_rounded,
          title: 'Thank you${firstName.isEmpty ? '' : ', $firstName'}.',
          text:
              'Your enquiry has been received. Our team will reply to ${_email.text.trim()} within a few business days (typically 1–2 business days).',
          referenceId: refId,
          actions: <Widget>[
            SecondaryButton('Send another enquiry', onTap: _reset),
          ],
        );
      case _Status.failed:
        body = _result(
          icon: Icons.error_outline_rounded,
          error: true,
          title: 'Your enquiry did not go through',
          text: _errorMessage ??
              'Something went wrong while sending. Please try again, or send it by email instead.',
          actions: <Widget>[
            PhoneWide(child: PrimaryButton('Try again', onTap: _submit)),
            PhoneWide(
              child: SecondaryButton(
                'Edit details',
                onTap: () => setState(() => _status = _Status.editing),
              ),
            ),
            PhoneWide(
              child: SecondaryButton(
                'Send by email',
                onTap: () => openLink(context, _mailto),
              ),
            ),
          ],
        );
    }

    return Reveal(
      delay: const Duration(milliseconds: 120),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(pick(context, 36.0, 20.0)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: C.line),
          boxShadow: C.shadow(1.6),
        ),
        child: AnimatedSwitcher(
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 280),
          child: KeyedSubtree(
            key: ValueKey<bool>(
              _status == _Status.editing || _status == _Status.sending,
            ),
            child: body,
          ),
        ),
      ),
    );
  }

  Widget _formBody(BuildContext context) {
    final bool sending = _status == _Status.sending;
    final bool two = MediaQuery.of(context).size.width >= 640;
    final List<String> dialCodes =
        kCountriesAZ.map((c) => c.dialCode).toSet().toList();

    Widget pair(Widget a, Widget b, {int flexA = 1, int flexB = 1}) => two
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(flex: flexA, child: a),
              const SizedBox(width: 16),
              Expanded(flex: flexB, child: b),
            ],
          )
        : Column(children: <Widget>[a, const SizedBox(height: 16), b]);

    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Send an enquiry', style: headStyle(24, height: 1.3)),
            const SizedBox(height: 6),
            Text(
              'Fields marked * are required.',
              style: bodyStyle(14, color: C.muted),
            ),
            const SizedBox(height: 24),

            // Row 1: First Name & Last Name
            pair(
              _field(
                _firstName,
                'First Name *',
                autofill: const <String>[AutofillHints.givenName],
                validator: (String? v) => _required(v, 'Enter your first name.'),
              ),
              _field(
                _lastName,
                'Last Name *',
                autofill: const <String>[AutofillHints.familyName],
                validator: (String? v) => _required(v, 'Enter your last name.'),
              ),
            ),
            const SizedBox(height: 16),

            // Row 2: Work Email
            _field(
              _email,
              'Email *',
              type: TextInputType.emailAddress,
              autofill: const <String>[AutofillHints.email],
              validator: (String? v) {
                final String t = (v ?? '').trim();
                if (t.isEmpty) return 'Enter your email.';
                if (!kEmailRe.hasMatch(t)) {
                  return 'Enter a valid email address, like name@company.com.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Row 3: Country Code + Phone Number
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 120,
                  child: KeyedSubtree(
                    key: ValueKey<String>(_selectedDialCode),
                    child: DropdownButtonFormField<String>(
                      initialValue: dialCodes.contains(_selectedDialCode)
                          ? _selectedDialCode
                          : dialCodes.first,
                      isExpanded: true,
                      decoration: fieldDeco('Code *'),
                      style: bodyStyle(15, color: C.navy),
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      icon: const Icon(Icons.expand_more_rounded, color: C.muted),
                      items: <DropdownMenuItem<String>>[
                        for (final String code in dialCodes)
                          DropdownMenuItem<String>(
                            value: code,
                            child: Text(code, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (String? val) {
                        if (val != null) setState(() => _selectedDialCode = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _field(
                    _phone,
                    'Contact Number *',
                    type: TextInputType.phone,
                    hint: 'Phone number',
                    autofill: const <String>[AutofillHints.telephoneNumber],
                    formatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9\s\-()]')),
                    ],
                    validator: (String? v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Contact number is required.';
                      }
                      final String digits = v.replaceAll(RegExp(r'\D'), '');
                      if (digits.length < 6 || digits.length > 15) {
                        return 'Enter a valid 6–15 digit phone number.';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Row 4: Job Title & Company
            pair(
              _field(
                _jobTitle,
                'Job Title *',
                autofill: const <String>[AutofillHints.jobTitle],
                validator: (String? v) => _required(v, 'Enter your job title.'),
              ),
              _field(
                _company,
                'Company *',
                autofill: const <String>[AutofillHints.organizationName],
                validator: (String? v) =>
                    _required(v, 'Enter your company name.'),
              ),
            ),
            const SizedBox(height: 16),

            // Row 5: Country (A-Z Dropdown) & Pincode
            pair(
              KeyedSubtree(
                key: ValueKey<String?>(_selectedCountry),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedCountry,
                  isExpanded: true,
                  decoration: fieldDeco('Location / Country *'),
                  style: bodyStyle(16, color: C.navy),
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  icon: const Icon(Icons.expand_more_rounded, color: C.muted),
                  items: <DropdownMenuItem<String>>[
                    for (final c in kCountriesAZ)
                      DropdownMenuItem<String>(
                        value: c.name,
                        child: Text(c.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (String? val) {
                    if (val == null) return;
                    final match = kCountriesAZ.firstWhere((c) => c.name == val);
                    setState(() {
                      _selectedCountry = val;
                      _selectedDialCode = match.dialCode;
                    });
                  },
                  validator: (String? v) =>
                      (v == null || v.isEmpty) ? 'Select a country.' : null,
                  autovalidateMode: _auto,
                ),
              ),
              _field(
                _pincode,
                'Pincode / Postal Code *',
                hint: 'e.g. 302001',
                autofill: const <String>[AutofillHints.postalCode],
                formatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\s\-]')),
                ],
                validator: (String? v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Pincode is required.';
                  }
                  if (v.trim().length < 3 || v.trim().length > 12) {
                    return 'Enter a valid pincode.';
                  }
                  return null;
                },
              ),
              flexA: 3,
              flexB: 2,
            ),
            const SizedBox(height: 16),

            // Row 6: Address (Optional)
            _field(
              _address,
              'Address (Optional)',
              lines: 2,
              hint: 'Street address, suite, city',
              autofill: const <String>[AutofillHints.streetAddressLine1],
            ),
            const SizedBox(height: 16),

            // Row 7: How can we help?
            KeyedSubtree(
              key: ValueKey<String?>(_selectedInquiryType),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedInquiryType,
                isExpanded: true,
                decoration: fieldDeco('How can we help? *'),
                style: bodyStyle(16, color: C.navy),
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(12),
                icon: const Icon(Icons.expand_more_rounded, color: C.muted),
                items: <DropdownMenuItem<String>>[
                  for (final String opt in _inquiryOptions)
                    DropdownMenuItem<String>(
                      value: opt,
                      child: Text(opt, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (String? val) =>
                    setState(() => _selectedInquiryType = val),
                validator: (String? v) =>
                    (v == null || v.isEmpty) ? 'Choose an option.' : null,
                autovalidateMode: _auto,
              ),
            ),
            const SizedBox(height: 16),

            // Row 8: Comments
            _field(
              _comments,
              'Comments *',
              lines: 4,
              hint:
                  'Tell us about your requirements, timelines and any systems involved.',
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter your comments.' : null,
            ),
            const SizedBox(height: 24),

            // Submit Button
            Align(
              alignment: Alignment.centerLeft,
              child: PhoneWide(
                child: sending
                    ? Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 26),
                        decoration: BoxDecoration(
                          color: C.a(C.blue, 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: C.blue,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Sending…',
                              style: bodyStyle(
                                16,
                                weight: FontWeight.w600,
                                color: C.blue,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      )
                    : PrimaryButton('Submit Enquiry', onTap: _submit),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _result({
    required IconData icon,
    required String title,
    required String text,
    required List<Widget> actions,
    String? referenceId,
    bool error = false,
  }) {
    final Color c = error ? C.err : C.blue;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: C.a(c, 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: c, size: 26),
          ),
          const SizedBox(height: 20),
          Text(title, style: headStyle(24, height: 1.3)),
          const SizedBox(height: 10),
          Text(text, style: bodyStyle(16, color: C.muted, height: 1.6)),
          if (referenceId != null) ...<Widget>[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.bg2,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: C.line),
              ),
              child: Text(
                'Reference ID: $referenceId',
                style: bodyStyle(14.5, weight: FontWeight.w600, color: C.navy),
              ),
            ),
          ],
          const SizedBox(height: 26),
          Wrap(spacing: 12, runSpacing: 12, children: actions),
        ],
      ),
    );
  }
}

/// Loads the satellite map's code when the contact section nears the screen,
/// then shows it. Until then it shows an empty frame of exactly the same
/// size and look, so nothing moves when the map arrives.
class _DeferredMap extends StatefulWidget {
  const _DeferredMap({required this.height});
  final double height;

  @override
  State<_DeferredMap> createState() => _DeferredMapState();
}

class _DeferredMapState extends State<_DeferredMap> {
  static Future<void>? _load; // shared, so the chunk is requested once
  bool _ready = false;

  void _start() {
    if (_load != null && _ready) return;
    _load ??= site_map.loadLibrary();
    _load!.then((_) {
      if (mounted && !_ready) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return site_map.SatelliteMap(height: widget.height);
    // The map's code and its satellite tiles are only fetched once the
    // contact section comes near the screen.
    return LazyMount(
      placeholder: _frame(),
      child: Builder(builder: (BuildContext context) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _start());
        return _frame();
      }),
    );
  }

  Widget _frame() {
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: C.bg2,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: C.line),
        boxShadow: C.shadow(1.4),
      ),
    );
  }
}