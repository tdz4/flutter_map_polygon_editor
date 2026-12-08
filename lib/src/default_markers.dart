import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Default point marker widget - circle with border and shadow.
///
/// This is the default implementation for point markers used in the polygon editor.
/// The marker changes appearance when being dragged to provide visual feedback.
class DefaultPointMarker extends StatelessWidget {
  /// Creates a default point marker widget.
  const DefaultPointMarker({
    required this.isDragging,
    this.color = Colors.blue,
    this.draggingColor,
    this.borderColor = Colors.white,
    super.key,
  });

  /// Whether this marker is currently being dragged.
  final bool isDragging;

  /// The fill color of the marker when idle. Defaults to [Colors.blue].
  final Color color;

  /// The fill color of the marker while being dragged.
  ///
  /// Defaults to [Colors.blue.shade700] when [color] is [Colors.blue],
  /// or a darkened variant of [color] otherwise.
  final Color? draggingColor;

  /// The border color of the marker. Defaults to [Colors.white].
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = isDragging
        ? (draggingColor ??
            (color == Colors.blue
                ? Colors.blue.shade700
                : Color.lerp(color, Colors.black, 0.25)!))
        : color;

    return Container(
      decoration: BoxDecoration(
        color: effectiveColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

/// Default midpoint marker widget - circle with border, shadow, and scaling plus icon.
///
/// This is the default implementation for midpoint markers used in the polygon editor.
/// Midpoint markers are shown between existing points and can be dragged to create new points.
/// The marker changes appearance when being dragged to provide visual feedback.
class DefaultMidpointMarker extends StatelessWidget {
  /// Creates a default midpoint marker widget.
  const DefaultMidpointMarker({
    required this.isDragging,
    this.color = Colors.green,
    this.draggingColor,
    this.borderColor = Colors.white,
    this.iconColor = Colors.white,
    super.key,
  });

  /// Whether this marker is currently being dragged.
  final bool isDragging;

  /// The fill color of the marker when idle. Defaults to [Colors.green].
  final Color color;

  /// The fill color of the marker while being dragged.
  ///
  /// Defaults to [Colors.green.shade700] when [color] is [Colors.green],
  /// or a darkened variant of [color] otherwise.
  final Color? draggingColor;

  /// The border color of the marker. Defaults to [Colors.white].
  final Color borderColor;

  /// The color of the center plus icon. Defaults to [Colors.white].
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = isDragging
        ? (draggingColor ??
            (color == Colors.green
                ? Colors.green.shade700
                : Color.lerp(color, Colors.black, 0.25)!))
        : color;

    return Container(
      decoration: BoxDecoration(
        color: effectiveColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final shortestSide = constraints.biggest.shortestSide;
          final iconSize = shortestSide.isFinite
              ? (shortestSide * 0.75).clamp(0.0, shortestSide)
              : 12.0;
          if (iconSize <= 0) {
            return const SizedBox.shrink();
          }
          return Center(
            child: Icon(Icons.add, color: iconColor, size: iconSize),
          );
        },
      ),
    );
  }
}

/// Default point builder function for the polygon editor.
///
/// Returns a [DefaultPointMarker] widget. The [position] parameter is available
/// for custom implementations but not used in the default marker.
Widget defaultPointBuilder(
  BuildContext context,
  LatLng position,
  bool isDragging,
) {
  return DefaultPointMarker(isDragging: isDragging);
}

/// Default midpoint builder function for the polygon editor.
///
/// Returns a [DefaultMidpointMarker] widget. The [position] parameter is available
/// for custom implementations but not used in the default marker.
Widget defaultMidpointBuilder(
  BuildContext context,
  LatLng position,
  bool isDragging,
) {
  return DefaultMidpointMarker(isDragging: isDragging);
}
