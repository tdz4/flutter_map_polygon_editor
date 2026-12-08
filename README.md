# Flutter Map Polygon Editor

A polygon and polyline editor for Flutter Map applications. This package provides interactive editing functionality that allows users to create, edit, and manipulate polygons and polylines directly on maps.

## Demo

### Polygon Editing
![Polygon Editor Demo](assets/polygon-optimized.gif)

### Polyline Editing
![Polyline Editor Demo](assets/polyline-optimized.gif)

## Installation

Add this to your package's `pubspec.yaml` file:

```yaml
dependencies:
  flutter_map_polygon_editor: ^0.1.2
  flutter_map: ^8.1.1
  latlong2: ^0.9.1
```

Then run:

```bash
flutter pub get
```

## Quick Start

```dart
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart';
import 'package:latlong2/latlong.dart';

class MapWithEditor extends StatefulWidget {
  const MapWithEditor({super.key});

  @override
  State<MapWithEditor> createState() => _MapWithEditorState();
}

class _MapWithEditorState extends State<MapWithEditor> {
  late final PolygonEditorController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PolygonEditorController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FlutterMap(
        options: MapOptions(
          initialCenter: const LatLng(51.5074, -0.1278),
          initialZoom: 10,
          onLongPress: (tapPosition, point) {
            _controller.addPoint(point);
          },
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.app',
          ),
          PolygonEditor(
            controller: _controller,
            style: PolygonEditorStyle(
              borderColor: Colors.blue,
              fillColor: Colors.blue.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }
}
```

## Usage

### Basic Setup

1. **Create a controller** (optionally with initial `mode` and `points`):
```dart
final controller = PolygonEditorController(
  mode: PolygonEditorMode.polygon,
  points: [
    const LatLng(51.5, -0.1),
    const LatLng(51.51, -0.09),
    const LatLng(51.5, -0.08),
  ],
);
```

2. **Add the editor to your map**:
```dart
PolygonEditor(
  controller: controller,
)
```

3. **Don't forget to dispose**:
```dart
@override
void dispose() {
  controller.dispose();
  super.dispose();
}
```

### Controller Operations

```dart
// Add points programmatically
controller.addPoint(const LatLng(51.5074, -0.1278));

// Switch between modes
controller.setMode(PolygonEditorMode.line);
controller.setMode(PolygonEditorMode.polygon);

// Get current points (unmodifiable view)
final List<LatLng> points = controller.points;

// Clear all points
controller.clear();

// Listen to changes (skip expensive work while dragging)
controller.addListener(() {
  if (!controller.isDragging) {
    debugPrint('Points updated: ${controller.points.length}');
  }
});
```

### Customization

#### Custom Styling

```dart
PolygonEditor(
  controller: controller,
  style: PolygonEditorStyle(
    borderWidth: 3.0,
    borderColor: Colors.red,
    fillColor: Colors.red.withValues(alpha: 0.2),
    pointSize: const Size(24, 24),
    midpointSize: const Size(20, 20),
    minTouchTargetSize: 48.0,
  ),
)
```

#### Custom Markers

Marker sizes are controlled by `PolygonEditorStyle.pointSize` and `PolygonEditorStyle.midpointSize` so that the layout and touch target wrapper stay aligned with your widget's visual size:

```dart
PolygonEditor(
  controller: controller,
  style: const PolygonEditorStyle(
    pointSize: Size(20, 20),
    midpointSize: Size(16, 16),
  ),
  pointBuilder: (context, position, isDragging) {
    return Container(
      decoration: BoxDecoration(
        color: isDragging ? Colors.red : Colors.blue,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    );
  },
  midpointBuilder: (context, position, isDragging) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.green,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.add, size: 12, color: Colors.white),
    );
  },
)
```

#### Performance Tuning

`throttleDuration` throttles both vertex and midpoint drag updates (`16ms` by default). Set `Duration.zero` to disable throttling for immediate updates on every pointer move:

```dart
PolygonEditor(
  controller: controller,
  throttleDuration: const Duration(milliseconds: 16), // ~60 FPS (default)
)
```

```dart
PolygonEditor(
  controller: controller,
  throttleDuration: Duration.zero, // Disable throttling
)
```

### User Interactions

Built-in interactions on `PolygonEditor`:
- **Drag point**: Move an existing vertex
- **Long press point**: Remove a vertex
- **Drag midpoint**: Insert a new vertex at that position

Map-level interactions wired via `MapOptions` (as shown in the Quick Start):
- **Long press map**: Call `controller.addPoint(point)` in `MapOptions.onLongPress` to append a new vertex

## API Reference

### PolygonEditor

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `controller` | `PolygonEditorController` | required | Manages vertices, mode, and drag state |
| `pointBuilder` | `Widget Function(BuildContext, LatLng, bool)?` | `null` (`defaultPointBuilder`) | Custom builder for vertex markers |
| `midpointBuilder` | `Widget Function(BuildContext, LatLng, bool)?` | `null` (`defaultMidpointBuilder`) | Custom builder for midpoint markers |
| `style` | `PolygonEditorStyle` | `const PolygonEditorStyle()` | Visual styling and marker/touch sizes |
| `throttleDuration` | `Duration` | `const Duration(milliseconds: 16)` | Throttle interval for vertex and midpoint drag updates |

### PolygonEditorController

| Member | Type / Signature | Description |
|--------|------------------|-------------|
| `PolygonEditorController({mode, points})` | Constructor | Creates a controller with optional initial `mode` (`polygon`) and `points` |
| `points` | `List<LatLng>` (`UnmodifiableListView`) | Unmodifiable view of the current vertices |
| `mode` | `PolygonEditorMode` | Current editing mode (`polygon` or `line`) |
| `isDragging` | `bool` | Whether a vertex or midpoint is currently being dragged |
| `addPoint(LatLng point)` | `void` | Appends a point to the end of the list |
| `insertPoint(int index, LatLng point)` | `void` | Inserts a point at the specified index |
| `updatePoint(int index, LatLng point)` | `void` | Updates an existing point (no-op if unchanged) |
| `removePoint(int index)` | `LatLng?` | Removes and returns the point at `index`, or `null` if out of bounds |
| `removeLast()` | `LatLng?` | Removes and returns the last point, or `null` if empty |
| `clear()` | `void` | Removes all points (no-op if already empty) |
| `setPoints(List<LatLng> points)` | `void` | Replaces all points with a defensive copy (no-op if equal) |
| `setMode(PolygonEditorMode mode)` | `void` | Switches between `polygon` and `line` modes |

### PolygonEditorStyle

Supports `copyWith(...)`, value equality (`==` / `hashCode`), and `toString()`.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `borderWidth` | `double` | `2.0` | Width of the border stroke |
| `borderColor` | `Color` | `Colors.red` | Color of the border stroke |
| `fillColor` | `Color` | `Color(0x80FF0000)` | Fill color for polygons (ignored in line mode) |
| `pointSize` | `Size` | `Size(24, 24)` | Visual size of point markers |
| `midpointSize` | `Size` | `Size(20, 20)` | Visual size of midpoint markers |
| `minTouchTargetSize` | `double` | `48.0` | Minimum logical-pixel hit target size around markers (`0` matches visual size) |

### Default Markers

- `DefaultPointMarker({required bool isDragging, Color color = Colors.blue, Color? draggingColor, Color borderColor = Colors.white})`
- `DefaultMidpointMarker({required bool isDragging, Color color = Colors.green, Color? draggingColor, Color borderColor = Colors.white, Color iconColor = Colors.white})`

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
