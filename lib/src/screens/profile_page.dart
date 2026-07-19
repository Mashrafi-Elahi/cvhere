import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../config/app_config.dart';
import '../hosting/cvhere_controller.dart';
import '../hosting/host_models.dart';
import '../hosting/link_actions.dart';
import '../models/referral_reward.dart';
import '../widgets/brand_shell.dart';
import '../widgets/cvhere_scope.dart';
import '../widgets/pdf_document_surface.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({this.referrer, super.key});

  final String? referrer;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _insightsRequested = false;
  bool _referralRegistered = false;
  int _rangeDays = 7;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final CvHereController controller = CvHereScope.controllerOf(context);
    if (!_referralRegistered &&
        widget.referrer != null &&
        controller.isAuthenticated) {
      _referralRegistered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.registerReferral(widget.referrer);
      });
    }
    if (!_insightsRequested &&
        controller
                .ownerDocument(controller.selectedDocumentKind)
                ?.publishedCvId !=
            null) {
      _insightsRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.loadInsights(days: _rangeDays);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final CvHereController controller = CvHereScope.controllerOf(context);
    if (controller.initializing) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!controller.onlineServicesAvailable) {
      return _ProfileGate(
        title: 'Owner dashboard unavailable',
        body: 'Configure Supabase build-time values or run the explicit local '
            'demo mode to use account features.',
        action: 'View guest demo',
        onPressed: () => context.go('/u/demo'),
      );
    }
    if (!controller.isAuthenticated) {
      return _ProfileGate(
        title: 'Log in to view your dashboard',
        body: 'Your PDF, publishing controls and analytics are owner-only.',
        action: 'Login',
        onPressed: () => context.go('/login'),
      );
    }
    final HostedCvRecord? profile = controller.ownerProfile;
    if (profile == null || profile.username.isEmpty) {
      return _ProfileGate(
        title: 'Claim your public link first',
        body: 'Choose a unique username before uploading a CV or résumé PDF.',
        action: 'Start hosting',
        onPressed: () => context.go('/host'),
      );
    }
    final HostedDocumentKind kind = controller.selectedDocumentKind;
    final HostedCvRecord cv =
        controller.ownerDocument(kind) ?? _emptySlot(profile, kind);
    final AppConfig config = CvHereScope.configOf(context);
    final Uri publicUrl = Uri.parse(
      config.publicDocumentUrl(cv.username, kind: kind),
    );
    return Scaffold(
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true),
          Expanded(
            child: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: PageWidth(
                    padding: const EdgeInsets.fromLTRB(24, 36, 24, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 18,
                          runSpacing: 14,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Your ${kind.label}',
                                  style:
                                      Theme.of(context).textTheme.headlineLarge,
                                ),
                                Text(
                                  cv.displayName,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ],
                            ),
                            _StatusPill(isPublished: cv.isPublished),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const ControllerMessage(),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: PageWidth(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                    child: _ProfileDocumentSelector(
                      selected: kind,
                      onChanged: (HostedDocumentKind value) {
                        controller.selectDocumentKind(value);
                        _insightsRequested =
                            controller.ownerDocument(value)?.publishedCvId !=
                                null;
                        if (_insightsRequested) {
                          controller.loadInsights(days: _rangeDays);
                        }
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: PageWidth(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                    child: _PublicLinkBar(
                      url: publicUrl,
                      username: cv.username,
                      documentKind: kind,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: PageWidth(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                    child: LayoutBuilder(
                      builder: (
                        BuildContext context,
                        BoxConstraints constraints,
                      ) {
                        final bool narrow = constraints.maxWidth < 880;
                        final Widget details = _OwnerDetails(
                          cv: cv,
                          publicUrl: publicUrl,
                          onDelete: () => _deletePdf(controller, kind),
                        );
                        final Widget preview = _OwnerPreview(cv: cv);
                        return narrow
                            ? Column(
                                children: <Widget>[
                                  details,
                                  const SizedBox(height: 22),
                                  preview,
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  SizedBox(width: 350, child: details),
                                  const SizedBox(width: 28),
                                  Expanded(child: preview),
                                ],
                              );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: ColoredBox(
                    color: AppColors.paper,
                    child: PageWidth(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 54,
                      ),
                      child: _InsightsPanel(
                        controller: controller,
                        cv: cv,
                        publicUrl: publicUrl,
                        rangeDays: _rangeDays,
                        onRangeChanged: (int days) {
                          setState(() => _rangeDays = days);
                          controller.loadInsights(days: days);
                        },
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: PageWidth(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 44,
                    ),
                    child: _ReferralPanel(username: cv.username),
                  ),
                ),
                const SliverToBoxAdapter(child: DarkFooter()),
              ],
            ),
          ),
        ],
      ),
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

  Future<void> _deletePdf(
    CvHereController controller,
    HostedDocumentKind kind,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text('Delete hosted ${kind.label} PDF?'),
        content: Text(
          'The ${kind.label} will be unpublished first. '
          'Your username remains yours.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade800),
            child: const Text('Delete PDF'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deletePdf(documentKind: kind);
    }
  }
}

class _ProfileDocumentSelector extends StatelessWidget {
  const _ProfileDocumentSelector({
    required this.selected,
    required this.onChanged,
  });

  final HostedDocumentKind selected;
  final ValueChanged<HostedDocumentKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<HostedDocumentKind>(
      key: const Key('profile-document-kind'),
      segments: const <ButtonSegment<HostedDocumentKind>>[
        ButtonSegment<HostedDocumentKind>(
          value: HostedDocumentKind.cv,
          icon: Icon(Icons.description_outlined),
          label: Text('CV · permanent · 10 MB'),
        ),
        ButtonSegment<HostedDocumentKind>(
          value: HostedDocumentKind.resume,
          icon: Icon(Icons.schedule_outlined),
          label: Text('Résumé · 30 days · 5 MB'),
        ),
      ],
      selected: <HostedDocumentKind>{selected},
      onSelectionChanged: (Set<HostedDocumentKind> values) {
        if (values.isNotEmpty) onChanged(values.first);
      },
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isPublished});

  final bool isPublished;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isPublished ? const Color(0xFFE3F7EF) : const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        isPublished ? 'PUBLISHED' : 'PRIVATE',
        style: TextStyle(
          color: isPublished ? AppColors.success : const Color(0xFF9A5A00),
          fontSize: 10,
          letterSpacing: 1,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _PublicLinkBar extends StatelessWidget {
  const _PublicLinkBar({
    required this.url,
    required this.username,
    required this.documentKind,
  });

  final Uri url;
  final String username;
  final HostedDocumentKind documentKind;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        border: Border.all(color: const Color(0xFFB7C8F2)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 380,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'YOUR PUBLIC LINK',
                  style: TextStyle(
                    color: AppColors.cobalt,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  url.toString(),
                  key: const Key('owner-public-link'),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            key: const Key('copy-public-link'),
            onPressed: () => _notify(
              context,
              LinkActions.copy(url.toString()),
              success: 'Public link copied.',
            ),
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('Copy'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                context.go('/${documentKind.routeSegment}/$username'),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Open'),
          ),
          OutlinedButton.icon(
            onPressed: () => _notify(
              context,
              LinkActions.shareLink(
                url,
                subject: 'My ${documentKind.label} on CVHere',
              ),
              success: 'Share opened.',
            ),
            icon: const Icon(Icons.share_outlined, size: 18),
            label: const Text('Share'),
          ),
          OutlinedButton.icon(
            onPressed: () => _notify(
              context,
              LinkActions.whatsapp(
                url,
                documentLabel: documentKind.label,
              ),
              success: 'WhatsApp opened.',
            ),
            icon: const Icon(Icons.chat_outlined, size: 18),
            label: const Text('WhatsApp'),
          ),
        ],
      ),
    );
  }
}

class _OwnerDetails extends StatelessWidget {
  const _OwnerDetails({
    required this.cv,
    required this.publicUrl,
    required this.onDelete,
  });

  final HostedCvRecord cv;
  final Uri publicUrl;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final CvHereController controller = CvHereScope.controllerOf(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _DetailRow('Username', cv.username),
          _DetailRow(
            'Current ${cv.documentKind.label} PDF',
            cv.originalFilename.isEmpty
                ? 'No PDF uploaded'
                : cv.originalFilename,
          ),
          _DetailRow('File size', _formatBytes(cv.fileSize)),
          _DetailRow(
            'Pages',
            cv.pageCount == 0 ? '—' : cv.pageCount.toString(),
          ),
          _DetailRow('Scan status', _scanLabel(cv.scanStatus)),
          _DetailRow('Last updated', _date(cv.updatedAt)),
          if (cv.documentKind.isTemporary)
            _DetailRow(
              'Temporary link',
              cv.expiresAt == null
                  ? 'Starts a new 30-day window when published'
                  : cv.isExpired
                      ? 'Expired ${_date(cv.expiresAt!)}'
                      : 'Expires ${_date(cv.expiresAt!)}',
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: Key(cv.isPublished ? 'profile-unpublish' : 'profile-publish'),
            onPressed: cv.originalFilename.isEmpty || controller.busy
                ? null
                : () => controller.setPublished(
                      !cv.isPublished,
                      documentKind: cv.documentKind,
                    ),
            icon: Icon(
              cv.isPublished
                  ? Icons.visibility_off_outlined
                  : Icons.public_outlined,
            ),
            label: Text(cv.isPublished ? 'Unpublish' : 'Publish'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('replace-pdf'),
            onPressed: () => context.go(
              '/host?type=${cv.documentKind.storageValue}',
            ),
            icon: const Icon(Icons.swap_horiz),
            label: Text(
                cv.originalFilename.isEmpty ? 'Upload PDF' : 'Replace PDF'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: cv.hasPdf
                ? () => _notify(
                      context,
                      LinkActions.downloadPdf(cv.asOwnerPreview()),
                      success: 'PDF saved.',
                    )
                : null,
            icon: const Icon(Icons.download_outlined),
            label: const Text('Download PDF'),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            key: const Key('delete-hosted-pdf'),
            onPressed: cv.originalFilename.isEmpty ? null : onDelete,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete PDF'),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade800),
          ),
          const Divider(height: 34),
          TextButton.icon(
            onPressed: () => context.go('/settings'),
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Account & privacy settings'),
          ),
          TextButton.icon(
            key: const Key('profile-logout'),
            onPressed: controller.busy
                ? null
                : () async {
                    final bool success = await controller.signOut();
                    if (context.mounted && success) context.go('/');
                  },
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.slate,
              fontSize: 9,
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerPreview extends StatelessWidget {
  const _OwnerPreview({required this.cv});

  final HostedCvRecord cv;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Recruiter preview',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Icon(Icons.lock_outline, size: 16),
            const SizedBox(width: 6),
            Text(cv.isPublished ? 'Live' : 'Owner only'),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: MediaQuery.sizeOf(context).width < 600 ? 510 : 690,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFE7EAF0),
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: cv.hasPdf
              ? PdfDocumentSurface.fromPublicCv(cv: cv.asOwnerPreview())
              : const Center(
                  child: Text('Upload a PDF to preview it here.'),
                ),
        ),
      ],
    );
  }
}

class _InsightsPanel extends StatelessWidget {
  const _InsightsPanel({
    required this.controller,
    required this.cv,
    required this.publicUrl,
    required this.rangeDays,
    required this.onRangeChanged,
  });

  final CvHereController controller;
  final HostedCvRecord cv;
  final Uri publicUrl;
  final int rangeDays;
  final ValueChanged<int> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    final CvInsightsData? data = controller.insights;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 18,
          runSpacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'CV View Insights',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Text(
                  'Approximate, privacy-aware activity. Never exact visitor identity.',
                ),
              ],
            ),
            const SizedBox(width: 14),
            SegmentedButton<int>(
              key: const Key('analytics-range'),
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(value: 7, label: Text('7d')),
                ButtonSegment<int>(value: 30, label: Text('30d')),
                ButtonSegment<int>(value: 90, label: Text('90d')),
              ],
              selected: <int>{rangeDays},
              onSelectionChanged: (Set<int> value) =>
                  onRangeChanged(value.first),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Row(
          children: <Widget>[
            Switch(value: true, onChanged: null),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Exclude owner views (always on for reliable counts)',
              ),
            ),
          ],
        ),
        if (controller.insightsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 42),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (controller.insightsError != null)
          Container(
            key: const Key('analytics-error'),
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.symmetric(vertical: 18),
            color: const Color(0xFFFFF0F0),
            child: Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Insights could not be loaded. Your public CV is unaffected.',
                  ),
                ),
                TextButton(
                  onPressed: () => controller.loadInsights(days: rangeDays),
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (data != null) ...<Widget>[
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _Metric('Total views', data.totalViews.toString()),
              _Metric('Unique visitors', data.uniqueVisitors.toString()),
              _Metric('Views today', data.viewsToday.toString()),
              _Metric('Last $rangeDays days', data.viewsInRange.toString()),
              _Metric(
                'Last viewed',
                data.lastViewedAt == null ? 'Never' : _date(data.lastViewedAt!),
              ),
            ],
          ),
          const SizedBox(height: 30),
          if (data.totalViews == 0)
            const _NoViews()
          else
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool narrow = constraints.maxWidth < 760;
                final Widget countries = _RankedList(
                  title: 'Top countries',
                  values: data.topCountries,
                );
                final Widget sources = _RankedList(
                  title: 'Top sources',
                  values: <String, int>{
                    for (final MapEntry<String, int> entry
                        in data.topSources.entries)
                      _sourceLabel(entry.key): entry.value,
                  },
                );
                return narrow
                    ? Column(
                        children: <Widget>[
                          countries,
                          const SizedBox(height: 18),
                          sources,
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: countries),
                          const SizedBox(width: 24),
                          Expanded(child: sources),
                        ],
                      );
              },
            ),
          const SizedBox(height: 32),
          _TrackingLinks(
            cv: cv,
            publicUrl: publicUrl,
            links: data.trackingLinks,
          ),
          const SizedBox(height: 34),
          _RecentActivity(events: data.recentActivity),
        ],
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 190,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontFamily: 'Georgia',
              fontSize: 25,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoViews extends StatelessWidget {
  const _NoViews();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('analytics-no-views'),
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'No views yet. A view is counted only after the public PDF loads. '
        'Owner visits, known crawlers and rapid refreshes are excluded.',
      ),
    );
  }
}

