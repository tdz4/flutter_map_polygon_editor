import 'package:flutter/material.dart';

/// Configuration class for customizing the appearance of the polygon editor.
///
/// This class allows you to customize the visual appearance of polygons and
/// polylines in the editor, including border width, colors, fill colors,
/// marker sizes, and minimum touch target size.
@immutable
class PolygonEditorStyle {
  /// Creates a visual style configuration for [PolygonEditor].
  const PolygonEditorStyle({
    this.borderWidth = 2.0,
    this.borderColor = Colors.red,
    this.fillColor = const Color(0x80FF0000), // Red with 50% opacity
    this.pointSize = const Size(24, 24),
    this.midpointSize = const Size(20, 20),
    this.minTouchTargetSize = 48.0,
  }) : assert(borderWidth >= 0, 'borderWidth must be non-negative'),
       assert(
         minTouchTargetSize >= 0,
         'minTouchTargetSize must be non-negative',
       );

  /// The width of the border stroke. Defaults to 2.0.
  final double borderWidth;

  /// The color of the border stroke. Defaults to [Colors.red].
  final Color borderColor;

  /// The fill color for polygons. Defaults to semi-transparent red.
  /// This property is ignored when editing polylines.
  final Color fillColor;

  /// The visual size of point markers. Defaults to 24x24.
  final Size pointSize;

  /// The visual size of midpoint markers. Defaults to 20x20.
  final Size midpointSize;

  /// The minimum logical-pixel hit target width and height around markers.
  ///
  /// Defaults to `48.0` to meet mobile accessibility touch target guidelines
  /// without enlarging the visual marker. Set to `0` to match the visual marker
  /// size exactly.
  final double minTouchTargetSize;

  /// Creates a copy of this [PolygonEditorStyle] with the given fields replaced
  /// by new values.
  PolygonEditorStyle copyWith({
    double? borderWidth,
    Color? borderColor,
    Color? fillColor,
    Size? pointSize,
    Size? midpointSize,
    double? minTouchTargetSize,
  }) {
    return PolygonEditorStyle(
      borderWidth: borderWidth ?? this.borderWidth,
      borderColor: borderColor ?? this.borderColor,
      fillColor: fillColor ?? this.fillColor,
      pointSize: pointSize ?? this.pointSize,
      midpointSize: midpointSize ?? this.midpointSize,
      minTouchTargetSize: minTouchTargetSize ?? this.minTouchTargetSize,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PolygonEditorStyle &&
          runtimeType == other.runtimeType &&
          borderWidth == other.borderWidth &&
          borderColor == other.borderColor &&
          fillColor == other.fillColor &&
          pointSize == other.pointSize &&
          midpointSize == other.midpointSize &&
          minTouchTargetSize == other.minTouchTargetSize;

  @override
  int get hashCode => Object.hash(
    borderWidth,
    borderColor,
    fillColor,
    pointSize,
    midpointSize,
    minTouchTargetSize,
  );

  @override
  String toString() =>
      'PolygonEditorStyle('
      'borderWidth: $borderWidth, '
      'borderColor: $borderColor, '
      'fillColor: $fillColor, '
      'pointSize: $pointSize, '
      'midpointSize: $midpointSize, '
      'minTouchTargetSize: $minTouchTargetSize'
      ')';
}
