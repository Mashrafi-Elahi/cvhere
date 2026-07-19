import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../config/app_config.dart';
import '../hosting/host_models.dart';
import '../hosting/link_actions.dart';
import '../widgets/brand_shell.dart';
import '../widgets/cvhere_scope.dart';
import '../widgets/pdf_document_surface.dart';

class PublicCvPage extends StatefulWidget {
  const PublicCvPage({
    required this.username,
    this.documentKind = HostedDocumentKind.cv,
    this.source,
    this.trackingCode,
    super.key,
  });

  final String username;
  final HostedDocumentKind documentKind;
  final String? source;
  final String? trackingCode;

  @override
  State<PublicCvPage> createState() => _PublicCvPageState();
}

class _PublicCvPageState extends State<PublicCvPage> {
  PublicCvRecord? _cv;
  Object? _loadError;
  bool _loading = true;
  bool _viewRecorded = false;
  int _loadGeneration = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cv == null && _loading) _load();
  }

  @override
  void didUpdateWidget(covariant PublicCvPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.username != widget.username ||
        oldWidget.documentKind != widget.documentKind ||
        oldWidget.source != widget.source ||
        oldWidget.trackingCode != widget.trackingCode) {
      _cv = null;
      _viewRecorded = false;
      _load();
    }
  }

  Future<void> _load() async {
    final int generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final PublicCvRecord cv =
          await CvHereScope.controllerOf(context).resolvePublicCv(
        widget.username,
        documentKind: widget.documentKind,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _cv = cv);
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _loadError = error);
    } finally {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final PublicCvRecord? cv = _cv;
    final String documentLabel = widget.documentKind.label;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F3F7),
      floatingActionButton: cv?.availability == PublicCvAvailability.available
          ? _ReportFlag(
              key: const Key('report-cv-flag'),
              onPressed: () => context.go(
                Uri(
                  path: '/report/${widget.username}',
                  queryParameters:
                      widget.documentKind == HostedDocumentKind.resume
                          ? <String, String>{'kind': 'resume'}
                          : null,
                ).toString(),
              ),
            )
          : null,
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true, showAccountActions: false),
          Expanded(
            child: _loading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        CircularProgressIndicator(),
                        SizedBox(height: 14),
                        Text('Loading published document…'),
                      ],
                    ),
                  )
                : _loadError != null
                    ? _PublicState(
                        key: const Key('public-cv-load-failed'),
                        icon: Icons.cloud_off_outlined,
                        title: 'The $documentLabel could not be loaded',
                        body:
                            'The public document service did not respond. Your '
                            'browser can retry without signing in.',
                        action: 'Retry',
                        onPressed: _load,
                      )
                    : _buildResolved(context, cv!),
          ),
        ],
      ),
    );
  }

  Widget _buildResolved(BuildContext context, PublicCvRecord cv) {
    final String documentLabel = cv.documentKind.label;
    final String documentLabelLower = cv.documentKind.lowercaseLabel;
    if (cv.availability == PublicCvAvailability.missing) {
      return _PublicState(
        key: const Key('public-cv-missing'),
        icon: Icons.link_off,
        title: '$documentLabel not found',
        body: cv.message ?? 'No published $documentLabelLower uses this link.',
        action: 'Go to CVHere',
        onPressed: () => context.go('/'),
      );
    }
    if (cv.availability == PublicCvAvailability.unpublished) {
      return _PublicState(
        key: const Key('public-cv-unpublished'),
        icon: Icons.visibility_off_outlined,
        title: 'This $documentLabel is private',
        body: cv.message ?? 'The owner has unpublished this document.',
        action: 'Go to CVHere',
        onPressed: () => context.go('/'),
      );
    }
    if (!cv.canDisplayPdf) {
      return _PublicState(
        key: const Key('public-cv-pdf-missing'),
        icon: Icons.broken_image_outlined,
        title: 'PDF unavailable',
        body: 'The profile exists, but its PDF could not be delivered.',
        action: 'Retry',
        onPressed: _load,
      );
    }
    final AppConfig config = CvHereScope.configOf(context);
    final Uri publicUrl = Uri.parse(
      config.publicDocumentUrl(
        cv.username,
        kind: cv.documentKind,
      ),
    );
    final bool narrow = MediaQuery.sizeOf(context).width < 720;
    final bool isDemo = cv.username.toLowerCase() == 'demo' &&
        cv.documentKind == HostedDocumentKind.cv;
    return Column(
      children: <Widget>[
        ColoredBox(
          color: AppColors.paper,
          child: PageWidth(
            padding: EdgeInsets.fromLTRB(
              narrow ? 18 : 28,
              18,
              narrow ? 18 : 28,
              16,
            ),
            child: Column(
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (isDemo) ...<Widget>[
                            Container(
                              key: const Key('public-live-demo-badge'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8EEFF),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: const Text(
                                'LIVE DEMO · FICTIONAL CV',
                                style: TextStyle(
                                  color: AppColors.cobalt,
                                  fontSize: 10,
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ] else ...<Widget>[
                            Container(
                              key: const Key('public-document-kind'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: cv.documentKind.isTemporary
                                    ? const Color(0xFFFFF4E5)
                                    : const Color(0xFFE8EEFF),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                cv.documentKind.isTemporary
                                    ? 'TEMPORARY RÉSUMÉ'
                                    : 'PUBLISHED CV',
                                style: TextStyle(
                                  color: cv.documentKind.isTemporary
                                      ? const Color(0xFF9A5A00)
                                      : AppColors.cobalt,
                                  fontSize: 10,
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            cv.displayName ?? cv.username,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (cv.professionalTitle != null)
                            Text(cv.professionalTitle!),
                          if (cv.updatedAt != null)
                            Text(
                              'Updated ${_date(cv.updatedAt!)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          if (cv.documentKind.isTemporary &&
                              cv.expiresAt != null)
                            Text(
                              'Available until ${_date(cv.expiresAt!)}',
                              key: const Key('public-resume-expiry'),
                              style: const TextStyle(
                                color: AppColors.slate,
                                fontSize: 12,
                              ),
                            ),
                          if (isDemo)
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Try the recruiter view and document actions. '
                                  'No account or backend is required.',
                                  key: Key('public-live-demo-description'),
                                  style: TextStyle(
                                    color: AppColors.slate,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          if (isDemo)
                            TextButton.icon(
                              key: const Key(
                                'public-demo-owner-insights',
                              ),
                              onPressed: () => context.go('/demo/insights'),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.only(top: 8),
                              ),
                              icon: const Icon(
                                Icons.insights_outlined,
                                size: 17,
                              ),
                              label: const Text(
                                'See the signed-in Insights view',
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!narrow)
                      _DocumentActions(
                        cv: cv,
                        publicUrl: publicUrl,
                        onOpenFullScreen: () => _openFullScreen(cv),
                        resolveDownload: () =>
                            CvHereScope.controllerOf(context).resolvePublicCv(
                          cv.username,
                          documentKind: cv.documentKind,
                          download: true,
                        ),
                      ),
                  ],
                ),
                if (narrow) ...<Widget>[
                  const SizedBox(height: 14),
                  _DocumentActions(
                    cv: cv,
                    publicUrl: publicUrl,
                    onOpenFullScreen: () => _openFullScreen(cv),
                    resolveDownload: () =>
                        CvHereScope.controllerOf(context).resolvePublicCv(
                      cv.username,
                      documentKind: cv.documentKind,
                      download: true,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(narrow ? 8 : 18),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: PdfDocumentSurface.fromPublicCv(
                      key: ValueKey<String>(
                        'public-pdf-${cv.username}-${cv.updatedAt?.millisecondsSinceEpoch}',
                      ),
                      cv: cv,
                      compact: narrow,
                      onLoaded: () => _onPdfLoaded(cv),
                      onOpenExternally: () => _openPdfExternally(cv),
                      failureFallback:
                          isDemo ? const _DemoCvPreviewFallback() : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _onPdfLoaded(PublicCvRecord cv) {
    if (_viewRecorded) return;
    _viewRecorded = true;
    unawaited(
      CvHereScope.controllerOf(context).recordView(
        cv: cv,
        source: widget.source,
        trackingCode: widget.trackingCode,
      ),
    );
  }

  Future<void> _openFullScreen(PublicCvRecord cv) {
    final bool isDemo = cv.username.toLowerCase() == 'demo';
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (BuildContext context) => Scaffold(
          backgroundColor: const Color(0xFF151A23),
          appBar: AppBar(
            title: Text(
              '${cv.displayName ?? cv.username} · ${cv.documentKind.label}',
            ),
            backgroundColor: AppColors.ink,
            foregroundColor: Colors.white,
            actions: <Widget>[
              IconButton(
                tooltip: cv.signedPdfUri == null
                    ? 'Download PDF'
                    : 'Open PDF in browser',
                onPressed: () => _openPdfExternally(cv),
                icon: Icon(
                  cv.signedPdfUri == null
                      ? Icons.download_outlined
                      : Icons.open_in_new,
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: PdfDocumentSurface.fromPublicCv(
              cv: cv,
              compact: true,
              onOpenExternally: () => _openPdfExternally(cv),
              failureFallback: isDemo ? const _DemoCvPreviewFallback() : null,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPdfExternally(PublicCvRecord cv) async {
    final Future<LinkActionOutcome> action = cv.signedPdfUri != null
        ? LinkActions.open(cv.signedPdfUri!)
        : LinkActions.downloadPdf(cv);
    await _publicNotify(
      context,
      action,
      cv.signedPdfUri != null ? 'PDF opened.' : 'PDF saved.',
    );
  }
}

class _ReportFlag extends StatelessWidget {
  const _ReportFlag({
    required this.onPressed,
    super.key,
  });

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      elevation: 1,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.flag_outlined, size: 15, color: AppColors.slate),
              SizedBox(width: 5),
              Text(
                'Report',
                style: TextStyle(
                  color: AppColors.slate,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoCvPreviewFallback extends StatelessWidget {
  const _DemoCvPreviewFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      key: const Key('public-demo-preview-fallback'),
      color: const Color(0xFFE7EAF0),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Image.asset(
                'assets/demo/cvhere-demo-preview.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                semanticLabel: 'Preview of the fictional live-demo CV',
              ),
            ),
          ),
          const Positioned(
            left: 14,
            bottom: 14,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.all(Radius.circular(30)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                child: Text(
                  'PREVIEW FALLBACK',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w800,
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

class _DocumentActions extends StatelessWidget {
  const _DocumentActions({
    required this.cv,
    required this.publicUrl,
    required this.onOpenFullScreen,
    required this.resolveDownload,
  });

  final PublicCvRecord cv;
  final Uri publicUrl;
  final VoidCallback onOpenFullScreen;
  final Future<PublicCvRecord> Function() resolveDownload;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        IconButton(
          key: const Key('public-open-pdf'),
          tooltip: 'Open full screen',
          onPressed: onOpenFullScreen,
          icon: const Icon(Icons.fullscreen),
        ),
        IconButton(
          key: const Key('public-download-pdf'),
          tooltip: 'Download PDF',
          onPressed: () async {
            try {
              final PublicCvRecord downloadCv =
                  cv.pdfBytes != null ? cv : await resolveDownload();
              if (!context.mounted) return;
              await _publicNotify(
                context,
                LinkActions.downloadPdf(downloadCv),
                'PDF saved.',
              );
            } catch (error) {
              if (context.mounted) {
                _showError(context, 'Download failed: $error');
              }
            }
          },
          icon: const Icon(Icons.download_outlined),
        ),
        IconButton(
          key: const Key('public-print-pdf'),
          tooltip: 'Print PDF',
          onPressed: () => _publicNotify(
            context,
            LinkActions.printPdf(cv),
            'Print flow opened.',
          ),
          icon: const Icon(Icons.print_outlined),
        ),
        IconButton(
          key: const Key('public-copy-link'),
          tooltip: 'Copy link',
          onPressed: () => _publicNotify(
            context,
            LinkActions.copy(publicUrl.toString()),
            'Link copied.',
          ),
          icon: const Icon(Icons.copy_outlined),
        ),
        IconButton(
          key: const Key('public-share-link'),
          tooltip: 'Share link',
          onPressed: () => _publicNotify(
            context,
            LinkActions.shareLink(
              publicUrl,
              subject: 'My ${cv.documentKind.label} on CVHere',
            ),
            'Share opened.',
          ),
          icon: const Icon(Icons.share_outlined),
        ),
        IconButton(
          key: const Key('public-whatsapp'),
          tooltip: 'Share on WhatsApp',
          onPressed: () => _publicNotify(
            context,
            LinkActions.whatsapp(
              publicUrl,
              documentLabel: cv.documentKind.label,
            ),
            'WhatsApp opened.',
          ),
          icon: const Icon(Icons.chat_outlined),
        ),
        PopupMenuButton<String>(
          tooltip: 'More share options',
          onSelected: (String value) {
            final Future<LinkActionOutcome> action = switch (value) {
              'linkedin' => LinkActions.linkedin(publicUrl),
              'email' => LinkActions.email(
                  publicUrl,
                  documentLabel: cv.documentKind.label,
                ),
              'facebook' => LinkActions.facebook(publicUrl),
              _ => LinkActions.sharePdf(cv),
            };
            _publicNotify(context, action, 'Share opened.');
          },
          itemBuilder: (BuildContext context) => const <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              value: 'linkedin',
              child: Text('LinkedIn'),
            ),
            PopupMenuItem<String>(
              value: 'email',
              child: Text('Email'),
            ),
            PopupMenuItem<String>(
              value: 'facebook',
              child: Text('Facebook'),
            ),
            PopupMenuItem<String>(
              value: 'pdf',
              child: Text('Share PDF file'),
            ),
          ],
        ),
      ],
    );
  }
}

class _PublicState extends StatelessWidget {
  const _PublicState({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: <Widget>[
              Icon(icon, size: 54, color: AppColors.cobalt),
              const SizedBox(height: 20),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(body, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              FilledButton(onPressed: onPressed, child: Text(action)),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _publicNotify(
  BuildContext context,
  Future<LinkActionOutcome> action,
  String success,
) async {
  try {
    final LinkActionOutcome result = await action;
    if (!context.mounted) return;
    final String message = switch (result) {
      LinkActionOutcome.completed => success,
      LinkActionOutcome.cancelled => 'Action cancelled.',
      LinkActionOutcome.unsupported =>
        'This action is not supported on this platform.',
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  } catch (error) {
    if (context.mounted) _showError(context, 'Action failed: $error');
  }
}

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

String _date(DateTime value) {
  final DateTime local = value.toLocal();
  final String month = local.month.toString().padLeft(2, '0');
  final String day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}
