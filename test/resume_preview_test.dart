import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/resume_draft.dart';
import 'package:resume_me/src/models/resume_template.dart';
import 'package:resume_me/src/widgets/resume_preview.dart';

void main() {
  Future<void> flushAsyncPreview(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
  }

  Widget previewHarness({
    required ResumeDraft draft,
    required ResumePdfGenerator generator,
    FocusNode? focusNode,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: <Widget>[
            if (focusNode != null) TextField(focusNode: focusNode),
            Expanded(
              child: ResumePreview(
                draft: draft,
                debounce: const Duration(milliseconds: 1),
                generator: generator,
                previewBuilder: (
                  BuildContext context,
                  Uint8List bytes,
                  int generation,
                ) {
                  return Center(
                    child: Text(
                      'pdf:${bytes.join(',')} generation:$generation',
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('first success appears and a later success replaces it',
      (WidgetTester tester) async {
    final List<Completer<Uint8List>> work = <Completer<Uint8List>>[
      Completer<Uint8List>(),
      Completer<Uint8List>(),
    ];
    var call = 0;
    Future<Uint8List> generate(ResumeDraft _) => work[call++].future;
    final ResumeDraft first = ResumeDraft.sample();

    await tester.pumpWidget(
      previewHarness(draft: first, generator: generate),
    );
    await tester.pump();
    work[0].complete(Uint8List.fromList(<int>[1]));
    await flushAsyncPreview(tester);
    expect(find.text('pdf:1 generation:1'), findsOneWidget);

    await tester.pumpWidget(
      previewHarness(
        draft: first.copyWith(fullName: 'Updated'),
        generator: generate,
      ),
    );
    await tester.pump(const Duration(milliseconds: 2));
    work[1].complete(Uint8List.fromList(<int>[2]));
    await flushAsyncPreview(tester);

    expect(find.text('pdf:1 generation:1'), findsNothing);
    expect(find.text('pdf:2 generation:2'), findsOneWidget);
    expect(find.byKey(const ValueKey<int>(2)), findsOneWidget);
  });

  testWidgets('older completion cannot replace a newer result',
      (WidgetTester tester) async {
    final Completer<Uint8List> older = Completer<Uint8List>();
    final Completer<Uint8List> newer = Completer<Uint8List>();
    var call = 0;
    Future<Uint8List> generate(ResumeDraft _) {
      return call++ == 0 ? older.future : newer.future;
    }

    await tester.pumpWidget(
      previewHarness(draft: ResumeDraft.sample(), generator: generate),
    );
    await tester.pump(const Duration(milliseconds: 1));
    expect(call, 1);
    await tester.pumpWidget(
      previewHarness(
        draft: ResumeDraft.sample().copyWith(fullName: 'Newest'),
        generator: generate,
      ),
    );
    await tester.pump(const Duration(milliseconds: 2));
    expect(call, 2);

    newer.complete(Uint8List.fromList(<int>[9]));
    await flushAsyncPreview(tester);
    older.complete(Uint8List.fromList(<int>[3]));
    await flushAsyncPreview(tester);

    expect(find.text('pdf:9 generation:2'), findsOneWidget);
    expect(find.textContaining('pdf:3'), findsNothing);
  });

  testWidgets('failure keeps the last successful preview',
      (WidgetTester tester) async {
    var call = 0;
    Future<Uint8List> generate(ResumeDraft _) {
      if (call++ == 0)
        return Future<Uint8List>.value(Uint8List.fromList(<int>[4]));
      return Future<Uint8List>.error(StateError('generation failed'));
    }

    final ResumeDraft first = ResumeDraft.sample();

    await tester.pumpWidget(
      previewHarness(draft: first, generator: generate),
    );
    await flushAsyncPreview(tester);
    expect(find.text('pdf:4 generation:1'), findsOneWidget);

    await tester.pumpWidget(
      previewHarness(
        draft: first.copyWith(fullName: 'Fails'),
        generator: generate,
      ),
    );
    await tester.pump(const Duration(milliseconds: 2));
    await flushAsyncPreview(tester);

    expect(find.text('pdf:4 generation:1'), findsOneWidget);
    expect(
      find.text('Could not refresh the PDF. Your last preview is kept.'),
      findsOneWidget,
    );
  });

  testWidgets('disposal with pending work is safe',
      (WidgetTester tester) async {
    final Completer<Uint8List> pending = Completer<Uint8List>();

    await tester.pumpWidget(
      previewHarness(
        draft: ResumeDraft.sample(),
        generator: (_) => pending.future,
      ),
    );
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete(Uint8List.fromList(<int>[7]));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('template changes update bytes without losing field focus',
      (WidgetTester tester) async {
    final FocusNode focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    Future<Uint8List> generate(ResumeDraft draft) {
      return Future<Uint8List>.value(
        Uint8List.fromList(<int>[draft.templateId.index]),
      );
    }

    final ResumeDraft editorial = ResumeDraft.sample();

    await tester.pumpWidget(
      previewHarness(
        draft: editorial,
        generator: generate,
        focusNode: focusNode,
      ),
    );
    await tester.pump();
    await tester.tap(find.byType(TextField));
    expect(focusNode.hasFocus, isTrue);

    await tester.pumpWidget(
      previewHarness(
        draft: editorial.copyWith(templateId: ResumeTemplateId.graduate),
        generator: generate,
        focusNode: focusNode,
      ),
    );
    await tester.pump(const Duration(milliseconds: 2));
    await flushAsyncPreview(tester);

    expect(find.text('pdf:2 generation:2'), findsOneWidget);
    expect(focusNode.hasFocus, isTrue);
  });
}
