import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app_theme.dart';
import '../models/resume_draft.dart';
import '../models/resume_template.dart';
import '../models/score_result.dart';
import '../services/document_action_controller.dart';
import '../services/document_service.dart';
import '../services/score_engine.dart';
import '../services/template_catalog.dart';
import '../services/username_policy.dart';
import '../widgets/resume_preview.dart';
import '../widgets/score_widgets.dart';
import '../widgets/template_picker.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    this.documentActions = ResumeDocumentActions.platform,
    super.key,
  });

  final ResumeDocumentActions documentActions;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey _builderKey = GlobalKey();
  final GlobalKey _templatesKey = GlobalKey();
  final GlobalKey _reviewKey = GlobalKey();
  final GlobalKey _pricingKey = GlobalKey();

  ResumeDraft _draft = ResumeDraft.sample();
  String _jobDescription = '';
  bool _isScanning = false;
  int _mobileNavIndex = 0;

  ScoreResult get _qualityScore => ScoreEngine.evaluateQuality(_draft);
  ScoreResult get _jobMatchScore =>
      ScoreEngine.evaluateJobMatch(_draft, _jobDescription);

  List<Widget> _scoreDetailsChildren() {
    final List<ScoreSuggestion> suggestions = <ScoreSuggestion>[
      ..._jobMatchScore.suggestions,
      ..._qualityScore.suggestions,
    ];
    return <Widget>[
      const TruthLockBanner(),
      const SizedBox(height: 14),
      ScoreDetailsCard(result: _qualityScore),
      const SizedBox(height: 14),
      ScoreDetailsCard(result: _jobMatchScore),
      const SizedBox(height: 14),
      TopFixesPanel(suggestions: suggestions),
    ];
  }

  Future<void> _scrollTo(GlobalKey key) async {
    final BuildContext? target = key.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      alignment: 0.06,
    );
  }

  Future<void> _importCurrentCv() async {
    final CvImportKind? kind = await showDialog<CvImportKind>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: AppColors.paper,
        title: const Text('Import an existing CV'),
        contentPadding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _ImportChoice(
              icon: Icons.picture_as_pdf_outlined,
              title: 'PDF, DOCX or image',
              subtitle: 'Select a CV for OCR and structured review.',
              onTap: () => Navigator.of(context).pop(CvImportKind.document),
            ),
            const SizedBox(height: 10),
            _ImportChoice(
              icon: Icons.code_rounded,
              title: 'LaTeX project',
              subtitle: 'Choose a .tex file or a .zip containing its assets.',
              onTap: () => Navigator.of(context).pop(CvImportKind.latex),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (kind == null || !mounted) return;

    final SelectedCvFile? selected = await DocumentService.pickCvFile(kind);
    if (selected == null || !mounted) return;
    setState(() => _isScanning = true);
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (!mounted) return;
    setState(() => _isScanning = false);
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: AppColors.paper,
        title: Text(
          selected.kind == CvImportKind.latex
              ? 'LaTeX project selected'
              : 'CV selected for review',
        ),
        content: Text(
          selected.kind == CvImportKind.latex
              ? '${selected.name} was selected. The production compiler will build it in an isolated sandbox and show the resulting PDF before anything is published.'
              : '${selected.name} was selected. In production, OCR and the review service will extract its content before showing the score breakdown.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              _scrollTo(_reviewKey);
            },
            child: const Text('See scoring method'),
          ),
        ],
      ),
    );
  }

  void _showScoreDetails() {
    final bool compact = MediaQuery.sizeOf(context).width < 720;
    if (compact) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (BuildContext context) => DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.48,
          maxChildSize: 0.94,
          builder: (BuildContext context, ScrollController controller) {
            return Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: ListView(
                controller: controller,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  ..._scoreDetailsChildren(),
                ],
              ),
            );
          },
        ),
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (BuildContext context) => Dialog(
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 820),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(14),
              ),
              child: SingleChildScrollView(
                child: Column(children: _scoreDetailsChildren()),
              ),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool compact = width < 760;

    return Scaffold(
      bottomNavigationBar: compact
          ? NavigationBar(
              backgroundColor: AppColors.paper,
              indicatorColor: AppColors.selected,
              selectedIndex: _mobileNavIndex,
              onDestinationSelected: (int index) {
                setState(() => _mobileNavIndex = index);
                switch (index) {
                  case 0:
                    _scrollTo(_builderKey);
                    break;
                  case 1:
                    _scrollTo(_reviewKey);
                    break;
                  case 2:
                    _scrollTo(_pricingKey);
                    break;
                }
              },
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.edit_document),
                  label: 'Build',
                ),
                NavigationDestination(
                  icon: Icon(Icons.analytics_outlined),
                  label: 'Review',
                ),
                NavigationDestination(
                  icon: Icon(Icons.cloud_outlined),
                  label: 'Cloud',
                ),
              ],
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: <Widget>[
              _Header(
                compact: compact,
                onTemplates: () => _scrollTo(_templatesKey),
                onReview: () => _scrollTo(_reviewKey),
                onPricing: () => _scrollTo(_pricingKey),
                onCreate: () => _scrollTo(_builderKey),
              ),
              _Hero(
                key: _builderKey,
                draft: _draft,
                qualityScore: _qualityScore,
                jobMatchScore: _jobMatchScore,
                jobDescription: _jobDescription,
                isScanning: _isScanning,
                onDraftChanged: (ResumeDraft value) {
                  setState(() => _draft = value);
                },
                onJobDescriptionChanged: (String value) {
                  setState(() => _jobDescription = value);
                },
                onCreate: () => _scrollTo(_builderKey),
                onScan: _importCurrentCv,
                onScoreDetails: _showScoreDetails,
                documentActions: widget.documentActions,
              ),
              const _TrustStrip(),
              _FeatureSection(key: _reviewKey),
              _ScoringSection(
                qualityScore: _qualityScore,
                jobMatchScore: _jobMatchScore,
                onScoreDetails: _showScoreDetails,
              ),
              _TemplatesSection(
                key: _templatesKey,
                selectedTemplateId: _draft.templateId,
                onTemplateSelected: (templateId) {
                  setState(
                      () => _draft = _draft.copyWith(templateId: templateId));
                  _scrollTo(_builderKey);
                },
              ),
              const _AdvancedToolsSection(),
              _PricingSection(key: _pricingKey),
              const _Footer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.compact,
    required this.onTemplates,
    required this.onReview,
    required this.onPricing,
    required this.onCreate,
  });

  final bool compact;
  final VoidCallback onTemplates;
  final VoidCallback onReview;
  final VoidCallback onPricing;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool useCompact = compact || constraints.maxWidth < 1000;
        return Container(
          height: useCompact ? 68 : 82,
          padding: EdgeInsets.symmetric(horizontal: useCompact ? 20 : 48),
          color: AppColors.canvas,
          child: Row(
            children: <Widget>[
              Flexible(
                child: SvgPicture.asset(
                  'assets/cvhere-header.svg',
                  height: useCompact ? 32 : 38,
                  semanticsLabel: 'CVHere',
                ),
              ),
              const Spacer(),
              if (!useCompact) ...<Widget>[
                _NavButton(label: 'Templates', onPressed: onTemplates),
                _NavButton(label: 'AI Review', onPressed: onReview),
                _NavButton(label: 'Open source', onPressed: onPricing),
                const SizedBox(width: 24),
                OutlinedButton(
                  onPressed: onCreate,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.cobalt,
                    side: const BorderSide(color: AppColors.cobalt),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                  ),
                  child: const Text('Start free'),
                ),
              ] else
                IconButton(
                  tooltip: 'Start building',
                  onPressed: onCreate,
                  icon: const Icon(Icons.edit_note_rounded),
                  color: AppColors.cobalt,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.ink,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      child: Text(label),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.draft,
    required this.qualityScore,
    required this.jobMatchScore,
    required this.jobDescription,
    required this.isScanning,
    required this.onDraftChanged,
    required this.onJobDescriptionChanged,
    required this.onCreate,
    required this.onScan,
    required this.onScoreDetails,
    required this.documentActions,
    super.key,
  });

  final ResumeDraft draft;
  final ScoreResult qualityScore;
  final ScoreResult jobMatchScore;
  final String jobDescription;
  final bool isScanning;
  final ValueChanged<ResumeDraft> onDraftChanged;
  final ValueChanged<String> onJobDescriptionChanged;
  final VoidCallback onCreate;
  final VoidCallback onScan;
  final VoidCallback onScoreDetails;
  final ResumeDocumentActions documentActions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool stacked = constraints.maxWidth < 1040;
        final EdgeInsets padding = EdgeInsets.fromLTRB(
          constraints.maxWidth < 760 ? 20 : 48,
          stacked ? 36 : 22,
          constraints.maxWidth < 760 ? 20 : 48,
          stacked ? 64 : 72,
        );

        final Widget copy = _HeroCopy(
          isScanning: isScanning,
          onCreate: onCreate,
          onScan: onScan,
        );
        final Widget builder = ResumeBuilderPanel(
          draft: draft,
          qualityScore: qualityScore,
          jobMatchScore: jobMatchScore,
          jobDescription: jobDescription,
          onDraftChanged: onDraftChanged,
          onJobDescriptionChanged: onJobDescriptionChanged,
          onScoreDetails: onScoreDetails,
          documentActions: documentActions,
        );

        return Container(
          color: AppColors.canvas,
          padding: padding,
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    copy,
                    const SizedBox(height: 44),
                    builder,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    SizedBox(width: 495, child: copy),
                    const SizedBox(width: 48),
                    Expanded(child: builder),
                  ],
                ),
        );
      },
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({
    required this.isScanning,
    required this.onCreate,
    required this.onScan,
  });

  final bool isScanning;
  final VoidCallback onCreate;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final bool compact = MediaQuery.sizeOf(context).width < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.selected,
            borderRadius: BorderRadius.circular(99),
          ),
          child: const Text(
            'BUILD • SCORE • SHARE',
            style: TextStyle(
              color: AppColors.cobalt,
              fontSize: 11,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Build a truthful,\njob-ready CV in\nunder 10 minutes',
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: compact ? 52 : 72,
              ),
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Text(
            'Turn your real experience into a credible CV, understand exactly what to improve, and tailor it to a real vacancy.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        const SizedBox(height: 36),
        Wrap(
          spacing: 16,
          runSpacing: 14,
          children: <Widget>[
            FilledButton(
              onPressed: onCreate,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.cobalt,
                foregroundColor: AppColors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: const Text('Build my CV free'),
            ),
            OutlinedButton.icon(
              onPressed: isScanning ? null : onScan,
              icon: isScanning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.document_scanner_outlined, size: 18),
              label: Text(isScanning ? 'Preparing…' : 'Upload PDF or LaTeX'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.cobalt,
                side: const BorderSide(color: AppColors.cobalt, width: 1.5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 19),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Row(
          children: <Widget>[
            Icon(Icons.lock_outline_rounded,
                color: AppColors.success, size: 16),
            SizedBox(width: 7),
            Flexible(
              child: Text(
                'Your CV stays private. You control when it is shared.',
                style: TextStyle(color: AppColors.slate, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ImportChoice extends StatelessWidget {
  const _ImportChoice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.canvas,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.selected,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, color: AppColors.cobalt),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.slate),
            ],
          ),
        ),
      ),
    );
  }
}

class ResumeBuilderPanel extends StatefulWidget {
  const ResumeBuilderPanel({
    required this.draft,
    required this.qualityScore,
    required this.jobMatchScore,
    required this.jobDescription,
    required this.onDraftChanged,
    required this.onJobDescriptionChanged,
    required this.onScoreDetails,
    required this.documentActions,
    super.key,
  });

  final ResumeDraft draft;
  final ScoreResult qualityScore;
  final ScoreResult jobMatchScore;
  final String jobDescription;
  final ValueChanged<ResumeDraft> onDraftChanged;
  final ValueChanged<String> onJobDescriptionChanged;
  final VoidCallback onScoreDetails;
  final ResumeDocumentActions documentActions;

  @override
  State<ResumeBuilderPanel> createState() => _ResumeBuilderPanelState();
}

class _ResumeBuilderPanelState extends State<ResumeBuilderPanel> {
  late final TextEditingController _usernameController;
  late final TextEditingController _nameController;
  late final TextEditingController _roleController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _locationController;
  late final TextEditingController _summaryController;
  late final TextEditingController _skillsController;
  late final TextEditingController _jobDescriptionController;
  late final TextEditingController _experienceRoleController;
  late final TextEditingController _experienceOrganizationController;
  late final TextEditingController _experienceDateController;
  late final TextEditingController _experienceLocationController;
  late final TextEditingController _experienceHighlightsController;
  late final TextEditingController _educationCredentialController;
  late final TextEditingController _educationInstitutionController;
  late final TextEditingController _educationDateController;
  final DocumentActionController _documentActionController =
      DocumentActionController();
  int _section = 0;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.draft.username);
    _nameController = TextEditingController(text: widget.draft.fullName);
    _roleController = TextEditingController(text: widget.draft.role);
    _emailController = TextEditingController(text: widget.draft.email);
    _phoneController = TextEditingController(text: widget.draft.phone);
    _locationController = TextEditingController(text: widget.draft.location);
    _summaryController = TextEditingController(text: widget.draft.summary);
    _skillsController =
        TextEditingController(text: widget.draft.skills.join(', '));
    _jobDescriptionController =
        TextEditingController(text: widget.jobDescription);
    final ResumeExperience? experience = widget.draft.experiences.isEmpty
        ? null
        : widget.draft.experiences.first;
    final ResumeEducation? education =
        widget.draft.education.isEmpty ? null : widget.draft.education.first;
    _experienceRoleController = TextEditingController(text: experience?.role);
    _experienceOrganizationController =
        TextEditingController(text: experience?.organization);
    _experienceDateController =
        TextEditingController(text: experience?.dateRange);
    _experienceLocationController =
        TextEditingController(text: experience?.location);
    _experienceHighlightsController =
        TextEditingController(text: experience?.highlights.join('\n'));
    _educationCredentialController =
        TextEditingController(text: education?.credential);
    _educationInstitutionController =
        TextEditingController(text: education?.institution);
    _educationDateController = TextEditingController(text: education?.date);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _nameController.dispose();
    _roleController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _summaryController.dispose();
    _skillsController.dispose();
    _jobDescriptionController.dispose();
    _experienceRoleController.dispose();
    _experienceOrganizationController.dispose();
    _experienceDateController.dispose();
    _experienceLocationController.dispose();
    _experienceHighlightsController.dispose();
    _educationCredentialController.dispose();
    _educationInstitutionController.dispose();
    _educationDateController.dispose();
    _documentActionController.dispose();
    super.dispose();
  }

  void _emitDraft() {
    final ResumeExperience experience = ResumeExperience(
      role: _experienceRoleController.text,
      organization: _experienceOrganizationController.text,
      dateRange: _experienceDateController.text,
      location: _experienceLocationController.text,
      highlights: _experienceHighlightsController.text
          .split('\n')
          .map((String value) => value.trim())
          .where((String value) => value.isNotEmpty)
          .toList(),
    );
    final ResumeEducation education = ResumeEducation(
      credential: _educationCredentialController.text,
      institution: _educationInstitutionController.text,
      date: _educationDateController.text,
    );
    widget.onDraftChanged(
      widget.draft.copyWith(
        username: UsernamePolicy.normalize(_usernameController.text),
        fullName: _nameController.text,
        role: _roleController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        location: _locationController.text,
        summary: _summaryController.text,
        skills: _skillsController.text
            .split(',')
            .map((String value) => value.trim())
            .where((String value) => value.isNotEmpty)
            .toList(),
        experiences: experience.isEmpty
            ? const <ResumeExperience>[]
            : <ResumeExperience>[experience],
        education: education.isEmpty
            ? const <ResumeEducation>[]
            : <ResumeEducation>[education],
      ),
    );
  }

  Future<void> _runDocumentAction({
    required String label,
    required Future<DocumentActionResult> Function() action,
  }) async {
    final bool started = await _documentActionController.run(
      label: label,
      action: action,
    );
    if (!started || !mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(_documentActionController.state.message)),
    );
  }

  Future<void> _showPreview() async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => Dialog(
        insetPadding: const EdgeInsets.all(18),
        backgroundColor: const Color(0xFFF2EFE8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 860),
          child: Column(
            children: <Widget>[
              Expanded(
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: ResumePreview(draft: widget.draft),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: IconButton.filledTonal(
                        tooltip: 'Close preview',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              AnimatedBuilder(
                animation: _documentActionController,
                builder: (BuildContext context, Widget? child) {
                  final DocumentActionState actionState =
                      _documentActionController.state;
                  return Container(
                    color: AppColors.paper,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              OutlinedButton.icon(
                                onPressed: actionState.isRunning
                                    ? null
                                    : () => _runDocumentAction(
                                          label: 'Download',
                                          action: () =>
                                              widget.documentActions.download(
                                            widget.draft,
                                          ),
                                        ),
                                icon: const Icon(
                                  Icons.download_outlined,
                                  size: 17,
                                ),
                                label: const Text('Download'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: actionState.isRunning
                                    ? null
                                    : () => _runDocumentAction(
                                          label: 'Print',
                                          action: () =>
                                              widget.documentActions.print(
                                            widget.draft,
                                          ),
                                        ),
                                icon: const Icon(
                                  Icons.print_outlined,
                                  size: 17,
                                ),
                                label: const Text('Print'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: actionState.isRunning
                                    ? null
                                    : () => _runDocumentAction(
                                          label: 'Share',
                                          action: () =>
                                              widget.documentActions.share(
                                            widget.draft,
                                          ),
                                        ),
                                icon: const Icon(
                                  Icons.share_outlined,
                                  size: 17,
                                ),
                                label: const Text('Share to apps'),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: actionState.isRunning
                                    ? null
                                    : _showPublicLinkInfo,
                                icon: const Icon(
                                  Icons.link_rounded,
                                  size: 17,
                                ),
                                label: const Text('Share link'),
                              ),
                            ],
                          ),
                        ),
                        if (actionState.phase !=
                            DocumentActionPhase.idle) ...<Widget>[
                          const SizedBox(height: 8),
                          _DocumentActionFeedback(state: actionState),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPublicLinkInfo() async {
    final String url = UsernamePolicy.publicUrl(widget.draft.username);
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: AppColors.paper,
        title: const Text('Publish before sharing'),
        content: Text(
          '$url will be the public link after the username is claimed and this CV is explicitly published. The prototype will not share an inactive link.',
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool narrow = constraints.maxWidth < 700;
        return Container(
          height: narrow ? 1060 : 730,
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x140F1B2D),
                blurRadius: 45,
                offset: Offset(0, 18),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: <Widget>[
              AnimatedBuilder(
                animation: _documentActionController,
                builder: (BuildContext context, Widget? child) {
                  final bool isExporting =
                      _documentActionController.state.isRunning;
                  return _BuilderToolbar(
                    onPreview: _showPreview,
                    isExporting: isExporting,
                    onExport: isExporting
                        ? null
                        : () => _runDocumentAction(
                              label: 'Download',
                              action: () => widget.documentActions.download(
                                widget.draft,
                              ),
                            ),
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: narrow
                    ? Column(
                        children: <Widget>[
                          SizedBox(
                            height: 400,
                            child: _EditorPanel(
                              section: _section,
                              onSectionChanged: (int value) {
                                setState(() => _section = value);
                              },
                              usernameController: _usernameController,
                              nameController: _nameController,
                              roleController: _roleController,
                              emailController: _emailController,
                              phoneController: _phoneController,
                              locationController: _locationController,
                              summaryController: _summaryController,
                              skillsController: _skillsController,
                              jobDescriptionController:
                                  _jobDescriptionController,
                              onJobDescriptionChanged:
                                  widget.onJobDescriptionChanged,
                              experienceRoleController:
                                  _experienceRoleController,
                              experienceOrganizationController:
                                  _experienceOrganizationController,
                              experienceDateController:
                                  _experienceDateController,
                              experienceLocationController:
                                  _experienceLocationController,
                              experienceHighlightsController:
                                  _experienceHighlightsController,
                              educationCredentialController:
                                  _educationCredentialController,
                              educationInstitutionController:
                                  _educationInstitutionController,
                              educationDateController: _educationDateController,
                              onChanged: _emitDraft,
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          Expanded(
                            child: _PreviewWithScore(
                              draft: widget.draft,
                              qualityScore: widget.qualityScore,
                              jobMatchScore: widget.jobMatchScore,
                              onScoreDetails: widget.onScoreDetails,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: <Widget>[
                          SizedBox(
                            width: 250,
                            child: _EditorPanel(
                              section: _section,
                              onSectionChanged: (int value) {
                                setState(() => _section = value);
                              },
                              usernameController: _usernameController,
                              nameController: _nameController,
                              roleController: _roleController,
                              emailController: _emailController,
                              phoneController: _phoneController,
                              locationController: _locationController,
                              summaryController: _summaryController,
                              skillsController: _skillsController,
                              jobDescriptionController:
                                  _jobDescriptionController,
                              onJobDescriptionChanged:
                                  widget.onJobDescriptionChanged,
                              experienceRoleController:
                                  _experienceRoleController,
                              experienceOrganizationController:
                                  _experienceOrganizationController,
                              experienceDateController:
                                  _experienceDateController,
                              experienceLocationController:
                                  _experienceLocationController,
                              experienceHighlightsController:
                                  _experienceHighlightsController,
                              educationCredentialController:
                                  _educationCredentialController,
                              educationInstitutionController:
                                  _educationInstitutionController,
                              educationDateController: _educationDateController,
                              onChanged: _emitDraft,
                            ),
                          ),
                          const VerticalDivider(
                            width: 1,
                            color: AppColors.border,
                          ),
                          Expanded(
                            child: _PreviewWithScore(
                              draft: widget.draft,
                              qualityScore: widget.qualityScore,
                              jobMatchScore: widget.jobMatchScore,
                              onScoreDetails: widget.onScoreDetails,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BuilderToolbar extends StatelessWidget {
  const _BuilderToolbar({
    required this.onPreview,
    required this.onExport,
    required this.isExporting,
  });

  final VoidCallback onPreview;
  final VoidCallback? onExport;
  final bool isExporting;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool iconOnly = constraints.maxWidth < 420;
        return Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  iconOnly ? 'Local draft' : 'Draft active on this device',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 11,
                  ),
                ),
              ),
              if (iconOnly)
                IconButton.outlined(
                  tooltip: 'Preview PDF',
                  onPressed: onPreview,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                )
              else
                OutlinedButton.icon(
                  onPressed: onPreview,
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('Preview'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              if (iconOnly)
                IconButton.filled(
                  tooltip: isExporting ? 'Preparing PDF' : 'Download PDF',
                  onPressed: onExport,
                  icon: isExporting
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Icon(Icons.download_outlined, size: 18),
                )
              else
                FilledButton.icon(
                  onPressed: onExport,
                  icon: isExporting
                      ? const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Icon(Icons.download_outlined, size: 16),
                  label: Text(isExporting ? 'Preparing' : 'Download'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.cobalt,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DocumentActionFeedback extends StatelessWidget {
  const _DocumentActionFeedback({required this.state});

  final DocumentActionState state;

  @override
  Widget build(BuildContext context) {
    final bool failed = state.phase == DocumentActionPhase.failed;
    final bool unsupported = state.phase == DocumentActionPhase.unsupported;
    final Color background =
        failed || unsupported ? const Color(0xFFFFF7E7) : AppColors.selected;
    final Color foreground =
        failed || unsupported ? AppColors.ink : AppColors.cobalt;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: <Widget>[
              if (state.isRunning)
                SizedBox(
                  height: 14,
                  width: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                )
              else
                Icon(
                  state.phase == DocumentActionPhase.completed
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  color: foreground,
                  size: 16,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.message,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorPanel extends StatelessWidget {
  const _EditorPanel({
    required this.section,
    required this.onSectionChanged,
    required this.usernameController,
    required this.nameController,
    required this.roleController,
    required this.emailController,
    required this.phoneController,
    required this.locationController,
    required this.summaryController,
    required this.skillsController,
    required this.jobDescriptionController,
    required this.onJobDescriptionChanged,
    required this.experienceRoleController,
    required this.experienceOrganizationController,
    required this.experienceDateController,
    required this.experienceLocationController,
    required this.experienceHighlightsController,
    required this.educationCredentialController,
    required this.educationInstitutionController,
    required this.educationDateController,
    required this.onChanged,
  });

  final int section;
  final ValueChanged<int> onSectionChanged;
  final TextEditingController usernameController;
  final TextEditingController nameController;
  final TextEditingController roleController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController locationController;
  final TextEditingController summaryController;
  final TextEditingController skillsController;
  final TextEditingController jobDescriptionController;
  final ValueChanged<String> onJobDescriptionChanged;
  final TextEditingController experienceRoleController;
  final TextEditingController experienceOrganizationController;
  final TextEditingController experienceDateController;
  final TextEditingController experienceLocationController;
  final TextEditingController experienceHighlightsController;
  final TextEditingController educationCredentialController;
  final TextEditingController educationInstitutionController;
  final TextEditingController educationDateController;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    late final Widget editorContent;
    switch (section) {
      case 0:
        editorContent = _ProfileFields(
          usernameController: usernameController,
          nameController: nameController,
          roleController: roleController,
          emailController: emailController,
          phoneController: phoneController,
          locationController: locationController,
          summaryController: summaryController,
          onChanged: onChanged,
        );
        break;
      case 1:
        editorContent = _ExperienceFields(
          roleController: experienceRoleController,
          organizationController: experienceOrganizationController,
          dateController: experienceDateController,
          locationController: experienceLocationController,
          highlightsController: experienceHighlightsController,
          onChanged: onChanged,
        );
        break;
      case 2:
        editorContent = _EducationFields(
          credentialController: educationCredentialController,
          institutionController: educationInstitutionController,
          dateController: educationDateController,
          onChanged: onChanged,
        );
        break;
      case 3:
        editorContent = _SkillsFields(
          controller: skillsController,
          onChanged: onChanged,
        );
        break;
      default:
        editorContent = _JobTargetFields(
          controller: jobDescriptionController,
          onChanged: onJobDescriptionChanged,
        );
    }

    return Container(
      color: const Color(0xFFFBFAF6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 7),
              children: <Widget>[
                _SectionChip(
                  label: 'Profile',
                  icon: Icons.person_outline,
                  selected: section == 0,
                  onTap: () => onSectionChanged(0),
                ),
                _SectionChip(
                  label: 'Experience',
                  icon: Icons.work_outline,
                  selected: section == 1,
                  onTap: () => onSectionChanged(1),
                ),
                _SectionChip(
                  label: 'Education',
                  icon: Icons.school_outlined,
                  selected: section == 2,
                  onTap: () => onSectionChanged(2),
                ),
                _SectionChip(
                  label: 'Skills',
                  icon: Icons.apps_outlined,
                  selected: section == 3,
                  onTap: () => onSectionChanged(3),
                ),
                _SectionChip(
                  label: 'Target job',
                  icon: Icons.track_changes_outlined,
                  selected: section == 4,
                  onTap: () => onSectionChanged(4),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: editorContent,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionChip extends StatelessWidget {
  const _SectionChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.selected : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
            border: selected
                ? const Border(
                    left: BorderSide(color: AppColors.cobalt, width: 3),
                  )
                : null,
          ),
          child: Row(
            children: <Widget>[
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.cobalt : AppColors.ink,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.cobalt : AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileFields extends StatelessWidget {
  const _ProfileFields({
    required this.usernameController,
    required this.nameController,
    required this.roleController,
    required this.emailController,
    required this.phoneController,
    required this.locationController,
    required this.summaryController,
    required this.onChanged,
  });

  final TextEditingController usernameController;
  final TextEditingController nameController;
  final TextEditingController roleController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController locationController;
  final TextEditingController summaryController;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final String? usernameError =
        UsernamePolicy.validationMessage(usernameController.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Profile details',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: usernameController,
          maxLength: UsernamePolicy.maximumLength,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.none,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: 'Public username',
            suffixText: '.cvhere.me',
            errorText: usernameError,
            helperText: usernameError == null
                ? '${UsernamePolicy.publicUrl(usernameController.text)} · availability checked when claimed'
                : 'Letters, numbers and single hyphens; 3–30 characters',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: nameController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: roleController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Target role'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Phone'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: locationController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Location'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: summaryController,
          minLines: 3,
          maxLines: 5,
          maxLength: 260,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(
            labelText: 'Professional summary',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}

class _ExperienceFields extends StatelessWidget {
  const _ExperienceFields({
    required this.roleController,
    required this.organizationController,
    required this.dateController,
    required this.locationController,
    required this.highlightsController,
    required this.onChanged,
  });

  final TextEditingController roleController;
  final TextEditingController organizationController;
  final TextEditingController dateController;
  final TextEditingController locationController;
  final TextEditingController highlightsController;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Experience or project',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'An internship, volunteer role, course project or freelance job can count. Keep only details you can explain.',
          style: TextStyle(color: AppColors.slate, fontSize: 11, height: 1.4),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: roleController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Role or project'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: organizationController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Organization'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: dateController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Dates'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: locationController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Location'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: highlightsController,
          minLines: 4,
          maxLines: 7,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(
            labelText: 'Verified highlights · one per line',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}

class _EducationFields extends StatelessWidget {
  const _EducationFields({
    required this.credentialController,
    required this.institutionController,
    required this.dateController,
    required this.onChanged,
  });

  final TextEditingController credentialController;
  final TextEditingController institutionController;
  final TextEditingController dateController;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Education',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: credentialController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Degree or credential'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: institutionController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Institution'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: dateController,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(labelText: 'Graduation date'),
        ),
      ],
    );
  }
}

class _SkillsFields extends StatelessWidget {
  const _SkillsFields({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Role-relevant skills',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Separate skills with commas. The CV Quality bar responds immediately.',
          style: TextStyle(color: AppColors.slate, fontSize: 11, height: 1.4),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          minLines: 4,
          maxLines: 7,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(
            hintText: 'Figma, user research, prototyping…',
          ),
        ),
      ],
    );
  }
}

class _JobTargetFields extends StatelessWidget {
  const _JobTargetFields({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Target job description',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Paste one real vacancy. CVHere keeps Job Match separate from CV Quality and only recommends claims you can prove.',
          style: TextStyle(color: AppColors.slate, fontSize: 11, height: 1.4),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          minLines: 8,
          maxLines: 12,
          onChanged: onChanged,
          decoration: const InputDecoration(
            hintText:
                'Paste responsibilities, must-have skills and qualifications…',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        const TruthLockBanner(),
      ],
    );
  }
}

class _PreviewWithScore extends StatelessWidget {
  const _PreviewWithScore({
    required this.draft,
    required this.qualityScore,
    required this.jobMatchScore,
    required this.onScoreDetails,
  });

  final ResumeDraft draft;
  final ScoreResult qualityScore;
  final ScoreResult jobMatchScore;
  final VoidCallback onScoreDetails;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: DualScoreBars(
                quality: qualityScore,
                jobMatch: jobMatchScore,
                onDetails: onScoreDetails,
                compact: constraints.maxWidth < 520,
              ),
            ),
            Expanded(child: ResumePreview(draft: draft)),
          ],
        );
      },
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.ink,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: const Wrap(
        alignment: WrapAlignment.center,
        spacing: 42,
        runSpacing: 12,
        children: <Widget>[
          _TrustItem(
              icon: Icons.visibility_off_outlined, label: 'Private by default'),
          _TrustItem(
              icon: Icons.language_rounded,
              label: 'Bangladesh + global formats'),
          _TrustItem(
              icon: Icons.fact_check_outlined, label: 'No invented experience'),
          _TrustItem(icon: Icons.devices_outlined, label: 'Mobile app + web'),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width - 48,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: const Color(0xFF9DB8FF), size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureSection extends StatelessWidget {
  const _FeatureSection({super.key});

  @override
  Widget build(BuildContext context) {
    return _SectionShell(
      eyebrow: 'A FOCUSED FIRST RELEASE',
      title: 'A credible CV, not a pile of AI text.',
      subtitle:
          'The research points to three useful edges: honest scoring, explicit approval of every new claim, and one structured record for Bangladesh and global applications.',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final int columns = constraints.maxWidth >= 900 ? 3 : 1;
          const List<Widget> cards = <Widget>[
            _FeatureCard(
              number: '01',
              icon: Icons.stacked_bar_chart_outlined,
              title: 'Two honest scores',
              body:
                  'CV Quality measures the document itself. Job Match appears only when you paste a real vacancy.',
            ),
            _FeatureCard(
              number: '02',
              icon: Icons.verified_user_outlined,
              title: 'Truth Lock',
              body:
                  'Numbers, skills and achievements remain pending until you confirm the evidence. Nothing is silently invented.',
            ),
            _FeatureCard(
              number: '03',
              icon: Icons.hub_outlined,
              title: 'Local-to-global record',
              body:
                  'Keep one structured career record, then export a Bangladesh-ready CV, global PDF and private profile link.',
            ),
          ];
          if (columns == 1) {
            return Column(
              children: cards
                  .map(
                    (Widget card) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: card,
                    ),
                  )
                  .toList(),
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: cards
                .map(
                  (Widget card) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: card,
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.number,
    required this.icon,
    required this.title,
    required this.body,
  });

  final String number;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 225),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.selected,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, color: AppColors.cobalt),
              ),
              const Spacer(),
              Text(
                number,
                style: const TextStyle(
                  color: AppColors.border,
                  fontFamily: 'Georgia',
                  fontSize: 30,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Text(body, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _ScoringSection extends StatelessWidget {
  const _ScoringSection({
    required this.qualityScore,
    required this.jobMatchScore,
    required this.onScoreDetails,
  });

  final ScoreResult qualityScore;
  final ScoreResult jobMatchScore;
  final VoidCallback onScoreDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.ink,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 82),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool stacked = constraints.maxWidth < 830;
              final Widget copy = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'TRANSPARENT, EVIDENCE-AWARE REVIEW',
                    style: TextStyle(
                      color: Color(0xFF9DB8FF),
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Two scores. Three useful fixes.',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          color: AppColors.white,
                        ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'CV Quality measures document strength. Job Match measures evidence against one vacancy. Every recommendation shows its reason, weight and estimated gain.',
                    style: TextStyle(
                      color: Color(0xFFB9C2D0),
                      fontSize: 17,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _CheckLine('Weighted criteria visible to the user'),
                  const _CheckLine('Bangla/English Proof Interview planned'),
                  const _CheckLine('Version review before any AI update'),
                ],
              );

              final List<ScoreSuggestion> suggestions = <ScoreSuggestion>[
                ...jobMatchScore.suggestions,
                ...qualityScore.suggestions,
              ];
              final Widget card = Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: <Widget>[
                    DualScoreBars(
                      quality: qualityScore,
                      jobMatch: jobMatchScore,
                      onDetails: onScoreDetails,
                      compact: true,
                    ),
                    const SizedBox(height: 12),
                    const TruthLockBanner(),
                    const SizedBox(height: 12),
                    TopFixesPanel(suggestions: suggestions),
                  ],
                ),
              );
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    copy,
                    const SizedBox(height: 38),
                    card,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(child: copy),
                  const SizedBox(width: 72),
                  SizedBox(width: 455, child: card),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  const _CheckLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: <Widget>[
          const Icon(Icons.check_circle, color: Color(0xFF9DB8FF), size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplatesSection extends StatelessWidget {
  const _TemplatesSection({
    required this.selectedTemplateId,
    required this.onTemplateSelected,
    super.key,
  });

  final ResumeTemplateId selectedTemplateId;
  final ValueChanged<ResumeTemplateId> onTemplateSelected;

  @override
  Widget build(BuildContext context) {
    return _SectionShell(
      eyebrow: 'START SMALL, DESIGN WELL',
      title: 'Three templates for the first launch.',
      subtitle:
          'Each template uses the same structured CV data, hides empty sections automatically and exports cleanly to PDF.',
      child: TemplatePicker(
        templates: TemplateCatalog.launchTemplates,
        selectedId: selectedTemplateId,
        onSelected: onTemplateSelected,
      ),
    );
  }
}

class _AdvancedToolsSection extends StatelessWidget {
  const _AdvancedToolsSection();

  @override
  Widget build(BuildContext context) {
    const List<Widget> cards = <Widget>[
      _RoadmapCard(
        icon: Icons.question_answer_outlined,
        phase: 'PHASE 2 · PLUS',
        title: 'Proof Interview',
        summary: 'Optional Q&A in Bangla or English.',
        detail:
            'Ask short evidence questions about projects, responsibilities and results. Confirmed answers can become CV suggestions; unconfirmed claims never enter the document.',
      ),
      _RoadmapCard(
        icon: Icons.workspaces_outline,
        phase: 'PHASE 2 · PRO',
        title: 'Application Pack',
        summary: 'Tailored CV, cover letter and interview notes.',
        detail:
            'Build one coherent application from the same verified career record, with a version diff before each tailored change.',
      ),
      _RoadmapCard(
        icon: Icons.data_object_rounded,
        phase: 'PHASE 3 · PRO',
        title: 'Structured + LaTeX editor',
        summary: 'Power-user source view without exposing newcomers to it.',
        detail:
            'Start with safe supported templates and a structured editor. Add a sandboxed LaTeX source mode later, with package limits and server-side compilation.',
      ),
      _RoadmapCard(
        icon: Icons.hub_outlined,
        phase: 'PHASE 3 · PRO',
        title: 'MCP connection',
        summary: 'Let approved AI tools inspect and propose updates.',
        detail:
            'Expose read, diagnose and propose-update tools. Every write creates a reversible version and still requires the owner to approve the diff.',
      ),
    ];
    return _SectionShell(
      eyebrow: 'POWER WHEN YOU ASK FOR IT',
      title: 'Advanced tools stay out of the first-run flow.',
      subtitle:
          'The launch experience remains Build → Review → Export. Premium workflows are progressive, optional and clearly marked as planned until their secure backends exist.',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth < 850) {
            return Column(
              children: <Widget>[
                for (Widget card in cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: card,
                  ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  children: <Widget>[
                    cards[0],
                    const SizedBox(height: 12),
                    cards[2],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: <Widget>[
                    cards[1],
                    const SizedBox(height: 12),
                    cards[3],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoadmapCard extends StatelessWidget {
  const _RoadmapCard({
    required this.icon,
    required this.phase,
    required this.title,
    required this.summary,
    required this.detail,
  });

  final IconData icon;
  final String phase;
  final String title;
  final String summary;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: ExpansionTile(
        leading: Icon(icon, color: AppColors.cobalt),
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        title: Text(title, style: Theme.of(context).textTheme.titleLarge),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                phase,
                style: const TextStyle(
                  color: AppColors.cobalt,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(summary),
            ],
          ),
        ),
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              detail,
              style: const TextStyle(
                color: AppColors.slate,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PricingSection extends StatelessWidget {
  const _PricingSection({super.key});

  @override
  Widget build(BuildContext context) {
    return _SectionShell(
      eyebrow: 'LAUNCH PLANS · PRICES COMING LATER',
      title: 'Start free. Upgrade only when the review costs us money.',
      subtitle:
          'The local builder and transparent score work without a paywall. Free accounts and limited AI scanning are coming next. Paid plans will fund frontier-model usage and, later, a verified professional reviewer—not basic PDF export.',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final int columns;
          if (constraints.maxWidth >= 1080) {
            columns = 4;
          } else if (constraints.maxWidth >= 650) {
            columns = 2;
          } else {
            columns = 1;
          }
          const double spacing = 14;
          final double cardWidth =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          const List<Widget> cards = <Widget>[
            _PriceCard(
              name: 'Free',
              price: 'Free',
              cadence: 'core plan',
              features: <String>[
                'Local transparent CV scan available now',
                'Builder, CV Quality and Job Match',
                'PDF download, print and sharing',
                'Account, history + limited AI scans coming next',
              ],
            ),
            _PriceCard(
              name: 'Pro',
              price: 'Pro',
              cadence: 'upcoming',
              highlighted: true,
              features: <String>[
                'Frontier-model CV scan credits',
                'Versioned role and market rubric context',
                'Deeper job-match evidence and ranked fixes',
                'Truth Lock preview before any changes',
              ],
            ),
            _PriceCard(
              name: 'Silver',
              price: 'Silver',
              cadence: 'upcoming',
              features: <String>[
                'More frontier-model scan credits',
                'Cross-device history and restore',
                'Multiple job-targeted CV versions',
                'Application Pack and priority processing',
              ],
            ),
            _PriceCard(
              name: 'Gold',
              price: 'Gold',
              cadence: 'later',
              features: <String>[
                'Everything in Silver',
                'Verified professional CV review',
                'Reviewer honorarium included',
                'No interview or employment guarantee',
              ],
            ),
          ];
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: cards
                .map((Widget card) => SizedBox(width: cardWidth, child: card))
                .toList(),
          );
        },
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({
    required this.name,
    required this.price,
    required this.cadence,
    required this.features,
    this.highlighted = false,
  });

  final String name;
  final String price;
  final String cadence;
  final List<String> features;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.ink : AppColors.paper,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: highlighted ? AppColors.ink : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            name,
            style: TextStyle(
              color: highlighted ? AppColors.white : AppColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    price,
                    style: TextStyle(
                      color: highlighted ? AppColors.white : AppColors.ink,
                      fontFamily: 'Georgia',
                      fontSize: 42,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  cadence,
                  style: TextStyle(
                    color:
                        highlighted ? const Color(0xFFB9C2D0) : AppColors.slate,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          for (final String feature in features)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.check_rounded,
                    color: highlighted
                        ? const Color(0xFF9DB8FF)
                        : AppColors.success,
                    size: 18,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      feature,
                      style: TextStyle(
                        color: highlighted
                            ? const Color(0xFFE6EAF0)
                            : AppColors.slate,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: highlighted
                ? FilledButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Pro scanning is coming after account, quota and model-safety checks are connected.',
                          ),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.cobalt,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Pro is coming'),
                  )
                : OutlinedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            name == 'Free'
                                ? 'The free local builder is ready above. Account-based scans are coming next.'
                                : '$name is on the roadmap; pricing will follow measured provider and reviewer costs.',
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.cobalt,
                      side: const BorderSide(color: AppColors.cobalt),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(name == 'Free' ? 'Start free' : 'Coming later'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SectionShell extends StatelessWidget {
  const _SectionShell({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.canvas,
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 760 ? 20 : 48,
        vertical: 86,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                eyebrow,
                style: const TextStyle(
                  color: AppColors.cobalt,
                  fontSize: 12,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 15),
              Text(title, style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Text(subtitle,
                    style: Theme.of(context).textTheme.bodyLarge),
              ),
              const SizedBox(height: 42),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.ink,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 34),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 28,
        runSpacing: 16,
        children: <Widget>[
          SvgPicture.asset(
            'assets/cvhere-logo-dark.svg',
            height: 42,
            semanticsLabel: 'CVHere',
          ),
          const Text(
            'Build honestly. Improve clearly. Share confidently.',
            style: TextStyle(color: Color(0xFFB9C2D0), fontSize: 12),
          ),
          const Text(
            'Privacy  •  Terms  •  Contact',
            style: TextStyle(color: Color(0xFFB9C2D0), fontSize: 12),
          ),
        ],
      ),
    );
  }
}
