import 'dart:math' as math;
import 'dart:ui';

import 'package:kids_trace_app/engine/trace_mask.dart';

/// 테스트에서 글자 모양·손가락 선을 만들 때 쓰는 도우미.

/// '가' — ㄱ(가로·세로) + ㅏ(세로·가로 획)
const List<(Offset, Offset)> gaSegments = <(Offset, Offset)>[
  (Offset(0.08, 0.12), Offset(0.52, 0.12)),
  (Offset(0.52, 0.12), Offset(0.52, 0.72)),
  (Offset(0.72, 0.06), Offset(0.72, 0.92)),
  (Offset(0.72, 0.45), Offset(0.90, 0.45)),
];

/// 선들을 두께가 있는 격자로 옮긴다 (테스트용 글자 만들기).
TraceMask maskFromSegments(
  List<(Offset, Offset)> segments, {
  int size = 64,
  double thickness = 0.05,
  double aspect = 1,
}) {
  final height = math.max(4, (size * aspect).round());
  final cells = List<bool>.filled(size * height, false);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < size; x++) {
      final point = Offset((x + 0.5) / size, (y + 0.5) / size);
      for (final (from, to) in segments) {
        if (_distanceToSegment(point, from, to) <= thickness) {
          cells[y * size + x] = true;
          break;
        }
      }
    }
  }
  return TraceMask(width: size, height: height, cells: cells);
}

double _distanceToSegment(Offset point, Offset from, Offset to) {
  final ab = to - from;
  final lengthSquared = ab.distanceSquared;
  if (lengthSquared == 0) return (point - from).distance;
  final t =
      (((point - from).dx * ab.dx + (point - from).dy * ab.dy) / lengthSquared)
          .clamp(0.0, 1.0);
  return (point - (from + ab * t)).distance;
}

/// 선을 따라 조금씩 흔들리며 따라 쓴 선을 만든다 (아이 손가락 흉내).
List<List<Offset>> traceSegments(
  List<(Offset, Offset)> segments, {
  double wobble = 0.0,
  double wobblePeriod = 7,
}) {
  final strokes = <List<Offset>>[];
  for (var s = 0; s < segments.length; s++) {
    final (from, to) = segments[s];
    final length = (to - from).distance;
    final steps = math.max(4, (length / 0.01).round());
    final stroke = <Offset>[];
    final normal = length == 0
        ? const Offset(0, 1)
        : Offset(-(to - from).dy, (to - from).dx) / length;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final offset = wobble * math.sin((i / wobblePeriod) * math.pi * 2);
      stroke.add(Offset.lerp(from, to, t)! + normal * offset);
    }
    strokes.add(stroke);
  }
  return strokes;
}
