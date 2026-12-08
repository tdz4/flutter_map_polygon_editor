import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Computes the visual midpoint between [start] and [end] in the given [crs]
/// projection space, taking world-wrapping across the `±180°` antimeridian
/// into account.
LatLng calculateMidpoint(
  LatLng start,
  LatLng end, {
  Crs crs = const Epsg3857(),
}) {
  final projection = crs.projection;
  final (x1, y1) = projection.projectXY(start);
  var (x2, y2) = projection.projectXY(end);

  if (crs.replicatesWorldLongitude || crs.wrapLng != null) {
    final worldWidth = projection.getWorldWidth();
    if (worldWidth > 0) {
      final halfWorld = worldWidth / 2;
      if (x2 - x1 > halfWorld) {
        x2 -= worldWidth;
      } else if (x2 - x1 < -halfWorld) {
        x2 += worldWidth;
      }

      var midX = (x1 + x2) / 2;
      final midY = (y1 + y2) / 2;
      if (midX > halfWorld) {
        midX -= worldWidth;
      } else if (midX < -halfWorld) {
        midX += worldWidth;
      }
      return projection.unprojectXY(midX, midY);
    }
  }

  return projection.unprojectXY((x1 + x2) / 2, (y1 + y2) / 2);
}

/// Computes midpoints for consecutive segments of [points].
///
/// When [closed] is true and [points] has at least 3 vertices, includes the
/// closing segment from the last point back to the first point. For 2 points,
/// only a single midpoint between point 0 and point 1 is returned even when
/// [closed] is true, avoiding duplicate overlapping markers.
List<LatLng> calculateMidpoints(
  List<LatLng> points, {
  required bool closed,
  Crs crs = const Epsg3857(),
}) {
  if (points.length < 2) {
    return const <LatLng>[];
  }

  final isClosedPolygon = closed && points.length >= 3;
  final segmentCount = isClosedPolygon ? points.length : points.length - 1;

  return List<LatLng>.generate(
    segmentCount,
    (i) => calculateMidpoint(
      points[i],
      points[(i + 1) % points.length],
      crs: crs,
    ),
    growable: false,
  );
}
