import 'dart:math' as math;
import 'dart:ui';

import '../models/glyph.dart';

/// 따라쓰기 판정에 쓰는 관용 오차. 5세 아이의 손가락 움직임을 넉넉히 받아 준다.
class TracingTolerance {
  const TracingTolerance({
    this.startRadius = 0.24,
    this.pathTolerance = 0.15,
    this.endCoverage = 0.74,
    this.minOnPathRatio = 0.68,
    this.backtrackSlack = 0.15,
    this.minPoints = 3,
  });

  /// 획 시작점에서 이만큼 안에서 손을 대면 출발로 인정 (정규화 좌표)
  final double startRadius;

  /// 획 선에서 이만큼 안쪽이면 '따라 그은 것'으로 인정
  final double pathTolerance;

  /// 획의 이 비율까지 도달해야 완성
  final double endCoverage;

  /// 그은 점 중 점선 위에 있었던 비율
  final double minOnPathRatio;

  /// 방향 판정에서 뒤로 돌아간 것을 봐주는 폭
  final double backtrackSlack;

  final int minPoints;
}

/// 손가락이 획 위 어디에 가장 가까운지에 대한 결과
class StrokeHit {
  const StrokeHit({
    required this.distance,
    required this.progress,
    required this.point,
  });

  final double distance;

  /// 획 시작(0) ~ 끝(1) 사이의 진행 위치
  final double progress;
  final Offset point;
}

/// 한 획을 촘촘한 점선으로 바꾸고, 손가락 위치를 획 위에 투영해 준다.
class StrokeGeometry {
  StrokeGeometry._(this.points, this.cumulative, this.length);

  factory StrokeGeometry.fromStroke(
    TraceStroke stroke, {
    int samplesPerSegment = 40,
  }) {
    final points = <Offset>[];
    var current = Offset.zero;
    for (final command in stroke.commands) {
      switch (command) {
        case MoveCommand():
          current = command.to;
          points.add(current);
        case LineCommand():
          final from = current;
          final steps = math.max(
            2,
            (samplesPerSegment * ((command.to - from).distance / 0.25))
                .round()
                .clamp(2, samplesPerSegment * 4),
          );
          for (var i = 1; i <= steps; i++) {
            points.add(Offset.lerp(from, command.to, i / steps)!);
          }
          current = command.to;
        case CubicCommand():
          final from = current;
          for (var i = 1; i <= samplesPerSegment; i++) {
            points.add(_cubicAt(
                from, command.control1, command.control2, command.to, i / samplesPerSegment));
          }
          current = command.to;
      }
    }
    if (points.length < 2) {
      points.add(points.isEmpty ? Offset.zero : points.first);
    }
    final cumulative = <double>[0];
    for (var i = 1; i < points.length; i++) {
      cumulative.add(cumulative[i - 1] + (points[i] - points[i - 1]).distance);
    }
    final length = cumulative.last;
    if (length <= 0) {
      return StrokeGeometry._(points, cumulative, 1);
    }
    return StrokeGeometry._(points, cumulative, length);
  }

  final List<Offset> points;
  final List<double> cumulative;
  final double length;

  Offset get start => points.first;
  Offset get end => points.last;

  Offset pointAt(double progress) {
    final t = progress.clamp(0.0, 1.0);
    final target = t * length;
    var low = 0;
    var high = cumulative.length - 1;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (cumulative[middle] < target) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    if (low == 0) return points.first;
    final previous = cumulative[low - 1];
    final segment = cumulative[low] - previous;
    final fraction = segment <= 0 ? 0.0 : (target - previous) / segment;
    return Offset.lerp(points[low - 1], points[low], fraction)!;
  }

  Offset tangentAt(double progress) {
    final delta = 0.02;
    final before = pointAt(math.max(0, progress - delta));
    final after = pointAt(math.min(1, progress + delta));
    final direction = after - before;
    if (direction.distance < 0.0001) return const Offset(1, 0);
    return direction / direction.distance;
  }

  StrokeHit nearest(Offset point) {
    var bestDistance = double.infinity;
    var bestProgress = 0.0;
    var bestPoint = points.first;
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final ab = b - a;
      final lengthSquared = ab.distanceSquared;
      double segmentFraction = 0;
      if (lengthSquared > 0) {
        segmentFraction =
            (((point - a).dx * ab.dx + (point - a).dy * ab.dy) / lengthSquared)
                .clamp(0.0, 1.0);
      }
      final projected = a + ab * segmentFraction;
      final distance = (point - projected).distance;
      if (distance < bestDistance) {
        bestDistance = distance;
        final segmentLength = cumulative[i + 1] - cumulative[i];
        bestProgress =
            (cumulative[i] + segmentLength * segmentFraction) / length;
        bestPoint = projected;
      }
    }
    return StrokeHit(
      distance: bestDistance,
      progress: bestProgress.clamp(0.0, 1.0),
      point: bestPoint,
    );
  }

  static Offset _cubicAt(
      Offset p0, Offset p1, Offset p2, Offset p3, double t) {
    final u = 1 - t;
    return p0 * (u * u * u) +
        p1 * (3 * u * u * t) +
        p2 * (3 * u * t * t) +
        p3 * (t * t * t);
  }
}