class _RankedList extends StatelessWidget {
  const _RankedList({
    required this.title,
    required this.values,
  });

  final String title;
  final Map<String, int> values;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (values.isEmpty)
          const Text('Unknown / no data')
        else
          ...values.entries.take(5).map(
                (MapEntry<String, int> entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: <Widget>[
                      Expanded(child: Text(entry.key)),
                      Text(
                        entry.value.toString(),
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ],
    );
  }
}

class _TrackingLinks extends StatelessWidget {
  const _TrackingLinks({
    required this.cv,
    required this.publicUrl,
    required this.links,
  });

  final HostedCvRecord cv;
  final Uri publicUrl;
  final List<TrackingLinkRecord> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Job-specific tracking links',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text('Labels stay private and never appear in the URL.'),
                ],
              ),
            ),
            FilledButton.icon(
              key: const Key('create-tracking-link'),
              onPressed: () => _editTrackingLink(context),
              icon: const Icon(Icons.add_link),
              label: const Text('Create'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (links.isEmpty)
          const Text('No tracked application links yet.')
        else
          ...links.map(
            (TrackingLinkRecord link) => _TrackingLinkRow(
              link: link,
              url: publicUrl.replace(
                queryParameters: <String, String>{'t': link.code},
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _editTrackingLink(
    BuildContext context, [
    TrackingLinkRecord? link,
  ]) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => _TrackingLinkDialog(link: link),
    );
  }
}

class _TrackingLinkRow extends StatelessWidget {
  const _TrackingLinkRow({
    required this.link,
    required this.url,
  });

  final TrackingLinkRecord link;
  final Uri url;

  @override
  Widget build(BuildContext context) {
    final CvHereController controller = CvHereScope.controllerOf(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 280,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  link.privateLabel,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${link.viewCount} views · ${link.uniqueVisitors} unique'
                  '${link.isEnabled ? '' : ' · Disabled'}',
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy tracked link',
            onPressed:
                link.isEnabled ? () => LinkActions.copy(url.toString()) : null,
            icon: const Icon(Icons.copy_outlined),
          ),
          IconButton(
            tooltip: 'Share tracked link',
            onPressed: link.isEnabled ? () => LinkActions.shareLink(url) : null,
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: 'Edit private label',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (BuildContext context) =>
                  _TrackingLinkDialog(link: link),
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: link.isEnabled ? 'Disable' : 'Enable',
            onPressed: () => controller.updateTrackingLink(
              link: link,
              privateLabel: link.privateLabel,
              company: link.company,
              jobTitle: link.jobTitle,
              isEnabled: !link.isEnabled,
            ),
            icon: Icon(
              link.isEnabled ? Icons.link_off : Icons.link,
            ),
          ),
          IconButton(
            tooltip: 'Delete tracking link',
            onPressed: () => controller.deleteTrackingLink(link.id),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

class _TrackingLinkDialog extends StatefulWidget {
  const _TrackingLinkDialog({this.link});

  final TrackingLinkRecord? link;

  @override
  State<_TrackingLinkDialog> createState() => _TrackingLinkDialogState();
}

class _TrackingLinkDialogState extends State<_TrackingLinkDialog> {
  late final TextEditingController _labelController =
      TextEditingController(text: widget.link?.privateLabel);
  late final TextEditingController _companyController =
      TextEditingController(text: widget.link?.company);
  late final TextEditingController _jobController =
      TextEditingController(text: widget.link?.jobTitle);

  @override
  void dispose() {
    _labelController.dispose();
    _companyController.dispose();
    _jobController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
          widget.link == null ? 'Create tracked link' : 'Edit tracked link'),
      content: SizedBox(
        width: 430,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              key: const Key('tracking-private-label'),
              controller: _labelController,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Private label',
                hintText: 'Acme — Software Engineer',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _companyController,
              decoration: const InputDecoration(
                labelText: 'Company (optional)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _jobController,
              decoration: const InputDecoration(
                labelText: 'Job title (optional)',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Only the random code appears in the public URL. These labels are owner-only.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save-tracking-link'),
          onPressed: () async {
            if (_labelController.text.trim().isEmpty) return;
            final CvHereController controller =
                CvHereScope.controllerOf(context);
            final bool success = widget.link == null
                ? await controller.createTrackingLink(
                    privateLabel: _labelController.text,
                    company: _companyController.text,
                    jobTitle: _jobController.text,
                  )
                : await controller.updateTrackingLink(
                    link: widget.link!,
                    privateLabel: _labelController.text,
                    company: _companyController.text,
                    jobTitle: _jobController.text,
                    isEnabled: widget.link!.isEnabled,
                  );
            if (context.mounted && success) Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.events});

  final List<CvRecentView> events;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Recent view activity',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        if (events.isEmpty)
          const Text('No recent human views.')
        else
          ...events.take(12).map(
                (CvRecentView event) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.visibility_outlined,
                        size: 18,
                        color: AppColors.cobalt,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${event.country} · ${_sourceLabel(event.source)} · '
                          '${event.deviceCategory}',
                        ),
                      ),
                      Text(
                        _date(event.viewedAt),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
      ],
    );
  }
}

class _ReferralPanel extends StatefulWidget {
  const _ReferralPanel({required this.username});

  final String username;

  @override
  State<_ReferralPanel> createState() => _ReferralPanelState();
}

class _ReferralPanelState extends State<_ReferralPanel> {
  Future<int>? _count;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _count ??= CvHereScope.controllerOf(context).backend.loadReferralCount();
  }

  @override
  Widget build(BuildContext context) {
    final AppConfig config = CvHereScope.configOf(context);
    final Uri referral = Uri.parse('${config.siteOrigin}/signup').replace(
      queryParameters: <String, String>{'ref': widget.username},
    );
    return Container(
      key: const Key('profile-referral-panel'),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool narrow = constraints.maxWidth < 760;
          final Widget copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Refer friends. Unlock CV View Insights.',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Georgia',
                  fontSize: 24,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Help a friend claim their unique URL before someone else '
                'does. A referral counts after they claim a CVHere link. '
                'Your verified total carries into the launch reward.',
                style: TextStyle(color: Color(0xFFB9C2D0)),
              ),
              const SizedBox(height: 16),
              FutureBuilder<int>(
                future: _count,
                builder: (BuildContext context, AsyncSnapshot<int> snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Text(
                      'Checking verified referrals…',
                      key: Key('referral-count-loading'),
                      style: TextStyle(color: Color(0xFFB9C2D0)),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Text(
                      'Referral progress is temporarily unavailable.',
                      key: Key('referral-count-error'),
                      style: TextStyle(color: Color(0xFFB9C2D0)),
                    );
                  }
                  return _ReferralProgress(count: snapshot.data ?? 0);
                },
              ),
            ],
          );
          final Widget actions = Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              FilledButton.icon(
                key: const Key('share-referral-link'),
                onPressed: () => LinkActions.shareLink(
                  referral,
                  subject: 'Claim your CVHere link',
                ),
                icon: const Icon(Icons.ios_share),
                label: const Text('Share invite'),
              ),
              OutlinedButton.icon(
                key: const Key('copy-referral-link'),
                onPressed: () => LinkActions.copy(referral.toString()),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF667085)),
                ),
                icon: const Icon(Icons.copy),
                label: const Text('Copy link'),
              ),
            ],
          );
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                copy,
                const SizedBox(height: 18),
                actions,
              ],
            );
          }
          return Row(
            children: <Widget>[
              Expanded(child: copy),
              const SizedBox(width: 28),
              actions,
            ],
          );
        },
      ),
    );
  }
}

