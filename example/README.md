# Polygon Editor Example

Interactive demo application for [`flutter_map_polygon_editor`](../README.md).

## Features Demonstrated

- Pre-populated initial polygon via `PolygonEditorController(points: ...)`
- Adding points via `MapOptions.onLongPress`
- Dragging vertex markers to reposition points and midpoint markers to insert vertices
- Removing points on marker long-press and undoing the last point via `controller.removeLast()`
- Switching between `PolygonEditorMode.polygon` and `PolygonEditorMode.line`
- Live `controller.isDragging` status and custom `PolygonEditorStyle` configuration

## Running the Example

```bash
cd example
flutter pub get
flutter run
```