/// 판정 결과
class TraceJudgement {
  const TraceJudgement({
    required this.completed,
    required this.startOk,
    required this.directionOk,
    required this.endOk,
    required this.onPathOk,
    required this.coverage,
    required this.onPathRatio,
    required this.startDistance,
    required this.feedback,
  });

  final bool completed;
  final bool startOk;
  final bool directionOk;
  final bool endOk;
  final bool onPathOk;

  /// 획의 몇 %까지 그었는지 (0~1)
  final double coverage;
  final double onPathRatio;
  final double startDistance;

  /// 아이에게 보여 줄 다정한 한마디
  final String feedback;
}

class TracingEngine {
  const TracingEngine({this.tolerance = const TracingTolerance()});

  final TracingTolerance tolerance;

  /// 획 시작점에서 얼마나 떨어져 손을 댔는지
  double startDistance(TraceStroke stroke, Offset point) {
    return (point - stroke.start).distance;
  }

  bool isNearStart(TraceStroke stroke, Offset point, {double? radius}) {
    return startDistance(stroke, point) <= (radius ?? tolerance.startRadius);
  }

  TraceJudgement evaluate(TraceStroke stroke, List<Offset> userPoints) {
    final geometry = StrokeGeometry.fromStroke(stroke);
    final startDistance =
        userPoints.isEmpty ? 1.0 : (userPoints.first - stroke.start).distance;
    final startOk = startDistance <= tolerance.startRadius;

    if (userPoints.length < tolerance.minPoints) {
      return TraceJudgement(
        completed: false,
        startOk: startOk,
        directionOk: false,
        endOk: false,
        onPathOk: false,
        coverage: 0,
        onPathRatio: 0,
        startDistance: startDistance,
        feedback: '손가락으로 길게 그어 볼까?',
      );
    }

    var onPathCount = 0;
    var forwardTravel = 0.0;
    var backwardTravel = 0.0;
    var lastProgress = 0.0;
    for (final point in userPoints) {
      final hit = geometry.nearest(point);
      if (hit.distance <= tolerance.pathTolerance) {
        onPathCount++;
      }
      // 동그라미처럼 시작점과 끝점이 같은 획도 이어서 셀 수 있도록
      // 진행 위치를 앞 점과 가장 가까운 값으로 펴 준다(-0.1, 1.1 …).
      var progress = hit.progress;
      if (progress - lastProgress > 0.5) {
        progress -= 1;
      } else if (lastProgress - progress > 0.5) {
        progress += 1;
      }
      final delta = progress - lastProgress;
      if (delta > 0) {
        forwardTravel += delta;
      } else {
        backwardTravel -= delta;
      }
      lastProgress = progress;
    }

    final onPathRatio = onPathCount / userPoints.length;
    final netTravel =
        (forwardTravel - backwardTravel).clamp(0.0, 1.0).toDouble();
    final directionOk = forwardTravel > 0.25 &&
        backwardTravel <=
            forwardTravel * 0.6 + tolerance.backtrackSlack;
    final coverage = netTravel;
    final endOk = coverage >= tolerance.endCoverage;
    final onPathOk = onPathRatio >= tolerance.minOnPathRatio;
    final completed = startOk && directionOk && endOk && onPathOk;

    String feedback;
    if (completed) {
      feedback = '참 잘했어요!';
    } else if (!startOk) {
      feedback = '반짝이는 점에서 시작해 볼까?';
    } else if (!directionOk) {
      feedback = '①번 점에서 화살표 쪽으로 그어 보자!';
    } else if (!endOk) {
      feedback = '조금 더 쭉~ 그어 보자!';
    } else if (!onPathOk) {
      feedback = '점선을 따라 그어 보자!';
    } else {
      feedback = '다시 한 번 해 볼까?';
    }

    return TraceJudgement(
      completed: completed,
      startOk: startOk,
      directionOk: directionOk,
      endOk: endOk,
      onPathOk: onPathOk,
      coverage: coverage,
      onPathRatio: onPathRatio,
      startDistance: startDistance,
      feedback: feedback,
    );
  }
}
