import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/pdf_scanning/pdf_scan_models.dart';

class BlueScanOverlay extends StatefulWidget {
  const BlueScanOverlay({
    required this.progress,
    required this.onCancel,
    super.key,
  });

  final PdfScanProgress progress;
  final VoidCallback onCancel;

  @override
  State<BlueScanOverlay> createState() => _BlueScanOverlayState();
}

class _BlueScanOverlayState extends State<BlueScanOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const Key('blue-scanner'),
      label:
          '${widget.progress.label}, ${(widget.progress.progress * 100).round()} percent',
      liveRegion: true,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.cobalt.withValues(alpha: 0.13),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x552F73FF),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) {
                return Align(
                  alignment: Alignment(0, -1 + (_controller.value * 2)),
                  child: Container(
                    height: 3,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[
                          Colors.transparent,
                          Color(0xFF2F73FF),
                          Colors.white,
                          Color(0xFF2F73FF),
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Color(0xDD2F73FF),
                          blurRadius: 18,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 18,
            child: Material(
              color: const Color(0xF20D1C35),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            widget.progress.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${(widget.progress.progress * 100).round()}%',
                          style: const TextStyle(
                            color: Color(0xFF9FBBFF),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: widget.progress.progress,
                      minHeight: 5,
                      backgroundColor: const Color(0xFF344765),
                      color: const Color(0xFF4E87FF),
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      key: const Key('cancel-pdf-scan'),
                      onPressed: widget.onCancel,
                      icon: const Icon(Icons.close, size: 17),
                      label: const Text('Cancel'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
