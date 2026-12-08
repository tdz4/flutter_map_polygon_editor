import 'package:flutter/material.dart';
import 'package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DefaultPointMarker', () {
    testWidgets('uses default blue colors and supports custom colors', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox.square(
              dimension: 24,
              child: DefaultPointMarker(isDragging: false),
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(find.byType(Container));
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, Colors.blue);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox.square(
              dimension: 24,
              child: DefaultPointMarker(
                isDragging: true,
                color: Colors.purple,
                draggingColor: Colors.orange,
                borderColor: Colors.black,
              ),
            ),
          ),
        ),
      );

      final updated = tester.widget<Container>(find.byType(Container));
      final updatedDecoration = updated.decoration! as BoxDecoration;
      expect(updatedDecoration.color, Colors.orange);
      expect((updatedDecoration.border! as Border).top.color, Colors.black);
    });
  });

  group('DefaultMidpointMarker', () {
    testWidgets('scales plus icon cleanly across small and large sizes', (
      tester,
    ) async {
      for (final dimension in [10.0, 20.0, 48.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox.square(
                dimension: dimension,
                child: const DefaultMidpointMarker(isDragging: false),
              ),
            ),
          ),
        );

        final icon = tester.widget<Icon>(find.byIcon(Icons.add));
        final innerSide = dimension - 4.0; // 2px border on each side
        expect(icon.size, closeTo(innerSide * 0.75, 1e-6));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('supports custom colors and dragging state', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox.square(
              dimension: 20,
              child: DefaultMidpointMarker(
                isDragging: true,
                color: Colors.teal,
                draggingColor: Colors.amber,
                borderColor: Colors.black,
                iconColor: Colors.red,
              ),
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(find.byType(Container));
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, Colors.amber);
      expect((decoration.border! as Border).top.color, Colors.black);

      final icon = tester.widget<Icon>(find.byIcon(Icons.add));
      expect(icon.color, Colors.red);
    });
  });
}
