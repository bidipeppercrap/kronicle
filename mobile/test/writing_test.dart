import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronicle/screens/editor_screen.dart';
import 'package:kronicle/screens/quick_capture.dart';
import 'package:kronicle/theme/theme.dart';
import 'package:kronicle/widgets/entity_tile.dart';

void main() {
  testWidgets(
    'capture starts with a name and preserves it when adding a note',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KronicleTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showQuickCapture(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Westford');
      await tester.tap(find.text('Add a note'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('Westford'), findsOneWidget);
    },
  );

  testWidgets(
    'Back requires confirmation before leaving a changed manuscript',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KronicleTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<bool>(builder: (_) => const EditorScreen()),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Skybridge');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved edits?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Skybridge'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    },
  );

  testWidgets('entity row fits narrow screens at large text size', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: KronicleTheme.dark(),
        home: const Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: 300,
              child: EntityTile(
                idOrSlug: 'westford',
                name: 'Westford and the other mountain villages',
                type: 'location',
                summary: 'A town at the foot of the pass.',
                status: 'rejected',
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
