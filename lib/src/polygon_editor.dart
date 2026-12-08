import 'dart:async';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_dragmarker/flutter_map_dragmarker.dart';
import 'package:latlong2/latlong.dart';

import 'default_markers.dart';
import 'midpoint_utils.dart';
import 'polygon_editor_style.dart';

part 'polygon_editor_controller.dart';

/// Interactive polygon and polyline editor for Flutter Map.
///
/// Allows users to create and edit polygons and polylines by dragging markers
/// on the map. Supports both closed polygons and open polylines with
/// customizable styling and marker builders.
///
/// ```dart
/// class MapPage extends StatefulWidget {
///   const MapPage({super.key});
///
///   @override
///   State<MapPage> createState() => _MapPageState();
/// }
///
/// class _MapPageState extends State<MapPage> {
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
class PolygonEditor extends StatefulWidget {
  /// Creates an interactive [PolygonEditor] layer for [FlutterMap].
  const PolygonEditor({
    required this.controller,
    this.pointBuilder,
    this.midpointBuilder,
    this.style = const PolygonEditorStyle(),
    this.throttleDuration = const Duration(milliseconds: 16),
    super.key,
  });

  /// The controller that manages the polygon/polyline data and editing operations.
  final PolygonEditorController controller;

  /// Custom builder for point markers. If null, uses [defaultPointBuilder].
  ///
  /// The builder receives the context, position, and drag state of the marker.
  final Widget Function(BuildContext context, LatLng position, bool isDragging)?
  pointBuilder;

  /// Custom builder for midpoint markers. If null, uses [defaultMidpointBuilder].
  ///
  /// The builder receives the context, position, and drag state of the marker.
  final Widget Function(BuildContext context, LatLng position, bool isDragging)?
  midpointBuilder;

  /// The visual styling configuration for the polygon/polyline.
  final PolygonEditorStyle style;

  /// Throttling duration for vertex and midpoint drag updates. Defaults to 16ms.
  /// Set to [Duration.zero] to disable throttling.
  final Duration throttleDuration;

  @override
  State<PolygonEditor> createState() => _PolygonEditorState();
}

class _PolygonEditorState extends State<PolygonEditor> {
  List<LatLng> _midpoints = const [];
  Crs _crs = const Epsg3857();
  late final ValueNotifier<bool> _showMidpoints;
  late final ValueNotifier<List<LatLng>> _shapePoints;

  int? _draggingPointIndex;
  LatLng? _draggingPointStart;
  LatLng? _draggingPointPosition;

  int? _draggingMidpointIndex;
  LatLng? _draggingMidpointPosition;

  bool _isInternalControllerUpdate = false;
  Timer? _throttleTimer;
  bool _hasPendingThrottledUpdate = false;

  final Set<int> _downPointers = <int>{};
  int? _lastPointerDown;
  int? _activeDragPointer;

  final Map<int, int> _pointResetEpochs = <int, int>{};
  int _midpointResetEpoch = 0;

  @override
  void initState() {
    super.initState();
    _shapePoints = ValueNotifier<List<LatLng>>(const []);
    _showMidpoints = ValueNotifier<bool>(true);
    widget.controller.addListener(_onPointsChanged);
    _syncFromController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newCrs = MapOptions.maybeOf(context)?.crs ?? const Epsg3857();
    if (newCrs != _crs) {
      _crs = newCrs;
      _midpoints = _computeMidpoints();
    }
  }

