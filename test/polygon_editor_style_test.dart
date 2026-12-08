import 'package:flutter/material.dart';
import 'package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PolygonEditorStyle', () {
    test('has expected defaults', () {
      const style = PolygonEditorStyle();
      expect(style.borderWidth, 2.0);
      expect(style.borderColor, Colors.red);
      expect(style.fillColor, const Color(0x80FF0000));
      expect(style.pointSize, const Size(24, 24));
      expect(style.midpointSize, const Size(20, 20));
      expect(style.minTouchTargetSize, 48.0);
    });

    test('copyWith overrides only provided fields', () {
      const original = PolygonEditorStyle();
      final updated = original.copyWith(
        borderWidth: 4.0,
        borderColor: Colors.blue,
        minTouchTargetSize: 32.0,
      );

      expect(updated.borderWidth, 4.0);
      expect(updated.borderColor, Colors.blue);
      expect(updated.fillColor, original.fillColor);
      expect(updated.pointSize, original.pointSize);
      expect(updated.midpointSize, original.midpointSize);
      expect(updated.minTouchTargetSize, 32.0);
    });

    test('equality, hashCode, and toString work properly', () {
      const a = PolygonEditorStyle(borderWidth: 3.0);
      const b = PolygonEditorStyle(borderWidth: 3.0);
      const c = PolygonEditorStyle(borderWidth: 5.0);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a.toString(), contains('PolygonEditorStyle'));
      expect(a.toString(), contains('borderWidth: 3.0'));
    });

    test('validates non-negative assertions', () {
      expect(
        () => PolygonEditorStyle(borderWidth: -1),
        throwsAssertionError,
      );
      expect(
        () => PolygonEditorStyle(minTouchTargetSize: -1),
        throwsAssertionError,
      );
    });
  });
}
