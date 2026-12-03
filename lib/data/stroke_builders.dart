import 'dart:math' as math;
import 'dart:ui';

import '../models/glyph.dart';

/// 새 글자(알파벳·도형·자모 조립)의 획을 만드는 도우미.
///
/// 좌표는 모두 0~1 정규화 사각형 안의 값이다. 어떤 외부 그림·폰트 윤곽선도
/// 복사하지 않고, 획순 정보만으로 직접 계산해 그린다.
class StrokeBuilder {
  StrokeBuilder._();

  /// 꼭짓점을 부드럽게 둥글린 폴리라인 획
  static TraceStroke polyline(
    List<Offset> points, {
    double radius = 0.06,
    String hint = '',
  }) {
    assert(points.length >= 2);
    if (points.length == 2) {
      return TraceStroke(<PathCommand>[
        MoveCommand(points.first),
        LineCommand(points.last),
      ], hint: hint);
    }
    final commands = <PathCommand>[MoveCommand(points.first)];
    for (var i = 1; i < points.length - 1; i++) {
      final prev = points[i - 1];
      final corner = points[i];
      final next = points[i + 1];
      final inLength = (corner - prev).distance;
      final outLength = (next - corner).distance;
      if (inLength == 0 || outLength == 0) continue;
      final r = math.min(radius, math.min(inLength, outLength) * 0.42);
      final inPoint = corner + (prev - corner) / inLength * r;
      final outPoint = corner + (next - corner) / outLength * r;
      commands
        ..add(LineCommand(inPoint))
        ..add(CubicCommand(corner, corner, outPoint));
    }
    commands.add(LineCommand(points.last));
    return TraceStroke(commands, hint: hint);
  }

  /// 시작점 → 곡선 → 이어지는 추가 명령
  static TraceStroke curve(
    Offset start,
    Offset control1,
    Offset control2,
    Offset end, {
    String hint = '',
    List<PathCommand> then = const <PathCommand>[],
  }) {
    return TraceStroke(<PathCommand>[
      MoveCommand(start),
      CubicCommand(control1, control2, end),
      ...then,
    ], hint: hint);
  }

  /// 여러 개의 3차 베지어를 이어 붙인 한 획
  static TraceStroke beziers(
    Offset start,
    List<CubicCommand> segments, {
    String hint = '',
    List<PathCommand> then = const <PathCommand>[],
  }) {
    return TraceStroke(<PathCommand>[MoveCommand(start), ...segments, ...then],
        hint: hint);
  }

  /// 위쪽에서 시작해 왼쪽으로 도는 동그라미 (시계 반대 방향)
  static TraceStroke ellipse(
    Offset center,
    double rx,
    double ry, {
    String hint = '',
  }) {
    const k = 0.5522847498; // 원을 네 개의 3차 베지어로 근사하는 상수
    final top = Offset(center.dx, center.dy - ry);
    final left = Offset(center.dx - rx, center.dy);
    final bottom = Offset(center.dx, center.dy + ry);
    final right = Offset(center.dx + rx, center.dy);
    return TraceStroke(<PathCommand>[
      MoveCommand(top),
      CubicCommand(
        Offset(center.dx - rx * k, center.dy - ry),
        Offset(center.dx - rx, center.dy - ry * k),
        left,
      ),
      CubicCommand(
        Offset(center.dx - rx, center.dy + ry * k),
        Offset(center.dx - rx * k, center.dy + ry),
        bottom,
      ),
      CubicCommand(
        Offset(center.dx + rx * k, center.dy + ry),
        Offset(center.dx + rx, center.dy + ry * k),
        right,
      ),
      CubicCommand(
        Offset(center.dx + rx, center.dy - ry * k),
        Offset(center.dx + rx * k, center.dy - ry),
        top,
      ),
    ], hint: hint);
  }

  /// 각도를 따라 도는 호. 0도가 오른쪽, 각도가 커지면 화면에서 시계 방향이다.
  ///
  /// 자유 곡선(C·G)처럼 한 번에 이어 긋는 모양을 촘촘한 선으로 만든다.
  static TraceStroke arc(
    Offset center,
    double rx,
    double ry,
    double startDeg,
    double endDeg, {
    String hint = '',
    int steps = 72,
  }) {
    final commands = <PathCommand>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final angle = (startDeg + (endDeg - startDeg) * t) * math.pi / 180;
      final point = Offset(
        center.dx + rx * math.cos(angle),
        center.dy + ry * math.sin(angle),
      );
      commands.add(i == 0 ? MoveCommand(point) : LineCommand(point));
    }
    return TraceStroke(commands, hint: hint);
  }

  /// 획의 좌표를 가로·세로로 늘리거나 줄이고 옮긴 새 획.
  static TraceStroke map(
    TraceStroke stroke, {
    double sx = 1,
    double sy = 1,
    double xOffset = 0,
    double yOffset = 0,
    String? hint,
  }) {
    final newHint = hint ?? stroke.hint;
    Offset mapPoint(Offset point) =>
        Offset(point.dx * sx + xOffset, point.dy * sy + yOffset);
    return TraceStroke(<PathCommand>[
      for (final command in stroke.commands)
        switch (command) {
          MoveCommand(:final to) => MoveCommand(mapPoint(to)),
          LineCommand(:final to) => LineCommand(mapPoint(to)),
          CubicCommand(:final control1, :final control2, :final to) =>
            CubicCommand(
              mapPoint(control1),
              mapPoint(control2),
              mapPoint(to),
            ),
        },
    ], hint: newHint);
  }
}
