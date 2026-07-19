import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../hosting/cvhere_controller.dart';
import '../hosting/host_models.dart';
import '../models/report_reason.dart';
import '../widgets/brand_shell.dart';
import '../widgets/cvhere_scope.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({
    required this.username,
    this.documentKind = HostedDocumentKind.cv,
    super.key,
  });

  final String username;
  final HostedDocumentKind documentKind;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  ReportReason _reason = ReportReason.notAResume;
  final TextEditingController _detailsController = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CvHereController controller = CvHereScope.controllerOf(context);
    return Scaffold(
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true, showAccountActions: false),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Container(
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _submitted
                        ? Column(
                            children: <Widget>[
                              const Icon(
                                Icons.check_circle_outline,
                                color: AppColors.success,
                                size: 48,
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'Report received',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'One report never deletes content automatically. '
                                'The owner cannot identify you through the public UI.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 22),
                              FilledButton(
                                onPressed: () => context.go(
                                  '/${widget.documentKind.routeSegment}/${widget.username}',
                                ),
                                child: Text(
                                  'Return to ${widget.documentKind.label}',
                                ),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.flag_outlined,
                                    color: AppColors.slate,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Report /${widget.documentKind.routeSegment}/${widget.username}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Use this only for content or safety problems. '
                                'Reports are reviewed and are not public.',
                              ),
                              const SizedBox(height: 22),
                              DropdownButtonFormField<ReportReason>(
                                key: const Key('report-reason'),
                                initialValue: _reason,
                                isExpanded: true,
                                decoration:
                                    const InputDecoration(labelText: 'Reason'),
                                items: ReportReason.values
                                    .map(
                                      (ReportReason reason) =>
                                          DropdownMenuItem<ReportReason>(
                                        value: reason,
                                        child: Text(reason.label),
                                      ),
                                    )
                                    .toList(growable: false),
                                onChanged: controller.busy
                                    ? null
                                    : (ReportReason? value) {
                                        if (value != null) {
                                          setState(() => _reason = value);
                                        }
                                      },
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                key: const Key('report-details'),
                                controller: _detailsController,
                                maxLines: 5,
                                maxLength: 2000,
                                readOnly: controller.busy,
                                decoration: const InputDecoration(
                                  labelText: 'Details (optional)',
                                  hintText:
                                      'Describe what a reviewer should check.',
                                  alignLabelWithHint: true,
                                ),
                              ),
                              const ControllerMessage(),
                              const SizedBox(height: 8),
                              FilledButton(
                                key: const Key('submit-report'),
                                onPressed: controller.busy ? null : _submit,
                                child: controller.busy
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Submit report'),
                              ),
                              TextButton(
                                onPressed: controller.busy
                                    ? null
                                    : () => context.go(
                                          '/${widget.documentKind.routeSegment}/${widget.username}',
                                        ),
                                child: const Text('Cancel'),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final bool success = await CvHereScope.controllerOf(context).submitReport(
      username: widget.username,
      documentKind: widget.documentKind,
      reason: _reason.value,
      details: _detailsController.text,
    );
    if (mounted && success) setState(() => _submitted = true);
  }
}