  @override
  void didUpdateWidget(covariant PolygonEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _throttleTimer?.cancel();
      _throttleTimer = null;
      _hasPendingThrottledUpdate = false;
      _clearDragTracking();
      _pointResetEpochs.clear();
      _showMidpoints.value = true;
      oldWidget.controller._setDragging(false, notify: false);
      oldWidget.controller.removeListener(_onPointsChanged);
      widget.controller.addListener(_onPointsChanged);
      _syncFromController();
    }
  }

  @override
  void dispose() {
    _throttleTimer?.cancel();
    _throttleTimer = null;
    if (_draggingPointIndex != null || _draggingMidpointIndex != null) {
      widget.controller._setDragging(false, notify: false);
    }
    widget.controller.removeListener(_onPointsChanged);
    _showMidpoints.dispose();
    _shapePoints.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.controller.points.isEmpty) {
      return const SizedBox.shrink();
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        _downPointers.add(event.pointer);
        _lastPointerDown = event.pointer;
      },
      onPointerUp: (event) =>
          _handlePointerEnd(event.pointer, isCancel: false),
      onPointerCancel: (event) =>
          _handlePointerEnd(event.pointer, isCancel: true),
      child: Stack(
        children: [
          _buildShapeLayer(),
          _buildMidpointMarkers(),
          _buildPointMarkers(),
        ],
      ),
    );
  }

  List<LatLng> _computeMidpoints() {
    return calculateMidpoints(
      widget.controller.points,
      closed: widget.controller.mode == PolygonEditorMode.polygon,
      crs: _crs,
    );
  }

  void _syncFromController() {
    _midpoints = _computeMidpoints();
    final points = widget.controller.points;
    _shapePoints.value =
        points.length >= 2 ? List<LatLng>.of(points) : const <LatLng>[];
  }

  void _clearDragTracking() {
    _draggingPointIndex = null;
    _draggingPointStart = null;
    _draggingPointPosition = null;
    _draggingMidpointIndex = null;
    _draggingMidpointPosition = null;
    _activeDragPointer = null;
  }

  void _onPointsChanged() {
    if (_isInternalControllerUpdate) {
      return;
    }

    if (_draggingPointIndex != null || _draggingMidpointIndex != null) {
      _throttleTimer?.cancel();
      _throttleTimer = null;
      _hasPendingThrottledUpdate = false;

      if (_draggingPointIndex != null &&
          _draggingPointIndex! < widget.controller._pointIds.length) {
        final id = widget.controller._pointIds[_draggingPointIndex!];
        _pointResetEpochs[id] = (_pointResetEpochs[id] ?? 0) + 1;
      }
      if (_draggingMidpointIndex != null) {
        _midpointResetEpoch++;
      }

      _clearDragTracking();
      _showMidpoints.value = true;
    }

    _syncFromController();
    setState(() {});
  }

  void _scheduleThrottledDragUpdate() {
    if (widget.throttleDuration == Duration.zero) {
      _applyDragUpdate();
      return;
    }

    if (_throttleTimer == null) {
      _applyDragUpdate();
      _throttleTimer = Timer(widget.throttleDuration, _onThrottleTimerFired);
    } else {
      _hasPendingThrottledUpdate = true;
    }
  }

  void _onThrottleTimerFired() {
    _throttleTimer = null;
    if (!mounted) {
      return;
    }
    if (_hasPendingThrottledUpdate) {
      _hasPendingThrottledUpdate = false;
      _applyDragUpdate();
      if (_draggingPointIndex != null || _draggingMidpointIndex != null) {
        _throttleTimer = Timer(widget.throttleDuration, _onThrottleTimerFired);
      }
    }
  }

  void _applyDragUpdate() {
    if (_draggingPointIndex != null && _draggingPointPosition != null) {
      final idx = _draggingPointIndex!;
      if (idx >= 0 && idx < widget.controller.points.length) {
        _isInternalControllerUpdate = true;
        widget.controller.updatePoint(idx, _draggingPointPosition!);
        _isInternalControllerUpdate = false;

        final points = widget.controller.points;
        if (points.length >= 2) {
          _shapePoints.value = List<LatLng>.of(points);
        }
      }
      return;
    }

    if (_draggingMidpointIndex != null && _draggingMidpointPosition != null) {
      final points = widget.controller.points;
      if (points.length >= 2) {
        final insertIndex = (_draggingMidpointIndex! + 1).clamp(
          0,
          points.length,
        );
        _shapePoints.value = List<LatLng>.of(points)
          ..insert(insertIndex, _draggingMidpointPosition!);
      }
    }
  }

  void _handlePointerEnd(int pointer, {required bool isCancel}) {
    _downPointers.remove(pointer);
    if (_draggingPointIndex == null && _draggingMidpointIndex == null) {
      return;
    }
    if (_activeDragPointer != null &&
        _activeDragPointer != pointer &&
        _downPointers.isNotEmpty) {
      return;
    }

    if (isCancel) {
      // Listener.onPointerCancel runs before pointerRouter.route dispatches
      // PointerCancelEvent to DragGestureRecognizer (which invokes onDragEnd
      // after acceptance), so cancel synchronously before onDragEnd can commit.
      _cancelActiveDrag(revertPoint: true);
      return;
    }

    Future<void>.microtask(() {
      if (!mounted) {
        return;
      }
      if (_draggingPointIndex != null || _draggingMidpointIndex != null) {
        _cancelActiveDrag(revertPoint: false);
      }
    });
  }

  void _cancelActiveDrag({required bool revertPoint}) {
    _throttleTimer?.cancel();
    _throttleTimer = null;
    _hasPendingThrottledUpdate = false;

    final pointIdx = _draggingPointIndex;
    final startPos = _draggingPointStart;
    final wasMidpointDrag = _draggingMidpointIndex != null;

    _clearDragTracking();
    _showMidpoints.value = true;

    if (pointIdx != null) {
      if (pointIdx < widget.controller._pointIds.length) {
        final id = widget.controller._pointIds[pointIdx];
        _pointResetEpochs[id] = (_pointResetEpochs[id] ?? 0) + 1;
      }
      if (revertPoint &&
          startPos != null &&
          pointIdx < widget.controller.points.length) {
        widget.controller._finishPointDrag(pointIdx, startPos);
        return;
      }
    } else if (wasMidpointDrag) {
      _midpointResetEpoch++;
    }

    if (widget.controller.isDragging) {
      widget.controller._setDragging(false);
    } else {
      _syncFromController();
      setState(() {});
    }
  }

  Size _effectiveHitSize(Size visualSize) {
    return Size(
      math.max(visualSize.width, widget.style.minTouchTargetSize),
      math.max(visualSize.height, widget.style.minTouchTargetSize),
    );
  }

  Widget _wrapMarkerChild(Size visualSize, Widget child) {
    return ColoredBox(
      color: Colors.transparent,
      child: Center(
        child: SizedBox.fromSize(size: visualSize, child: child),
      ),
    );
  }

  /// Builds the shape layer with efficient [ValueListenableBuilder] updates.
  Widget _buildShapeLayer() {
    if (widget.controller.points.length < 2) {
      return const SizedBox.shrink();
    }

    return ValueListenableBuilder<List<LatLng>>(
      valueListenable: _shapePoints,
      builder: (context, shapePoints, _) => _buildShapeForMode(shapePoints),
    );
  }

  /// Builds either a polygon or polyline based on the current mode.
  Widget _buildShapeForMode(List<LatLng> shapePoints) {
    if (shapePoints.length < 2) {
      return const SizedBox.shrink();
    }

    return widget.controller.mode == PolygonEditorMode.line
        ? PolylineLayer(
            polylines: [
              Polyline(
                points: shapePoints,
                strokeWidth: widget.style.borderWidth,
                color: widget.style.borderColor,
              ),
            ],
          )
        : PolygonLayer(
            polygons: [
              Polygon(
                points: shapePoints,
                color: widget.style.fillColor,
                borderColor: widget.style.borderColor,
                borderStrokeWidth: widget.style.borderWidth,
              ),
            ],
          );
  }

  /// Builds the midpoint markers that can be dragged to create new points.
  Widget _buildMidpointMarkers() {
    return ValueListenableBuilder<bool>(
      valueListenable: _showMidpoints,
      builder: (context, showMidpoints, _) {
        if (!showMidpoints || _midpoints.isEmpty) {
          return const SizedBox.shrink();
        }

        return DragMarkers(
          markers: _midpoints
              .mapIndexed((index, point) => _buildMidpointMarker(index, point))
              .toList(growable: false),
        );
      },
    );
  }

  /// Builds a single midpoint marker with drag behavior.
  DragMarker _buildMidpointMarker(int index, LatLng point) {
    final ids = widget.controller._pointIds;
    final startId = ids[index];
    final endId = ids[(index + 1) % ids.length];
    final builder = widget.midpointBuilder ?? defaultMidpointBuilder;

    return DragMarker(
      key: ValueKey<String>('midpoint_${startId}_${endId}_$_midpointResetEpoch'),
      point: _draggingMidpointIndex == index && _draggingMidpointPosition != null
          ? _draggingMidpointPosition!
          : point,
      size: _effectiveHitSize(widget.style.midpointSize),
      onDragStart: (details, startPoint) {
        _draggingMidpointIndex = index;
        _draggingMidpointPosition = startPoint;
        _activeDragPointer = _lastPointerDown;
        _isInternalControllerUpdate = true;
        widget.controller._setDragging(true);
        _isInternalControllerUpdate = false;
      },
      onDragUpdate: (details, updatedPoint) {
        if (_draggingMidpointIndex == null) {
          _draggingMidpointIndex = index;
          _activeDragPointer ??= _lastPointerDown;
          _isInternalControllerUpdate = true;
          widget.controller._setDragging(true);
          _isInternalControllerUpdate = false;
        }
        _draggingMidpointPosition = updatedPoint;
        _scheduleThrottledDragUpdate();
      },
      onDragEnd: (details, latLng) {
        if (_draggingMidpointIndex != index) {
          return;
        }
        _throttleTimer?.cancel();
        _throttleTimer = null;
        _hasPendingThrottledUpdate = false;
        _clearDragTracking();

        if (widget.controller.points.length >= 2) {
          final insertIndex = (index + 1).clamp(
            0,
            widget.controller.points.length,
          );
          widget.controller._finishMidpointDrag(insertIndex, latLng);
        } else {
          if (widget.controller.isDragging) {
            widget.controller._setDragging(false);
          } else {
            _syncFromController();
            setState(() {});
          }
        }
      },
      builder: (context, pos, isDragging) => _wrapMarkerChild(
        widget.style.midpointSize,
        builder(context, pos, isDragging),
      ),
    );
  }

  /// Builds the main point markers that can be dragged to move existing points.
  Widget _buildPointMarkers() {
    return DragMarkers(
      markers: widget.controller.points
          .mapIndexed((index, point) => _buildPointMarker(index, point))
          .toList(growable: false),
    );
  }

  /// Builds a single point marker with drag and long-press behavior.
  DragMarker _buildPointMarker(int index, LatLng point) {
    final pointId = widget.controller._pointIds[index];
    final resetEpoch = _pointResetEpochs[pointId] ?? 0;
    final builder = widget.pointBuilder ?? defaultPointBuilder;

    return DragMarker(
      key: ValueKey<String>('point_${pointId}_$resetEpoch'),
      point: _draggingPointIndex == index && _draggingPointPosition != null
          ? _draggingPointPosition!
          : point,
      size: _effectiveHitSize(widget.style.pointSize),
      onLongPress: (latLng) {
        widget.controller.removePoint(index);
      },
      onDragStart: (details, startPoint) {
        _draggingPointIndex = index;
        _draggingPointStart = point;
        _draggingPointPosition = startPoint;
        _activeDragPointer = _lastPointerDown;
        _showMidpoints.value = false;
        _isInternalControllerUpdate = true;
        widget.controller._setDragging(true);
        _isInternalControllerUpdate = false;
      },
      onDragUpdate: (details, updatedPoint) {
        if (_draggingPointIndex == null) {
          _draggingPointIndex = index;
          _draggingPointStart = point;
          _activeDragPointer ??= _lastPointerDown;
          _showMidpoints.value = false;
          _isInternalControllerUpdate = true;
          widget.controller._setDragging(true);
          _isInternalControllerUpdate = false;
        }
        _draggingPointPosition = updatedPoint;
        _scheduleThrottledDragUpdate();
      },
      onDragEnd: (details, latLng) {
        if (_draggingPointIndex != index) {
          return;
        }
        _throttleTimer?.cancel();
        _throttleTimer = null;
        _hasPendingThrottledUpdate = false;
        _clearDragTracking();
        _showMidpoints.value = true;

        if (index >= 0 && index < widget.controller.points.length) {
          widget.controller._finishPointDrag(index, latLng);
        } else if (widget.controller.isDragging) {
          widget.controller._setDragging(false);
        }
      },
      builder: (context, pos, isDragging) => _wrapMarkerChild(
        widget.style.pointSize,
        builder(context, pos, isDragging),
      ),
    );
  }
}
