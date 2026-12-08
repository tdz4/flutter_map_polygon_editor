part of 'polygon_editor.dart';

/// The editing mode for the polygon editor.
enum PolygonEditorMode {
  /// Line mode creates polylines (open paths).
  line,

  /// Polygon mode creates closed shapes.
  polygon,
}

/// Controller for managing polygon and polyline editing state.
///
/// Extends [ChangeNotifier] to provide reactive updates when points, mode, or
/// drag state change.
class PolygonEditorController extends ChangeNotifier {
  final List<LatLng> _points;
  late final UnmodifiableListView<LatLng> _pointsView =
      UnmodifiableListView<LatLng>(_points);
  final List<int> _pointIds;
  int _nextPointId = 0;
  PolygonEditorMode _mode;
  bool _isDragging = false;

  /// Creates a new controller with an optional initial [mode] and [points].
  ///
  /// Defaults to [PolygonEditorMode.polygon] and an empty point list.
  /// If [points] is provided, a defensive copy is made.
  PolygonEditorController({
    PolygonEditorMode mode = PolygonEditorMode.polygon,
    List<LatLng>? points,
  }) : _mode = mode,
       _points = points != null ? List<LatLng>.of(points) : <LatLng>[],
       _pointIds = <int>[] {
    for (var i = 0; i < _points.length; i++) {
      _pointIds.add(_nextPointId++);
    }
  }

  /// An unmodifiable view of the current points forming the polygon or polyline.
  List<LatLng> get points => _pointsView;

  /// The current editing mode (polygon or line).
  PolygonEditorMode get mode => _mode;

  /// Whether a vertex or midpoint marker is currently being dragged.
  ///
  /// Listeners can inspect this flag to defer expensive side effects (such as
  /// network requests or persistence) until the drag completes.
  bool get isDragging => _isDragging;

  /// Changes the editing mode and notifies listeners.
  ///
  /// Only notifies if the mode actually changes.
  void setMode(PolygonEditorMode mode) {
    if (_mode != mode) {
      _mode = mode;
      _isDragging = false;
      notifyListeners();
    }
  }

  /// Adds a new point to the end of the points list.
  void addPoint(LatLng point) {
    _points.add(point);
    _pointIds.add(_nextPointId++);
    _isDragging = false;
    notifyListeners();
  }

  /// Inserts a point at the specified [index].
  ///
  /// The [index] must be between `0` and `points.length` (inclusive).
  /// Does nothing if the index is out of bounds.
  void insertPoint(int index, LatLng point) {
    if (index >= 0 && index <= _points.length) {
      _points.insert(index, point);
      _pointIds.insert(index, _nextPointId++);
      _isDragging = false;
      notifyListeners();
    }
  }

  /// Updates the point at the specified [index] with a new position.
  ///
  /// Does nothing if the index is out of bounds or the coordinate is unchanged.
  void updatePoint(int index, LatLng point) {
    if (index >= 0 && index < _points.length && _points[index] != point) {
      _points[index] = point;
      notifyListeners();
    }
  }

  /// Removes and returns the point at the specified [index].
  ///
  /// Returns `null` without notifying if [index] is out of bounds.
  LatLng? removePoint(int index) {
    if (index >= 0 && index < _points.length) {
      final removed = _points.removeAt(index);
      _pointIds.removeAt(index);
      _isDragging = false;
      notifyListeners();
      return removed;
    }
    return null;
  }

  /// Removes and returns the last point from the list.
  ///
  /// Returns `null` without notifying if the list is empty.
  LatLng? removeLast() {
    if (_points.isNotEmpty) {
      final removed = _points.removeLast();
      _pointIds.removeLast();
      _isDragging = false;
      notifyListeners();
      return removed;
    }
    return null;
  }

  /// Removes all points from the list.
  ///
  /// Does nothing if the list is already empty.
  void clear() {
    if (_points.isNotEmpty) {
      _points.clear();
      _pointIds.clear();
      _isDragging = false;
      notifyListeners();
    }
  }

  /// Replaces all points with a new list of [points].
  ///
  /// Creates a defensive copy of the provided list to avoid external
  /// modifications. Does nothing if the new list equals the current points.
  void setPoints(List<LatLng> points) {
    if (!const ListEquality<LatLng>().equals(_points, points)) {
      _points
        ..clear()
        ..addAll(points);
      _pointIds.clear();
      for (var i = 0; i < _points.length; i++) {
        _pointIds.add(_nextPointId++);
      }
      _isDragging = false;
      notifyListeners();
    }
  }

  void _setDragging(bool value, {bool notify = true}) {
    if (_isDragging != value) {
      _isDragging = value;
      if (notify) {
        notifyListeners();
      }
    }
  }

  void _finishPointDrag(int index, LatLng point) {
    var changed = false;
    if (index >= 0 && index < _points.length && _points[index] != point) {
      _points[index] = point;
      changed = true;
    }
    if (_isDragging) {
      _isDragging = false;
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  void _finishMidpointDrag(int insertIndex, LatLng point) {
    var changed = false;
    if (insertIndex >= 0 && insertIndex <= _points.length) {
      _points.insert(insertIndex, point);
      _pointIds.insert(insertIndex, _nextPointId++);
      changed = true;
    }
    if (_isDragging) {
      _isDragging = false;
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }
}