class _ReferralProgress extends StatelessWidget {
  const _ReferralProgress({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ReferralReward? next = ReferralReward.nextFor(count);
    final ReferralReward? unlocked = ReferralReward.unlockedFor(count);
    final String? unlockedLabel =
        unlocked == null ? null : '${unlocked.accessLabel} unlocked';
    final String message = next == null
        ? '$count verified referrals · ${unlocked!.accessLabel} unlocked'
        : '$count verified · '
            '${unlockedLabel == null ? '' : '$unlockedLabel · '}'
            '${next.verifiedReferrals - count} to ${next.accessLabel}';
    return Semantics(
      key: const Key('referral-progress'),
      label: message,
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            '$count',
            key: const Key('referral-count'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            count == 1 ? 'verified referral' : 'verified referrals',
            style: const TextStyle(color: Color(0xFFB9C2D0)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.cobalt.withValues(alpha: 0.24),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              next == null
                  ? unlocked!.accessLabel
                  : unlockedLabel ??
                      '${next.verifiedReferrals - count} to '
                          '${next.accessLabel}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileGate extends StatelessWidget {
  const _ProfileGate({
    required this.title,
    required this.body,
    required this.action,
    required this.onPressed,
  });

  final String title;
  final String body;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.account_circle_outlined,
                        size: 52,
                        color: AppColors.cobalt,
                      ),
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
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _notify(
  BuildContext context,
  Future<LinkActionOutcome> action, {
  required String success,
}) async {
  try {
    final LinkActionOutcome outcome = await action;
    if (!context.mounted) return;
    final String message = switch (outcome) {
      LinkActionOutcome.completed => success,
      LinkActionOutcome.cancelled => 'Action cancelled.',
      LinkActionOutcome.unsupported =>
        'This action is not supported on this platform.',
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Action failed: $error')),
    );
  }
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '—';
  final double mb = bytes / (1024 * 1024);
  return mb >= 1
      ? '${mb.toStringAsFixed(2)} MB'
      : '${(bytes / 1024).toStringAsFixed(0)} KB';
}

String _date(DateTime value) {
  final DateTime local = value.toLocal();
  final String month = local.month.toString().padLeft(2, '0');
  final String day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

String _scanLabel(String value) => switch (value) {
      'likely_resume' => 'Likely résumé',
      'uncertain' => 'Owner confirmed',
      'unlikely_resume' => 'Unlikely résumé',
      'manual_review_requested' => 'Manual review requested',
      'not_scanned' => 'Not scanned',
      _ => value.replaceAll('_', ' '),
    };

String _sourceLabel(String value) => switch (value) {
      'linkedin' => 'LinkedIn',
      'whatsapp' => 'WhatsApp',
      'email' => 'Email',
      'facebook' => 'Facebook',
      'messenger' => 'Messenger',
      'x_twitter' => 'X/Twitter',
      'cvhere' => 'CVHere',
      'tracked_application_link' => 'Tracked application link',
      'other_referral' => 'Other referral',
      _ => 'Direct / Unknown',
    };
