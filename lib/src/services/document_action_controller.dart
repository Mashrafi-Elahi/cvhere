import 'package:flutter/foundation.dart';

import 'document_service.dart';

enum DocumentActionPhase {
  idle,
  running,
  completed,
  cancelled,
  unsupported,
  failed,
}

class DocumentActionState {
  const DocumentActionState({
    this.phase = DocumentActionPhase.idle,
    this.label = '',
    this.error,
  });

  final DocumentActionPhase phase;
  final String label;
  final Object? error;

  bool get isRunning => phase == DocumentActionPhase.running;

  String get message {
    switch (phase) {
      case DocumentActionPhase.idle:
        return '';
      case DocumentActionPhase.running:
        return 'Preparing $label…';
      case DocumentActionPhase.completed:
        return '$label completed.';
      case DocumentActionPhase.cancelled:
        return '$label cancelled.';
      case DocumentActionPhase.unsupported:
        return '$label is not supported on this device.';
      case DocumentActionPhase.failed:
        return '$label could not be completed. Please try again.';
    }
  }
}

class DocumentActionController extends ChangeNotifier {
  DocumentActionState _state = const DocumentActionState();
  bool _disposed = false;

  DocumentActionState get state => _state;

  Future<bool> run({
    required String label,
    required Future<DocumentActionResult> Function() action,
  }) async {
    if (_disposed || _state.isRunning) return false;
    _update(
      DocumentActionState(
        phase: DocumentActionPhase.running,
        label: label,
      ),
    );
    try {
      final DocumentActionResult result = await action();
      _update(
        DocumentActionState(
          phase: switch (result) {
            DocumentActionResult.completed => DocumentActionPhase.completed,
            DocumentActionResult.cancelled => DocumentActionPhase.cancelled,
            DocumentActionResult.unsupported => DocumentActionPhase.unsupported,
          },
          label: label,
        ),
      );
    } catch (error) {
      _update(
        DocumentActionState(
          phase: DocumentActionPhase.failed,
          label: label,
          error: error,
        ),
      );
    }
    return true;
  }

  void clear() {
    if (_disposed || _state.isRunning) return;
    _update(const DocumentActionState());
  }

  void _update(DocumentActionState value) {
    if (_disposed) return;
    _state = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
