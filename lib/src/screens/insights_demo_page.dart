import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../widgets/brand_shell.dart';

class InsightsDemoPage extends StatefulWidget {
  const InsightsDemoPage({super.key});

  @override
  State<InsightsDemoPage> createState() => _InsightsDemoPageState();
}

class _InsightsDemoPageState extends State<InsightsDemoPage> {
  int _rangeDays = 7;

  static const Map<int, _DemoSnapshot> _snapshots = <int, _DemoSnapshot>{
    7: _DemoSnapshot(viewsInRange: 12, uniqueInRange: 9),
    30: _DemoSnapshot(viewsInRange: 38, uniqueInRange: 25),
    90: _DemoSnapshot(viewsInRange: 48, uniqueInRange: 31),
  };

  @override
  Widget build(BuildContext context) {
    final _DemoSnapshot snapshot = _snapshots[_rangeDays]!;
    return Scaffold(
      key: const Key('insights-demo-page'),
      backgroundColor: AppColors.canvas,
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true, showAccountActions: false),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  ColoredBox(
                    color: AppColors.ink,
                    child: PageWidth(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 52,
                      ),
                      child: LayoutBuilder(
                        builder: (
                          BuildContext context,
                          BoxConstraints constraints,
                        ) {
                          final bool narrow = constraints.maxWidth < 760;
                          final Widget copy = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'OWNER VIEW · FICTIONAL DATA',
                                style: TextStyle(
                                  color: Color(0xFF7FA7FF),
                                  fontSize: 10,
                                  letterSpacing: 1.7,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'CV View Insights',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontSize: narrow ? 42 : 52,
                                    ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'This is what Ayesha would see after signing '
                                'in: privacy-aware activity, sources and '
                                'application-link performance.',
                                style: TextStyle(
                                  color: Color(0xFFC3CEE0),
                                  fontSize: 16,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          );
                          final Widget actions = Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: <Widget>[
                              OutlinedButton.icon(
                                key: const Key(
                                  'insights-demo-recruiter-view',
                                ),
                                onPressed: () => context.go('/u/demo'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: Color(0xFF7FA7FF),
                                  ),
                                ),
                                icon: const Icon(Icons.picture_as_pdf_outlined),
                                label: const Text('Recruiter view'),
                              ),
                              FilledButton(
                                key: const Key('insights-demo-signup'),
                                onPressed: () => context.go('/signup'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF7FA7FF),
                                  foregroundColor: AppColors.ink,
                                ),
                                child: const Text('Create account'),
                              ),
                            ],
                          );
                          if (narrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                copy,
                                const SizedBox(height: 24),
                                actions,
                              ],
                            );
                          }
                          return Row(
                            children: <Widget>[
                              Expanded(child: copy),
                              const SizedBox(width: 40),
                              actions,
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  PageWidth(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 44,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _DemoToolbar(
                          rangeDays: _rangeDays,
                          onRangeChanged: (int value) =>
                              setState(() => _rangeDays = value),
                        ),
                        const SizedBox(height: 24),
                        _Metrics(
                          rangeDays: _rangeDays,
                          snapshot: snapshot,
                        ),
                        const SizedBox(height: 38),
                        const _Breakdowns(),
                        const SizedBox(height: 38),
                        const _TrackedApplication(),
                        const SizedBox(height: 38),
                        const _RecentActivity(),
                        const SizedBox(height: 46),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.softBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Wrap(
                            spacing: 24,
                            runSpacing: 16,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: <Widget>[
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 620),
                                child: const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'See your own activity',
                                      style: TextStyle(
                                        color: AppColors.ink,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    Text(
                                      'Create an account with one month of '
                                      'CV View Insights included.',
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton(
                                onPressed: () => context.go('/signup'),
                                child: const Text('Start free'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoSnapshot {
  const _DemoSnapshot({
    required this.viewsInRange,
    required this.uniqueInRange,
  });

  final int viewsInRange;
  final int uniqueInRange;
}

class _DemoToolbar extends StatelessWidget {
  const _DemoToolbar({
    required this.rangeDays,
    required this.onRangeChanged,
  });

  final int rangeDays;
  final ValueChanged<int> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 20,
      runSpacing: 14,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Ayesha Rahman · /u/demo',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Owner views and known preview crawlers are excluded.',
              style: TextStyle(color: AppColors.slate),
            ),
          ],
        ),
        SegmentedButton<int>(
          key: const Key('insights-demo-range'),
          segments: const <ButtonSegment<int>>[
            ButtonSegment<int>(value: 7, label: Text('7d')),
            ButtonSegment<int>(value: 30, label: Text('30d')),
            ButtonSegment<int>(value: 90, label: Text('90d')),
          ],
          selected: <int>{rangeDays},
          onSelectionChanged: (Set<int> values) => onRangeChanged(values.first),
        ),
      ],
    );
  }
}

class _Metrics extends StatelessWidget {
  const _Metrics({
    required this.rangeDays,
    required this.snapshot,
  });

  final int rangeDays;
  final _DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width =
            constraints.maxWidth < 560 ? (constraints.maxWidth - 12) / 2 : 190;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            _Metric(width: width, label: 'Total views', value: '48'),
            _Metric(width: width, label: 'Unique visitors', value: '31'),
            _Metric(width: width, label: 'Views today', value: '2'),
            _Metric(
              width: width,
              label: 'Last $rangeDays days',
              value: snapshot.viewsInRange.toString(),
              detail: '${snapshot.uniqueInRange} unique',
            ),
            _Metric(
              width: width,
              label: 'Last viewed',
              value: '10:42',
              detail: 'Today',
            ),
          ],
        );
      },
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.width,
    required this.label,
    required this.value,
    this.detail,
  });

  final double width;
  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(9),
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
              fontSize: 27,
            ),
          ),
          if (detail != null)
            Text(
              detail!,
              style: const TextStyle(color: AppColors.slate, fontSize: 11),
            ),
        ],
      ),
    );
  }
}

