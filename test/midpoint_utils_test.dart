import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_polygon_editor/src/midpoint_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('calculateMidpoints', () {
    test('returns empty for fewer than 2 points', () {
      expect(calculateMidpoints(const [], closed: true), isEmpty);
      expect(
        calculateMidpoints(const [LatLng(10, 20)], closed: true),
        isEmpty,
      );
      expect(
        calculateMidpoints(const [LatLng(10, 20)], closed: false),
        isEmpty,
      );
    });

    test('2-point polygon mode returns 1 midpoint without duplication', () {
      final midpoints = calculateMidpoints(
        const [LatLng(0, 0), LatLng(0, 10)],
        closed: true,
      );
      expect(midpoints.length, 1);
      expect(midpoints.first.latitude, closeTo(0, 1e-6));
      expect(midpoints.first.longitude, closeTo(5, 1e-6));
    });

    test('2-point line mode returns 1 midpoint', () {
      final midpoints = calculateMidpoints(
        const [LatLng(0, 0), LatLng(0, 10)],
        closed: false,
      );
      expect(midpoints.length, 1);
    });

    test('3-point polygon returns 3 midpoints and line returns 2', () {
      const triangle = [
        LatLng(0, 0),
        LatLng(0, 10),
        LatLng(10, 5),
      ];
      expect(calculateMidpoints(triangle, closed: true).length, 3);
      expect(calculateMidpoints(triangle, closed: false).length, 2);
    });
  });

  group('calculateMidpoint projections & antimeridian', () {
    test('handles antimeridian crossing symmetrically at ±180', () {
      final mid = calculateMidpoint(
        const LatLng(0, 179),
        const LatLng(0, -179),
      );
      expect(mid.latitude, closeTo(0, 1e-6));
      expect(mid.longitude.abs(), closeTo(180, 1e-6));
    });

    test('handles asymmetric antimeridian crossing east-to-west', () {
      final mid = calculateMidpoint(
        const LatLng(10, 179),
        const LatLng(10, -177),
      );
      expect(mid.latitude, closeTo(10, 1e-5));
      expect(mid.longitude, closeTo(-179, 1e-5));
    });

    test('handles asymmetric antimeridian crossing west-to-east', () {
      final mid = calculateMidpoint(
        const LatLng(10, -179),
        const LatLng(10, 177),
      );
      expect(mid.latitude, closeTo(10, 1e-5));
      expect(mid.longitude, closeTo(179, 1e-5));
    });

    test('uses Web Mercator projection for large latitude spans', () {
      const start = LatLng(0, 0);
      const end = LatLng(70, 0);
      final mid = calculateMidpoint(start, end, crs: const Epsg3857());

      // In Web Mercator, projected midpoint of 0° and 70° is ~44.34°, not 35°.
      expect(mid.latitude, greaterThan(44.0));
      expect(mid.latitude, lessThan(45.0));
      expect(mid.longitude, closeTo(0, 1e-6));

      const mercator = Epsg3857();
      final y1 = mercator.projection.projectXY(start).$2;
      final y2 = mercator.projection.projectXY(end).$2;
      final yMid = mercator.projection.projectXY(mid).$2;
      expect(yMid, closeTo((y1 + y2) / 2, 1e-3));
    });

    test('supports Epsg4326 and CrsSimple', () {
      final mid4326 = calculateMidpoint(
        const LatLng(0, 179),
        const LatLng(0, -179),
        crs: const Epsg4326(),
      );
      expect(mid4326.longitude.abs(), closeTo(180, 1e-6));

      final midSimple = calculateMidpoint(
        const LatLng(0, 0),
        const LatLng(20, 40),
        crs: const CrsSimple(),
      );
      expect(midSimple.latitude, closeTo(10, 1e-6));
      expect(midSimple.longitude, closeTo(20, 1e-6));
    });
  });
}
