import 'package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart';
import 'package:flutter_map_polygon_editor/polygon_editor.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('PolygonEditorController', () {
    late PolygonEditorController controller;

    setUp(() {
      controller = PolygonEditorController();
    });

    tearDown(() {
      controller.dispose();
    });

    test('initial state is correct', () {
      expect(controller.points, isEmpty);
      expect(controller.mode, PolygonEditorMode.polygon);
      expect(controller.isDragging, isFalse);
    });

    test('can be created with line mode and initial points', () {
      final initial = [
        const LatLng(51.5, -0.1),
        const LatLng(51.51, -0.09),
      ];
      final lineController = PolygonEditorController(
        mode: PolygonEditorMode.line,
        points: initial,
      );
      initial.add(const LatLng(51.52, -0.08));

      expect(lineController.mode, PolygonEditorMode.line);
      expect(lineController.points.length, 2);
      lineController.dispose();
    });

    test('backwards-compatible barrel exports the same types', () {
      final legacyController = legacy.PolygonEditorController();
      expect(legacyController, isA<PolygonEditorController>());
      legacyController.dispose();
    });

    test('points getter returns an unmodifiable list view', () {
      controller.addPoint(const LatLng(51.5074, -0.1278));

      expect(
        () => controller.points.add(const LatLng(0, 0)),
        throwsUnsupportedError,
      );
      expect(() => controller.points.clear(), throwsUnsupportedError);
      expect(
        () => controller.points[0] = const LatLng(0, 0),
        throwsUnsupportedError,
      );
    });

    test('addPoint appends point and notifies listeners', () {
      var notifications = 0;
      controller.addListener(() => notifications++);

      const p1 = LatLng(51.5, -0.1);
      const p2 = LatLng(51.51, -0.09);
      controller.addPoint(p1);
      controller.addPoint(p2);

      expect(controller.points, [p1, p2]);
      expect(notifications, 2);
    });

    test('insertPoint inserts at valid indices and notifies listeners', () {
      var notifications = 0;
      controller.addListener(() => notifications++);

      const p0 = LatLng(51.5, -0.1);
      const p1 = LatLng(51.51, -0.09);
      const p2 = LatLng(51.52, -0.08);
      controller.insertPoint(0, p0);
      controller.insertPoint(1, p2);
      controller.insertPoint(1, p1);

      expect(controller.points, [p0, p1, p2]);
      expect(notifications, 3);
    });

    test('updatePoint updates coordinate and skips no-op notifications', () {
      const p0 = LatLng(51.5, -0.1);
      const p1 = LatLng(51.51, -0.09);
      controller.addPoint(p0);

      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.updatePoint(0, const LatLng(51.5, -0.1));
      expect(notifications, 0);

      controller.updatePoint(0, p1);
      expect(controller.points, [p1]);
      expect(notifications, 1);
    });

    test('removePoint returns removed point and notifies listeners', () {
      const p0 = LatLng(51.5, -0.1);
      const p1 = LatLng(51.51, -0.09);
      controller.setPoints([p0, p1]);

      var notifications = 0;
      controller.addListener(() => notifications++);

      final removed = controller.removePoint(0);
      expect(removed, p0);
      expect(controller.points, [p1]);
      expect(notifications, 1);

      expect(controller.removePoint(99), isNull);
      expect(notifications, 1);
    });

    test('removeLast removes and returns last point when non-empty', () {
      const p0 = LatLng(51.5, -0.1);
      const p1 = LatLng(51.51, -0.09);
      controller.setPoints([p0, p1]);

      var notifications = 0;
      controller.addListener(() => notifications++);

      expect(controller.removeLast(), p1);
      expect(controller.points, [p0]);
      expect(notifications, 1);
    });

    test('removeLast returns null without notifying when empty', () {
      var notifications = 0;
      controller.addListener(() => notifications++);

      final removed = controller.removeLast();
      expect(removed, isNull);
      expect(controller.points, isEmpty);
      expect(notifications, 0);
    });

    test('clear empties points and is a no-op when already empty', () {
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.clear();
      expect(notifications, 0);

      controller.addPoint(const LatLng(51.5, -0.1));
      expect(notifications, 1);

      controller.clear();
      expect(controller.points, isEmpty);
      expect(notifications, 2);

      controller.clear();
      expect(notifications, 2);
    });

    test('ignores invalid indices without notifying', () {
      const point = LatLng(51.5074, -0.1278);
      controller.addPoint(point);

      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.insertPoint(-1, const LatLng(0, 0));
      controller.insertPoint(5, const LatLng(0, 0));
      controller.updatePoint(-1, const LatLng(0, 0));
      controller.updatePoint(5, const LatLng(0, 0));
      expect(controller.removePoint(-1), isNull);
      expect(controller.removePoint(5), isNull);

      expect(controller.points, [point]);
      expect(notifications, 0);
    });

    test('setPoints creates defensive copy and skips equal lists', () {
      final originalPoints = [const LatLng(51.5074, -0.1278)];
      controller.setPoints(originalPoints);

      originalPoints.add(const LatLng(51.5174, -0.1178));
      expect(controller.points.length, 1);

      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setPoints([const LatLng(51.5074, -0.1278)]);
      expect(notifications, 0);

      controller.setPoints([const LatLng(52.0, 0.0)]);
      expect(notifications, 1);
      expect(controller.points, [const LatLng(52.0, 0.0)]);
    });

    test('setMode notifies only when mode changes', () {
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setMode(PolygonEditorMode.polygon);
      expect(notifications, 0);

      controller.setMode(PolygonEditorMode.line);
      expect(controller.mode, PolygonEditorMode.line);
      expect(notifications, 1);

      controller.setMode(PolygonEditorMode.polygon);
      expect(controller.mode, PolygonEditorMode.polygon);
      expect(notifications, 2);
    });
  });
}
