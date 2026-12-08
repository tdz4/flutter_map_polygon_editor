# Changelog

## [0.2.0] - 2026-12-08

### Breaking Changes

- `PolygonEditorController.points` now returns an `UnmodifiableListView<LatLng>` instead of a mutable list; mutate points through controller methods (`addPoint`, `insertPoint`, `updatePoint`, `removePoint`, `removeLast`, `clear`, `setPoints`).
- Moved internal implementation files from `lib/polygon_editor/` into private `lib/src/`. Import `package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart` (or continue using the backwards-compatible `package:flutter_map_polygon_editor/polygon_editor.dart` re-export).
- `PolygonEditorController.clear()`, `updatePoint()`, and `setPoints()` no longer notify listeners when state is unchanged.

### Added

- Standard package entry point `package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart` (with `package:flutter_map_polygon_editor/polygon_editor.dart` preserved as a backwards-compatible re-export).
- Optional initial `points` parameter on `PolygonEditorController` constructor and `isDragging` getter to distinguish active drags from committed updates.
- `minTouchTargetSize` property (default `48.0`), `@immutable`, `==`, `hashCode`, and `toString()` on `PolygonEditorStyle`.
- Optional color customization parameters on `DefaultPointMarker` (`color`, `draggingColor`, `borderColor`) and `DefaultMidpointMarker` (`color`, `draggingColor`, `borderColor`, `iconColor`).
- `issue_tracker`, `topics`, and `screenshots` metadata in `pubspec.yaml`.
- Comprehensive unit and widget test suite covering controller operations, midpoint projection and antimeridian geometry, styling, default markers, and drag/cancellation interactions.

### Changed

- `PolygonEditorController.removePoint(int index)` now returns the removed `LatLng?` (matching `removeLast()`).
- `PolygonEditor` now renders exact $N$ vertices when idle (splicing a single preview vertex only during active midpoint drags) and computes midpoints in CRS projection space with `±180°` antimeridian wrapping.
- `throttleDuration` now throttles both vertex and midpoint drag updates without rebuilding `DragMarkers` or recalculating hidden midpoints on every pointer move.
- Marker keys now use stable vertex and segment identities instead of list indices.
- `DefaultMidpointMarker`'s plus icon scales proportionally with `midpointSize`.
- Enabled strict analyzer checks (`strict-casts`, `strict-inference`, `strict-raw-types`) and untracked root `pubspec.lock`.

### Fixed

- Added `didUpdateWidget` to `PolygonEditor` so swapping controllers properly detaches the old listener and subscribes to the new one.
- Handled drag gesture cancellations (`PointerCancelEvent`) and mid-drag external mutations (`clear()`, `setPoints()`) so midpoints do not stay stuck hidden and uncommitted preview vertices are cleared.
- Eliminated duplicate overlapping midpoint markers in 2-point `polygon` mode.
- Removed redundant `setState()` call inside `initState()`.
- Fixed `README.md` install version, replaced deprecated `Color.withOpacity()` with `.withValues(alpha: ...)`, fixed doc example lints and `TileLayer` `userAgentPackageName`, and updated API documentation.

## [0.1.2] - 2025-07-10

### Added

- Customizable marker sizes via `pointSize` and `midpointSize` properties in `PolygonEditorStyle`
- `copyWith` method to `PolygonEditorStyle` for flexible style variations

### Changed

- Default marker builders now fill available space instead of using hardcoded sizes
- Marker sizing is now controlled through the style system for better consistency

## [0.1.1] - 2025-07-10

### Changed

- Lower Dart SDK requirement from ^3.8.1 to >=3.6.0 <4.0.0
- Add Flutter version requirement >=3.27.0 to align with flutter_map dependencies
- Add demo GIFs showing polygon and polyline editing functionality

### Fixed

- SDK version compatibility issues reported in #1

## [0.1.0] - 2025-07-07

### Added

- Initial release of flutter_map_polygon_editor