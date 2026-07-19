import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../hosting/cvhere_controller.dart';
import '../hosting/host_models.dart';
import '../services/pdf_scanning/pdf_scan_models.dart';
import '../services/username_policy.dart';
import '../widgets/blue_scan_overlay.dart';
import '../widgets/brand_shell.dart';
import '../widgets/cvhere_scope.dart';
import '../widgets/pdf_document_surface.dart';

class HostPage extends StatefulWidget {
  const HostPage({
    this.initialKind = HostedDocumentKind.cv,
    super.key,
  });

  final HostedDocumentKind initialKind;

  @override
  State<HostPage> createState() => _HostPageState();
}

class _HostPageState extends State<HostPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  bool _ownerConfirmedUncertain = false;
  bool? _usernameAvailable;
  bool _checkingUsername = false;
  Timer? _usernameDebounce;
  int _availabilityGeneration = 0;
  bool _initialKindApplied = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = CvHereScope.controllerOf(context);
    if (!_initialKindApplied) {
      _initialKindApplied = true;
      controller.selectDocumentKind(widget.initialKind, notify: false);
    }
    final HostedCvRecord? cv = controller.ownerProfile;
    if (_displayNameController.text.isEmpty) {
      _displayNameController.text =
          cv?.displayName ?? controller.account?.displayName ?? '';
    }
    if (_usernameController.text.isEmpty && cv?.username.isNotEmpty == true) {
      _usernameController.text = cv!.username;
    }
    if (_titleController.text.isEmpty && cv?.professionalTitle != null) {
      _titleController.text = cv!.professionalTitle!;
    }
  }

  @override
  void dispose() {
    _usernameDebounce?.cancel();
    _usernameController.dispose();
    _displayNameController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = CvHereScope.controllerOf(context);
    final AccountIdentity? account = controller.account;
    final HostedCvRecord? profile = controller.ownerProfile;
    final HostedDocumentKind kind = controller.selectedDocumentKind;
    final HostedCvRecord? savedDocument = controller.ownerDocument(kind);
    final HostedCvRecord? cv =
        savedDocument ?? (profile == null ? null : _emptySlot(profile, kind));

    if (controller.initializing) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!controller.onlineServicesAvailable) {
      return _HostGate(
        icon: Icons.cloud_off_outlined,
        title: 'Online hosting is not configured',
        body: 'Add SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY at build time. '
            'The guest recruiter demo still works without them.',
        primaryLabel: 'View guest demo',
        onPrimary: () => context.go('/u/demo'),
        secondaryLabel: 'Back home',
        onSecondary: () => context.go('/'),
      );
    }
    if (account == null) {
      return _HostGate(
        icon: Icons.lock_outline,
        title: 'Log in before you host',
        body:
            'An account protects your username, private PDF and publish controls.',
        primaryLabel: 'Create account',
        onPrimary: () => context.go('/signup'),
        secondaryLabel: 'Login',
        onSecondary: () => context.go('/login'),
      );
    }
    if (!account.emailVerified) {
      return _HostGate(
        icon: Icons.mark_email_unread_outlined,
        title: 'Verify your email',
        body: 'Open the verification message from CVHere, then log in again to '
            'claim your username.',
        primaryLabel: 'Go to login',
        onPrimary: () => context.go('/login'),
        secondaryLabel: 'Back home',
        onSecondary: () => context.go('/'),
      );
    }

    final bool hasProfile = profile?.username.isNotEmpty == true;
    final PdfUploadCandidate? candidate = controller.uploadCandidate;
    final PublicCvRecord? preview =
        candidate == null && cv?.hasPdf == true ? cv!.asOwnerPreview() : null;
    return Scaffold(
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true),
          Expanded(
            child: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: PageWidth(
                    padding: const EdgeInsets.fromLTRB(24, 38, 24, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    hasProfile
                                        ? 'Host your ${kind.label}'
                                        : 'Claim your CVHere link',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    hasProfile
                                        ? kind.isTemporary
                                            ? 'Publish a job-specific résumé for 30 days. You can unpublish it sooner.'
                                            : 'Publish your long-term CV until you choose to unpublish it.'
                                        : 'Your username becomes '
                                            'cvhere.me/${kind.routeSegment}/username.',
                                  ),
                                ],
                              ),
                            ),
                            if (hasProfile)
                              OutlinedButton(
                                onPressed: () => context.go('/profile'),
                                child: const Text('Owner dashboard'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const ControllerMessage(),
                      ],
                    ),
                  ),
                ),
                if (!hasProfile)
                  SliverToBoxAdapter(
                    child: PageWidth(
                      maxWidth: 760,
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 70),
                      child: _buildClaimPanel(controller),
                    ),
                  )
                else
                  SliverToBoxAdapter(
                    child: PageWidth(
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 68),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _DocumentKindSelector(
                            selected: kind,
                            onChanged: (HostedDocumentKind value) {
                              setState(
                                () => _ownerConfirmedUncertain = false,
                              );
                              controller.selectDocumentKind(value);
                            },
                          ),
                          const SizedBox(height: 22),
                          LayoutBuilder(
                            builder: (
                              BuildContext context,
                              BoxConstraints constraints,
                            ) {
                              final bool narrow = constraints.maxWidth < 850;
                              final Widget controls =
                                  _buildUploadControls(controller, cv!);
                              final Widget document = _buildDocumentArea(
                                controller,
                                candidate,
                                preview,
                              );
                              return narrow
                                  ? Column(
                                      children: <Widget>[
                                        controls,
                                        const SizedBox(height: 24),
                                        document,
                                      ],
                                    )
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        SizedBox(
                                          width: 390,
                                          child: controls,
                                        ),
                                        const SizedBox(width: 28),
                                        Expanded(child: document),
                                      ],
                                    );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClaimPanel(CvHereController controller) {
    final String? validation =
        UsernamePolicy.validationMessage(_usernameController.text);
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            key: const Key('claim-display-name'),
            controller: _displayNameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Display name',
              hintText: 'Ayesha Rahman',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('claim-professional-title'),
            controller: _titleController,
            textInputAction: TextInputAction.next,
            maxLength: 160,
            decoration: const InputDecoration(
              labelText: 'Professional title (optional)',
              hintText: 'Software Engineer',
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            key: const Key('claim-username'),
            controller: _usernameController,
            onChanged: _onUsernameChanged,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _claim(controller),
            decoration: InputDecoration(
              labelText: 'Unique username',
              prefixText:
                  'cvhere.me/${controller.selectedDocumentKind.routeSegment}/',
              suffixIcon: _checkingUsername
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : _usernameAvailable == true
                      ? const Icon(Icons.check_circle, color: AppColors.success)
                      : _usernameAvailable == false
                          ? const Icon(Icons.cancel_outlined, color: Colors.red)
                          : null,
              helperText: validation ??
                  (_usernameAvailable == false
                      ? 'That link is already claimed.'
                      : _usernameAvailable == true
                          ? 'Available — the database will reserve it atomically.'
                          : '3–30 letters, numbers and hyphens.'),
              helperMaxLines: 2,
            ),
          ),
          if (_usernameAvailable == false) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: UsernamePolicy.suggestions(
                _usernameController.text,
                displayName: _displayNameController.text,
              )
                  .map(
                    (String suggestion) => ActionChip(
                      label: Text(suggestion),
                      onPressed: () {
                        _usernameController.text = suggestion;
                        _onUsernameChanged(suggestion);
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            key: const Key('claim-username-submit'),
            onPressed: validation == null &&
                    _usernameAvailable == true &&
                    !controller.busy
                ? () => _claim(controller)
                : null,
            child: controller.busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Claim this link'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Display names can repeat. Public usernames cannot. Availability '
            'checks are helpful, but the final claim is enforced by the database.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadControls(
    CvHereController controller,
    HostedCvRecord cv,
  ) {
    final PdfScanResult? result = controller.scanResult;
    final bool hasSavedPdf = cv.originalFilename.isNotEmpty;
    final HostedDocumentKind kind = cv.documentKind;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.paper,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                '1 · Choose the PDF',
                style: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                key: const Key('authenticated-upload-limits'),
                'PDF only · ${kind.maximumPdfBytes ~/ (1024 * 1024)} MB '
                'maximum · 10 pages · no password protection',
                style: const TextStyle(
                  color: AppColors.slate,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                key: const Key('select-pdf'),
                onPressed:
                    controller.scanning || controller.busy ? null : _pickPdf,
                icon: Icon(hasSavedPdf ? Icons.swap_horiz : Icons.upload_file),
                label:
                    Text(hasSavedPdf ? 'Choose replacement PDF' : 'Select PDF'),
              ),
              if (controller.uploadCandidate case final PdfUploadCandidate file)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    file.fileName,
                    key: const Key('selected-pdf-name'),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (result != null) ...<Widget>[
          const SizedBox(height: 16),
          Container(
            key: const Key('pdf-scan-result'),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: result.requiresManualReview
                  ? const Color(0xFFFFF4E5)
                  : result.requiresOwnerConfirmation
                      ? const Color(0xFFFFF8E7)
                      : const Color(0xFFEAF8F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: result.requiresManualReview
                    ? const Color(0xFFF3B15B)
                    : result.requiresOwnerConfirmation
                        ? const Color(0xFFE5C46B)
                        : const Color(0xFF9AD9C2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  switch (result.resumeDecision) {
                    ResumeLikenessDecision.likelyResume =>
                      'Résumé checks passed',
                    ResumeLikenessDecision.uncertain =>
                      'Please confirm this file',
                    ResumeLikenessDecision.unlikelyResume =>
                      'Manual review required',
                  },
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${result.pageCount} page${result.pageCount == 1 ? '' : 's'} · '
                  '${_formatBytes(result.fileSize)}',
                ),
                const SizedBox(height: 10),
                ...result.reasons.take(3).map(
                      (String reason) => Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text('• $reason'),
                      ),
                    ),
                if (result.safetyWarnings.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  ...result.safetyWarnings.map(
                    (String warning) => Text(
                      warning,
                      style: const TextStyle(color: AppColors.ink),
                    ),
                  ),
                ],
                if (result.requiresOwnerConfirmation)
                  CheckboxListTile(
                    key: const Key('confirm-uncertain-resume'),
                    contentPadding: EdgeInsets.zero,
                    value: _ownerConfirmedUncertain,
                    onChanged: (bool? value) => setState(
                      () => _ownerConfirmedUncertain = value ?? false,
                    ),
                    title: const Text(
                      'I confirm this is my résumé/CV.',
                      style: TextStyle(fontSize: 13),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (result.requiresManualReview)
            FilledButton.tonalIcon(
              key: const Key('request-manual-review'),
              onPressed: controller.busy ? null : _requestManualReview,
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Request manual review'),
            )
          else
            FilledButton.icon(
              key: const Key('upload-private-pdf'),
              onPressed: controller.busy ||
                      (result.requiresOwnerConfirmation &&
                          !_ownerConfirmedUncertain)
                  ? null
                  : _uploadPrivatePdf,
              icon: const Icon(Icons.lock_outline),
              label: const Text('Upload privately'),
            ),
        ],
        if (hasSavedPdf) ...<Widget>[
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.paper,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text(
                  '2 · Publish when ready',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  cv.isPublished
                      ? 'Live at cvhere.me/${kind.routeSegment}/${cv.username}'
                      : 'Private. Recruiters cannot resolve this link yet.',
                ),
                if (cv.isPublished &&
                    kind.isTemporary &&
                    cv.expiresAt != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    'Temporary link expires ${_date(cv.expiresAt!)}.',
                    key: const Key('resume-expiry'),
                    style: const TextStyle(
                      color: AppColors.slate,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: Key(
                    cv.isPublished
                        ? 'unpublish-${kind.storageValue}'
                        : 'publish-${kind.storageValue}',
                  ),
                  onPressed: controller.busy
                      ? null
                      : () async {
                          await controller.setPublished(
                            !cv.isPublished,
                            documentKind: kind,
                          );
                        },
                  style: cv.isPublished
                      ? FilledButton.styleFrom(
                          backgroundColor: AppColors.ink,
                        )
                      : null,
                  icon: Icon(
                    cv.isPublished
                        ? Icons.visibility_off_outlined
                        : Icons.public,
                  ),
                  label: Text(
                    cv.isPublished ? 'Unpublish' : 'Publish ${kind.label}',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => context.go('/profile'),
                  child: const Text('Open owner dashboard'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDocumentArea(
    CvHereController controller,
    PdfUploadCandidate? candidate,
    PublicCvRecord? preview,
  ) {
    return Container(
      height: MediaQuery.sizeOf(context).width < 600 ? 530 : 720,
      decoration: BoxDecoration(
        color: const Color(0xFFE7EAF0),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: candidate == null && preview == null
          ? const _EmptyPdfPreview()
          : Stack(
              children: <Widget>[
                Positioned.fill(
                  child: candidate != null
                      ? PdfDocumentSurface(
                          key: ObjectKey(candidate),
                          sourceName:
                              'candidate-${identityHashCode(candidate)}',
                          bytes: candidate.bytes,
                        )
                      : PdfDocumentSurface.fromPublicCv(
                          cv: preview!,
                          key: ValueKey<String>(
                            'owner-${preview.username}-${preview.updatedAt?.millisecondsSinceEpoch}',
                          ),
                        ),
                ),
                if (controller.scanning)
                  Positioned.fill(
                    child: BlueScanOverlay(
                      progress: controller.scanProgress ??
                          const PdfScanProgress(PdfScanStage.readingFile),
                      onCancel: controller.cancelScan,
                    ),
                  ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xE60D1C35),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      candidate != null
                          ? 'SELECTED FILE PREVIEW'
                          : 'OWNER PREVIEW',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  void _onUsernameChanged(String value) {
    _usernameDebounce?.cancel();
    final int generation = ++_availabilityGeneration;
    setState(() {
      _usernameAvailable = null;
      _checkingUsername = false;
    });
    if (!UsernamePolicy.isValid(value)) return;
    _usernameDebounce = Timer(const Duration(milliseconds: 420), () async {
      if (!mounted || generation != _availabilityGeneration) return;
      setState(() => _checkingUsername = true);
      try {
        final bool available = await CvHereScope.controllerOf(context)
            .isUsernameAvailable(UsernamePolicy.normalize(value));
        if (!mounted || generation != _availabilityGeneration) return;
        setState(() {
          _checkingUsername = false;
          _usernameAvailable = available;
        });
      } catch (_) {
        if (!mounted || generation != _availabilityGeneration) return;
        setState(() {
          _checkingUsername = false;
          _usernameAvailable = null;
        });
      }
    });
  }

  Future<void> _claim(CvHereController controller) async {
    final String username = UsernamePolicy.normalize(_usernameController.text);
    if (!UsernamePolicy.isValid(username) ||
        _displayNameController.text.trim().length < 2) {
      return;
    }
    await controller.claimUsername(
      username: username,
      displayName: _displayNameController.text,
      professionalTitle: _titleController.text,
    );
  }

  Future<void> _pickPdf() async {
    final FilePickerResult? selection = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['pdf'],
      allowMultiple: false,
      withData: true,
    );
    if (selection == null || !mounted) return;
    final PlatformFile file = selection.files.single;
    Uint8List? bytes = file.bytes;
    bytes ??= await file.xFile.readAsBytes();
    if (!mounted) return;
    setState(() => _ownerConfirmedUncertain = false);
    await CvHereScope.controllerOf(context).scanPdf(
      PdfUploadCandidate(
        fileName: file.name,
        bytes: bytes,
      ),
      documentKind: CvHereScope.controllerOf(context).selectedDocumentKind,
    );
  }

  Future<void> _uploadPrivatePdf() async {
    final controller = CvHereScope.controllerOf(context);
    final HostedCvRecord cv = controller.ownerProfile!;
    final HostedDocumentKind kind = controller.selectedDocumentKind;
    await controller.uploadValidatedPdf(
      username: cv.username,
      displayName: cv.displayName,
      professionalTitle: cv.professionalTitle,
      ownerConfirmedUncertain: _ownerConfirmedUncertain,
      documentKind: kind,
    );
  }

  Future<void> _requestManualReview() async {
    final controller = CvHereScope.controllerOf(context);
    final HostedCvRecord cv = controller.ownerProfile!;
    final HostedDocumentKind kind = controller.selectedDocumentKind;
    await controller.requestManualReview(
      username: cv.username,
      displayName: cv.displayName,
      professionalTitle: cv.professionalTitle,
      documentKind: kind,
    );
  }

  HostedCvRecord _emptySlot(
    HostedCvRecord profile,
    HostedDocumentKind kind,
  ) {
    return HostedCvRecord(
      ownerId: profile.ownerId,
      username: profile.username,
      displayName: profile.displayName,
      professionalTitle: profile.professionalTitle,
      originalFilename: '',
      fileSize: 0,
      pageCount: 0,
      scanStatus: 'not_scanned',
      isPublished: false,
      updatedAt: profile.updatedAt,
      documentKind: kind,
    );
  }

  static String _formatBytes(int bytes) {
    final double mb = bytes / (1024 * 1024);
    return mb >= 1
        ? '${mb.toStringAsFixed(2)} MB'
        : '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  static String _date(DateTime value) {
    final DateTime local = value.toLocal();
    final String month = local.month.toString().padLeft(2, '0');
    final String day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }
}

class _DocumentKindSelector extends StatelessWidget {
  const _DocumentKindSelector({
    required this.selected,
    required this.onChanged,
  });

  final HostedDocumentKind selected;
  final ValueChanged<HostedDocumentKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Choose the document slot to manage',
      child: SegmentedButton<HostedDocumentKind>(
        key: const Key('host-document-kind'),
        segments: const <ButtonSegment<HostedDocumentKind>>[
          ButtonSegment<HostedDocumentKind>(
            value: HostedDocumentKind.cv,
            icon: Icon(Icons.description_outlined),
            label: Text('CV · 10 MB'),
          ),
          ButtonSegment<HostedDocumentKind>(
            value: HostedDocumentKind.resume,
            icon: Icon(Icons.schedule_outlined),
            label: Text('Résumé · 5 MB · 30 days'),
          ),
        ],
        selected: <HostedDocumentKind>{selected},
        onSelectionChanged: (Set<HostedDocumentKind> values) {
          if (values.isNotEmpty) onChanged(values.first);
        },
      ),
    );
  }
}

class _EmptyPdfPreview extends StatelessWidget {
  const _EmptyPdfPreview();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.picture_as_pdf_outlined,
              size: 52,
              color: AppColors.slate,
            ),
            const SizedBox(height: 16),
            Text(
              'Your selected PDF appears here.',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'CVHere never swaps in the demo document after you choose a file.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _HostGate extends StatelessWidget {
  const _HostGate({
    required this.icon,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String body;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Column(
                    children: <Widget>[
                      Icon(icon, size: 52, color: AppColors.cobalt),
                      const SizedBox(height: 22),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(body, textAlign: TextAlign.center),
                      const SizedBox(height: 26),
                      FilledButton(
                        onPressed: onPrimary,
                        child: Text(primaryLabel),
                      ),
                      TextButton(
                        onPressed: onSecondary,
                        child: Text(secondaryLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
