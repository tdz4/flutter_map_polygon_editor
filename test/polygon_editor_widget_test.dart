import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_dragmarker/flutter_map_dragmarker.dart';
import 'package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

Widget _buildTestMap({
  required PolygonEditorController controller,
  PolygonEditorStyle style = const PolygonEditorStyle(),
  Duration throttleDuration = const Duration(milliseconds: 16),
  Crs crs = const Epsg3857(),
}) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 400,
        height: 400,
        child: FlutterMap(
          options: MapOptions(
            crs: crs,
            initialCenter: const LatLng(0, 0),
            initialZoom: 5,
          ),
          children: [
            PolygonEditor(
              controller: controller,
              style: style,
              throttleDuration: throttleDuration,
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  group('PolygonEditor widget', () {
    testWidgets('renders empty when controller has no points', (tester) async {
      final controller = PolygonEditorController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(_buildTestMap(controller: controller));

      expect(find.byType(DefaultPointMarker), findsNothing);
      expect(find.byType(DefaultMidpointMarker), findsNothing);
      expect(find.byType(PolygonLayer), findsNothing);
      expect(find.byType(PolylineLayer), findsNothing);
    });

    testWidgets('renders 1 point without shape layer or midpoints', (
      tester,
    ) async {
      final controller = PolygonEditorController(
        points: const [LatLng(0, 0)],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(_buildTestMap(controller: controller));

      expect(find.byType(DefaultPointMarker), findsOneWidget);
      expect(find.byType(DefaultMidpointMarker), findsNothing);
      expect(find.byType(PolygonLayer), findsNothing);
    });

    testWidgets('2-point polygon mode renders 1 midpoint marker', (
      tester,
    ) async {
      final controller = PolygonEditorController(
        mode: PolygonEditorMode.polygon,
        points: const [LatLng(0, -2), LatLng(0, 2)],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(_buildTestMap(controller: controller));

      expect(find.byType(DefaultPointMarker), findsNWidgets(2));
      expect(find.byType(DefaultMidpointMarker), findsOneWidget);
    });

    testWidgets('passes exact N vertices to PolygonLayer and PolylineLayer', (
      tester,
    ) async {
      final controller = PolygonEditorController(
        mode: PolygonEditorMode.polygon,
        points: const [LatLng(0, -2), LatLng(0, 2), LatLng(2, 0)],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(_buildTestMap(controller: controller));

      final polygonLayer = tester.widget<PolygonLayer>(
        find.byType(PolygonLayer),
      );
      expect(polygonLayer.polygons.single.points.length, 3);
      expect(find.byType(DefaultMidpointMarker), findsNWidgets(3));

      controller.setMode(PolygonEditorMode.line);
      await tester.pump();

      final polylineLayer = tester.widget<PolylineLayer>(
        find.byType(PolylineLayer),
      );
      expect(polylineLayer.polylines.single.points.length, 3);
      expect(find.byType(DefaultMidpointMarker), findsNWidgets(2));
    });

    testWidgets('didUpdateWidget swaps controller cleanly', (tester) async {
      final controllerA = PolygonEditorController(
        points: const [LatLng(0, -2), LatLng(0, 2)],
      );
      final controllerB = PolygonEditorController(
        points: const [LatLng(0, -2), LatLng(0, 2), LatLng(2, 0)],
      );
      addTearDown(controllerA.dispose);
      addTearDown(controllerB.dispose);

      await tester.pumpWidget(_buildTestMap(controller: controllerA));
      expect(find.byType(DefaultPointMarker), findsNWidgets(2));

      await tester.pumpWidget(_buildTestMap(controller: controllerB));
      expect(find.byType(DefaultPointMarker), findsNWidgets(3));

      // Mutating old controller must not affect the mounted editor.
      controllerA.clear();
      await tester.pump();
      expect(find.byType(DefaultPointMarker), findsNWidgets(3));

      // Mutating new controller updates the editor.
      controllerB.addPoint(const LatLng(-2, 0));
      await tester.pump();
      expect(find.byType(DefaultPointMarker), findsNWidgets(4));
    });

    testWidgets('enforces minTouchTargetSize around smaller visual markers', (
      tester,
    ) async {
      final controller = PolygonEditorController(
        points: const [LatLng(0, -2), LatLng(0, 2)],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _buildTestMap(
          controller: controller,
          style: const PolygonEditorStyle(
            pointSize: Size(24, 24),
            midpointSize: Size(20, 20),
            minTouchTargetSize: 48.0,
          ),
        ),
      );

      final pointRender = tester.getSize(find.byType(DefaultPointMarker).first);
      expect(pointRender, const Size(24, 24));

      final midpointRender = tester.getSize(
        find.byType(DefaultMidpointMarker).first,
      );
      expect(midpointRender, const Size(20, 20));

      final dragWidgets = tester
          .widgetList<DragMarkerWidget>(find.byType(DragMarkerWidget))
          .toList();
      expect(dragWidgets.every((w) => w.marker.size == const Size(48, 48)), isTrue);
    });

    testWidgets('preserves stable keys across vertex insertion and removal', (
      tester,
    ) async {
      final controller = PolygonEditorController(
        points: const [LatLng(0, -2), LatLng(0, 2), LatLng(2, 0)],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(_buildTestMap(controller: controller));

      final initialKeys = tester
          .widgetList<DragMarkerWidget>(find.byType(DragMarkerWidget))
          .where(
            (w) => (w.key! as ValueKey<String>).value.startsWith('point_'),
          )
          .map((w) => w.key)
          .toList();
      expect(initialKeys.length, 3);

      controller.insertPoint(0, const LatLng(-2, 0));
      await tester.pump();

      final afterInsertKeys = tester
          .widgetList<DragMarkerWidget>(find.byType(DragMarkerWidget))
          .where(
            (w) => (w.key! as ValueKey<String>).value.startsWith('point_'),
          )
          .map((w) => w.key)
          .toList();
      expect(afterInsertKeys.length, 4);
      expect(afterInsertKeys.sublist(1), equals(initialKeys));

      controller.removePoint(0);
      await tester.pump();

      final afterRemoveKeys = tester
          .widgetList<DragMarkerWidget>(find.byType(DragMarkerWidget))
          .where(
            (w) => (w.key! as ValueKey<String>).value.startsWith('point_'),
          )
          .map((w) => w.key)
          .toList();
      expect(afterRemoveKeys, equals(initialKeys));
    });

    testWidgets('long-press on point marker removes it', (tester) async {
      final controller = PolygonEditorController(
        points: const [LatLng(0, -2), LatLng(0, 2), LatLng(2, 0)],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(_buildTestMap(controller: controller));

      await tester.longPress(find.byType(DefaultPointMarker).first);
      await tester.pump();

      expect(controller.points.length, 2);
      expect(find.byType(DefaultPointMarker), findsNWidgets(2));
    });

    testWidgets(
      'vertex drag hides midpoints, throttles updates, and commits on drag end',
      (tester) async {
        final controller = PolygonEditorController(
          points: const [LatLng(0, -2), LatLng(0, 2), LatLng(2, 0)],
        );
        addTearDown(controller.dispose);

        var listenerCount = 0;
        var sawDraggingTrue = false;
        controller.addListener(() {
          listenerCount++;
          if (controller.isDragging) {
            sawDraggingTrue = true;
          }
        });

        await tester.pumpWidget(
          _buildTestMap(
            controller: controller,
            throttleDuration: const Duration(milliseconds: 50),
          ),
        );

        final markerCenter = tester.getCenter(
          find.byType(DefaultPointMarker).first,
        );
        final gesture = await tester.startGesture(markerCenter);
        await tester.pump(const Duration(milliseconds: 10));
        await gesture.moveBy(const Offset(10, 0));
        await tester.pump(const Duration(milliseconds: 10));
        // Rapid moves inside 50ms throttle window.
        await gesture.moveBy(const Offset(15, 0));
        await tester.pump(const Duration(milliseconds: 10));
        await gesture.moveBy(const Offset(15, 0));
        await tester.pump(const Duration(milliseconds: 10));

        expect(controller.isDragging, isTrue);
        expect(sawDraggingTrue, isTrue);
        expect(find.byType(DefaultMidpointMarker), findsNothing);
        // Should not have notified for every raw move inside throttle window.
        final midDragNotifications = listenerCount;
        expect(midDragNotifications, lessThanOrEqualTo(2));

        await gesture.up();
        await tester.pump();

        expect(controller.isDragging, isFalse);
        expect(find.byType(DefaultMidpointMarker), findsNWidgets(3));
        expect(controller.points.first.longitude, greaterThan(-2));
      },
    );

    testWidgets(
      'midpoint drag splices preview vertex and inserts point on drag end',
      (tester) async {
        final controller = PolygonEditorController(
          mode: PolygonEditorMode.line,
          points: const [LatLng(0, -2), LatLng(0, 2)],
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _buildTestMap(
            controller: controller,
            throttleDuration: Duration.zero,
          ),
        );

        final midCenter = tester.getCenter(
          find.byType(DefaultMidpointMarker).first,
        );
        final gesture = await tester.startGesture(midCenter);
        await tester.pump();
        await gesture.moveBy(const Offset(0, -25));
        await tester.pump();
        await gesture.moveBy(const Offset(0, -15));
        await tester.pump();

        expect(controller.isDragging, isTrue);
        expect(controller.points.length, 2);
        final previewLine = tester.widget<PolylineLayer>(
          find.byType(PolylineLayer),
        );
        expect(previewLine.polylines.single.points.length, 3);

        await gesture.up();
        await tester.pump();

        expect(controller.isDragging, isFalse);
        expect(controller.points.length, 3);
        expect(find.byType(DefaultPointMarker), findsNWidgets(3));
        expect(find.byType(DefaultMidpointMarker), findsNWidgets(2));
      },
    );

    testWidgets(
      'external clear() mid-drag cancels drag and leaves clean state',
      (tester) async {
        final controller = PolygonEditorController(
          mode: PolygonEditorMode.line,
          points: const [LatLng(0, -2), LatLng(0, 2)],
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _buildTestMap(
            controller: controller,
            throttleDuration: Duration.zero,
          ),
        );

        final pointCenter = tester.getCenter(
          find.byType(DefaultPointMarker).first,
        );
        final gesture = await tester.startGesture(pointCenter);
        await tester.pump();
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();

        expect(controller.isDragging, isTrue);
        expect(find.byType(DefaultMidpointMarker), findsNothing);

        controller.clear();
        await tester.pump();

        expect(controller.isDragging, isFalse);
        expect(controller.points, isEmpty);

        // Re-adding points afterwards must still show midpoints properly.
        controller.setPoints(const [LatLng(0, -2), LatLng(0, 2)]);
        await tester.pump();
        expect(find.byType(DefaultMidpointMarker), findsOneWidget);

        await gesture.cancel();
        await tester.pump();
      },
    );

    testWidgets(
      'PointerCancelEvent during point drag reverts point and restores midpoints',
      (tester) async {
        final controller = PolygonEditorController(
          points: const [LatLng(0, -2), LatLng(0, 2), LatLng(2, 0)],
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _buildTestMap(
            controller: controller,
            throttleDuration: Duration.zero,
          ),
        );

        final originalPoint = controller.points.first;
        final pointCenter = tester.getCenter(
          find.byType(DefaultPointMarker).first,
        );
        final gesture = await tester.startGesture(pointCenter);
        await tester.pump();
        await gesture.moveBy(const Offset(25, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(15, 0));
        await tester.pump();

        expect(controller.isDragging, isTrue);
        expect(find.byType(DefaultMidpointMarker), findsNothing);
        expect(controller.points.first, isNot(originalPoint));

        await gesture.cancel();
        await tester.pump();

        expect(controller.isDragging, isFalse);
        expect(controller.points.first, originalPoint);
        expect(find.byType(DefaultMidpointMarker), findsNWidgets(3));
      },
    );

    testWidgets(
      'PointerCancelEvent during midpoint drag removes phantom preview vertex',
      (tester) async {
        final controller = PolygonEditorController(
          mode: PolygonEditorMode.line,
          points: const [LatLng(0, -2), LatLng(0, 2)],
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _buildTestMap(
            controller: controller,
            throttleDuration: Duration.zero,
          ),
        );

        final midCenter = tester.getCenter(
          find.byType(DefaultMidpointMarker).first,
        );
        final gesture = await tester.startGesture(midCenter);
        await tester.pump();
        await gesture.moveBy(const Offset(0, -25));
        await tester.pump();
        await gesture.moveBy(const Offset(0, -15));
        await tester.pump();

        expect(controller.isDragging, isTrue);
        expect(
          tester
              .widget<PolylineLayer>(find.byType(PolylineLayer))
              .polylines
              .single
              .points
              .length,
          3,
        );

        await gesture.cancel();
        await tester.pump();

        expect(controller.isDragging, isFalse);
        expect(controller.points.length, 2);
        expect(
          tester
              .widget<PolylineLayer>(find.byType(PolylineLayer))
              .polylines
              .single
              .points
              .length,
          2,
        );
      },
    );
  });
}