class _Breakdowns extends StatelessWidget {
  const _Breakdowns();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const Widget countries = _RankedList(
          title: 'Top countries',
          rows: <(String, int)>[
            ('Bangladesh', 16),
            ('United States', 9),
            ('Germany', 4),
            ('Unknown', 3),
          ],
        );
        const Widget sources = _RankedList(
          title: 'Top sources',
          rows: <(String, int)>[
            ('LinkedIn', 18),
            ('Direct / Unknown', 11),
            ('Email', 7),
            ('WhatsApp', 5),
          ],
        );
        if (constraints.maxWidth < 700) {
          return const Column(
            children: <Widget>[
              countries,
              SizedBox(height: 26),
              sources,
            ],
          );
        }
        return const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: countries),
            SizedBox(width: 48),
            Expanded(child: sources),
          ],
        );
      },
    );
  }
}

class _RankedList extends StatelessWidget {
  const _RankedList({required this.title, required this.rows});

  final String title;
  final List<(String, int)> rows;

  @override
  Widget build(BuildContext context) {
    final int maximum = rows.first.$2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        for (final (String label, int value) in rows) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(label)),
              Text(
                value.toString(),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 7),
          LinearProgressIndicator(
            value: value / maximum,
            minHeight: 5,
            borderRadius: BorderRadius.circular(5),
            backgroundColor: const Color(0xFFE1E7F2),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _TrackedApplication extends StatelessWidget {
  const _TrackedApplication();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Job-specific tracking links',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text(
          'The private label is visible only to the CV owner.',
          style: TextStyle(color: AppColors.slate),
        ),
        const SizedBox(height: 14),
        Container(
          key: const Key('insights-demo-tracked-link'),
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: AppColors.paper,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(9),
          ),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              const Widget label = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Acme · Flutter Engineer',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Private owner label · code k7p2x',
                    style: TextStyle(color: AppColors.slate, fontSize: 12),
                  ),
                ],
              );
              if (constraints.maxWidth < 520) {
                return const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    label,
                    SizedBox(height: 10),
                    Text('7 views · 5 unique'),
                  ],
                );
              }
              return const Row(
                children: <Widget>[
                  Expanded(child: label),
                  SizedBox(width: 16),
                  Text('7 views · 5 unique'),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Recent activity',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.paper,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Column(
            children: <Widget>[
              _ActivityRow(
                when: 'Today · 10:42',
                source: 'LinkedIn',
                country: 'Bangladesh',
                device: 'Mobile',
              ),
              Divider(height: 1),
              _ActivityRow(
                when: 'Yesterday · 16:18',
                source: 'Direct / Unknown',
                country: 'United States',
                device: 'Desktop',
              ),
              Divider(height: 1),
              _ActivityRow(
                when: 'Jul 18 · 09:05',
                source: 'Tracked application link',
                country: 'Germany',
                device: 'Desktop',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.when,
    required this.source,
    required this.country,
    required this.device,
  });

  final String when;
  final String source;
  final String country;
  final String device;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: Wrap(
        spacing: 18,
        runSpacing: 6,
        children: <Widget>[
          SizedBox(width: 150, child: Text(when)),
          SizedBox(width: 190, child: Text(source)),
          SizedBox(width: 130, child: Text(country)),
          Text(device),
        ],
      ),
    );
  }
}
