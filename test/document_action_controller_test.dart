import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/services/document_action_controller.dart';
import 'package:resume_me/src/services/document_service.dart';

void main() {
  for (final (DocumentActionResult result, DocumentActionPhase phase)
      in <(DocumentActionResult, DocumentActionPhase)>[
    (
      DocumentActionResult.completed,
      DocumentActionPhase.completed,
    ),
    (
      DocumentActionResult.cancelled,
      DocumentActionPhase.cancelled,
    ),
    (
      DocumentActionResult.unsupported,
      DocumentActionPhase.unsupported,
    ),
  ]) {
    test('maps $result to $phase', () async {
      final DocumentActionController controller = DocumentActionController();
      addTearDown(controller.dispose);

      final bool started = await controller.run(
        label: 'Print',
        action: () async => result,
      );

      expect(started, isTrue);
      expect(controller.state.phase, phase);
      expect(controller.state.message, isNotEmpty);
    });
  }

  test('maps exceptions to a visible failure', () async {
    final DocumentActionController controller = DocumentActionController();
    addTearDown(controller.dispose);

    await controller.run(
      label: 'Share',
      action: () => Future<DocumentActionResult>.error(
        StateError('platform failure'),
      ),
    );

    expect(controller.state.phase, DocumentActionPhase.failed);
    expect(controller.state.error, isA<StateError>());
    expect(controller.state.message, contains('could not be completed'));
  });

  test('prevents a repeated operation while one is running', () async {
    final DocumentActionController controller = DocumentActionController();
    addTearDown(controller.dispose);
    final Completer<DocumentActionResult> pending =
        Completer<DocumentActionResult>();
    var invocations = 0;

    final Future<bool> first = controller.run(
      label: 'Download',
      action: () {
        invocations++;
        return pending.future;
      },
    );
    final bool second = await controller.run(
      label: 'Download',
      action: () async {
        invocations++;
        return DocumentActionResult.completed;
      },
    );

    expect(second, isFalse);
    expect(invocations, 1);
    expect(controller.state.phase, DocumentActionPhase.running);

    pending.complete(DocumentActionResult.completed);
    expect(await first, isTrue);
    expect(controller.state.phase, DocumentActionPhase.completed);
  });

  test('completion after disposal is ignored safely', () async {
    final DocumentActionController controller = DocumentActionController();
    final Completer<DocumentActionResult> pending =
        Completer<DocumentActionResult>();

    final Future<bool> operation = controller.run(
      label: 'Share',
      action: () => pending.future,
    );
    controller.dispose();
    pending.complete(DocumentActionResult.completed);

    expect(await operation, isTrue);
  });
}
