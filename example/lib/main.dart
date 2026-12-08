import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart';
import 'package:latlong2/latlong.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Polygon Editor Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const PolygonEditorExample(),
    );
  }
}

class PolygonEditorExample extends StatefulWidget {
  const PolygonEditorExample({super.key});

  @override
  State<PolygonEditorExample> createState() => _PolygonEditorExampleState();
}

class _PolygonEditorExampleState extends State<PolygonEditorExample> {
  final PolygonEditorController _controller = PolygonEditorController(
    points: const [
      LatLng(51.52, -0.16),
      LatLng(51.52, -0.09),
      LatLng(51.49, -0.125),
    ],
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: const LatLng(51.5074, -0.1278), // London
              initialZoom: 12,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
              onLongPress: (tapPosition, point) {
                _controller.addPoint(point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.flutter_map_polygon_editor',
              ),
              PolygonEditor(
                controller: _controller,
                style: PolygonEditorStyle(
                  borderWidth: 2.5,
                  borderColor: Colors.blue,
                  fillColor: Colors.blue.withValues(alpha: 0.25),
                  pointSize: const Size(24, 24),
                  midpointSize: const Size(20, 20),
                  minTouchTargetSize: 48.0,
                ),
              ),
            ],
          ),

          // Floating action controls
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ListenableBuilder(
                  listenable: _controller,
                  builder: (context, child) {
                    final isPolygon =
                        _controller.mode == PolygonEditorMode.polygon;
                    final hasPoints = _controller.points.isNotEmpty;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FloatingActionButton(
                          heroTag: 'mode_toggle',
                          onPressed: () {
                            _controller.setMode(
                              isPolygon
                                  ? PolygonEditorMode.line
                                  : PolygonEditorMode.polygon,
                            );
                          },
                          tooltip: isPolygon
                              ? 'Switch to Line Mode'
                              : 'Switch to Polygon Mode',
                          child: Icon(
                            isPolygon
                                ? Icons.polyline
                                : Icons.rectangle_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FloatingActionButton(
                          heroTag: 'undo_last',
                          onPressed: hasPoints ? _controller.removeLast : null,
                          tooltip: 'Undo last point',
                          backgroundColor:
                              hasPoints ? null : Colors.grey.shade300,
                          foregroundColor:
                              hasPoints ? null : Colors.grey.shade500,
                          child: const Icon(Icons.undo),
                        ),
                        const SizedBox(height: 12),
                        FloatingActionButton(
                          heroTag: 'clear',
                          onPressed: hasPoints ? _controller.clear : null,
                          tooltip: 'Clear all points',
                          backgroundColor:
                              hasPoints ? Colors.red : Colors.grey.shade300,
                          foregroundColor:
                              hasPoints ? Colors.white : Colors.grey.shade500,
                          child: const Icon(Icons.clear),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),

          // Bottom status & instructions overlay
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ListenableBuilder(
                  listenable: _controller,
                  builder: (context, child) {
                    final isDragging = _controller.isDragging;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            _buildInfoChip(
                              'Mode',
                              _controller.mode.name.toUpperCase(),
                              Icons.edit_location,
                            ),
                            _buildInfoChip(
                              'Points',
                              '${_controller.points.length}',
                              Icons.place,
                            ),
                            _buildInfoChip(
                              'Status',
                              isDragging ? 'DRAGGING' : 'IDLE',
                              isDragging
                                  ? Icons.pan_tool_alt
                                  : Icons.check_circle_outline,
                              color: isDragging ? Colors.orange : Colors.blue,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Long press map to add • Drag points to move • '
                          'Long press point to remove • Drag midpoints to insert',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(
    String label,
    String value,
    IconData icon, {
    Color color = Colors.blue,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
