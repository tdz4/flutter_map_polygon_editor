/// A high-quality, performant polygon and polyline editor for Flutter Map applications.
///
/// This package provides an intuitive, customizable editor that allows users to
/// create, edit, and manipulate polygons and polylines directly on interactive maps.
///
/// ## Features
///
/// - **Dual Mode Support**: Both polygon and polyline editing modes
/// - **Interactive Editing**: Drag markers to move points
/// - **Point Management**: Add, remove, and insert points
/// - **Midpoint Insertion**: Drag midpoints to insert new vertices
/// - **Customizable Appearance**: Custom styles and marker builders
/// - **Controller Pattern**: Clean separation of state and UI
/// - **Performance Optimized**: ValueNotifier pattern and throttled drag updates
/// - **Memory Safe**: Proper disposal and listener management
/// - **Type Safe**: Full Dart null safety support
///
/// ## Usage
///
/// ```dart
/// import 'package:flutter/material.dart';
/// import 'package:flutter_map/flutter_map.dart';
/// import 'package:flutter_map_polygon_editor/flutter_map_polygon_editor.dart';
/// import 'package:latlong2/latlong.dart';
///
/// class MapWithEditor extends StatefulWidget {
///   const MapWithEditor({super.key});
///
///   @override
///   State<MapWithEditor> createState() => _MapWithEditorState();
/// }
///
/// class _MapWithEditorState extends State<MapWithEditor> {
///   late final PolygonEditorController _controller;
///
///   @override
///   void initState() {
///     super.initState();
///     _controller = PolygonEditorController();
///   }
///
///   @override
///   void dispose() {
///     _controller.dispose();
///     super.dispose();
///   }
///
///   @override
///   Widget build(BuildContext context) {
///     return FlutterMap(
///       options: MapOptions(
///         onLongPress: (_, point) => _controller.addPoint(point),
///       ),
///       children: [
///         TileLayer(
///           urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
///           userAgentPackageName: 'com.example.app',
///         ),
///         PolygonEditor(
///           controller: _controller,
///           style: PolygonEditorStyle(
///             borderColor: Colors.blue,
///             fillColor: Colors.blue.withValues(alpha: 0.3),
///           ),
///         ),
///       ],
///     );
///   }
/// }
/// ```
library;

export 'src/default_markers.dart';
export 'src/polygon_editor.dart';
export 'src/polygon_editor_style.dart';
