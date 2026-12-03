import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../engine/tracing_engine.dart';
import '../models/glyph.dart';
import '../theme/app_theme.dart';

/// 따라쓰기 판 전체를 그리는 화가.
/// 연한 점선 가이드, 시작 번호 뱃지, 방향 화살표, 무지개 크레파스 선을 모두 직접 그린다.
class TracingPainter extends CustomPainter {
  TracingPainter({
    required this.glyph,
    required this.strokeIndex,
    required this.ink,
    required this.completedInk,
    required this.phase,
    required this.guideDot,
    required this.pulse,
    required this.showGuideDot,
    required this.celebrating,
    this.fontFamily,
  }) : geometries = glyph.strokes
            .map((stroke) => StrokeGeometry.fromStroke(stroke))
            .toList(growable: false);

  final GlyphDefinition glyph;
  final int strokeIndex;
  final List<Offset> ink;
  final Map<int, List<Offset>> completedInk;
  final double phase;
  final double guideDot;
  final double pulse;
  final bool showGuideDot;
  final bool celebrating;

  /// 시작 번호 뱃지 글자에 쓸 글꼴 (단말 기본 글꼴을 그대로 따른다)
  final String? fontFamily;
  final List<StrokeGeometry> geometries;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    ).deflate(side * 0.07);
    final unit = rect.shortestSide;

    _paintPaper(canvas, size, rect);
    _paintGuides(canvas, rect, unit);
    _paintCompletedInk(canvas, rect, unit);
    _paintCurrentInk(canvas, rect, unit);
    if (showGuideDot && !celebrating) {
      _paintGuideDot(canvas, rect, unit);
    }
  }

  Offset _toPx(Offset normalized, Rect rect) => Offset(
        rect.left + normalized.dx * rect.width,
        rect.top + normalized.dy * rect.height,
      );

  void _paintPaper(Canvas canvas, Size size, Rect rect) {
    final paper = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, 8, size.width - 16, size.height - 16),
      const Radius.circular(34),
    );
    canvas.drawRRect(
      paper,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
    canvas.drawRRect(
      paper,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFFFE0B2),
    );

    // 학습지 느낌의 아주 옅은 모눈
    final gridPaint = Paint()
      ..color = const Color(0xFFF2E9DA).withValues(alpha: 0.55)
      ..strokeWidth = 1;
    final step = rect.width / 8;
    for (var i = 1; i < 8; i++) {
      final x = rect.left + step * i;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), gridPaint);
      final y = rect.top + step * i;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), gridPaint);
    }
  }

  void _paintGuides(Canvas canvas, Rect rect, double unit) {
    // 뱃지끼리 겹치지 않도록 이미 놓은 자리를 기억해 둔다.
    final badgeCenters = <Offset>[];
    for (var i = 0; i < glyph.strokes.length; i++) {
      final geometry = geometries[i];
      final path = _pathFromGeometry(geometry, rect);
      final isCurrent = i == strokeIndex && !celebrating;
      final isDone = completedInk.containsKey(i);

      final Color dashColor;
      if (isDone) {
        dashColor = const Color(0xFFDCE3EC);
      } else if (isCurrent) {
        dashColor = AppTheme.coral.withValues(alpha: 0.85);
      } else {
        dashColor = const Color(0xFFD5DCE8);
      }

      if (isCurrent) {
        // 지금 그을 획은 넓게 은은한 빛을 깔아 준다.
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = unit * 0.13
            ..strokeCap = StrokeCap.round
            ..color = AppTheme.sun.withValues(alpha: 0.20)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.03),
        );
      }

      final dashed = _dashPath(
        path,
        dash: unit * (isCurrent ? 0.036 : 0.028),
        gap: unit * (isCurrent ? 0.022 : 0.024),
        phase: isCurrent ? phase : 0,
      );
      canvas.drawPath(
        dashed,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * (isCurrent ? 0.022 : 0.014)
          ..strokeCap = StrokeCap.round
          ..color = dashColor,
      );

      if (!isDone) {
        _paintStrokeBadge(
            canvas, rect, unit, geometry, i, isCurrent, badgeCenters);
      } else {
        _paintDoneMark(canvas, rect, unit, geometry);
      }
    }
  }

  void _paintStrokeBadge(Canvas canvas, Rect rect, double unit,
      StrokeGeometry geometry, int index, bool isCurrent,
      List<Offset> badgeCenters) {
    final startPx = _toPx(geometry.start, rect);
    final tangent = geometry.tangentAt(0);
    final direction = Offset(tangent.dx, tangent.dy * 0.4);
    var badgeCenter =
        startPx - direction * (unit * 0.055) + const Offset(-2, -2);
    final radius = unit * (isCurrent ? 0.048 : 0.038);
    // 두 획이 같은 점에서 시작하면(ㄹ 2·3획, ㅈ의 두 삐침 등) 앞 뱃지와 겹치므로
    // 획이 시작하는 자리에서 비껴 위·왼쪽으로 조금씩 밀어 둔다.
    var tries = 0;
    while (tries < 4 &&
        badgeCenters.any((placed) =>
            (placed - badgeCenter).distance < radius * 2.2)) {
      badgeCenter += Offset(-radius * 1.7, -radius * 1.1);
      tries++;
    }
    badgeCenters.add(badgeCenter);
    final scale = isCurrent ? 1 + 0.08 * math.sin(pulse * math.pi * 2) : 1.0;

    if (isCurrent) {
      canvas.drawCircle(
        badgeCenter,
        radius * (1.35 + 0.2 * pulse),
        Paint()..color = AppTheme.sun.withValues(alpha: 0.28),
      );
    }
    canvas.drawCircle(
      badgeCenter,
      radius * scale,
      Paint()..color = isCurrent ? AppTheme.coral : Colors.white,
    );
    canvas.drawCircle(
      badgeCenter,
      radius * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = isCurrent
            ? Colors.white
            : const Color(0xFFC9D2E0),
    );
    _paintText(
      canvas,
      '${index + 1}',
      badgeCenter,
      TextStyle(
        fontFamily: fontFamily,
        fontSize: radius * 1.15,
        fontWeight: FontWeight.w900,
        color: isCurrent ? Colors.white : AppTheme.softNavy,
      ),
    );

    // 획이 나아갈 방향 화살표
    final endPx = _toPx(geometry.end, rect);
    final endTangent = geometry.tangentAt(1);
    final arrowSize = unit * (isCurrent ? 0.038 : 0.026);
    final tip = endPx + endTangent * (unit * 0.045);
    final base = tip - endTangent * arrowSize;
    final normal = Offset(-endTangent.dy, endTangent.dx) * (arrowSize * 0.55);
    final arrowPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(base.dx + normal.dx, base.dy + normal.dy)
      ..lineTo(base.dx - normal.dx, base.dy - normal.dy)
      ..close();
    canvas.drawPath(
      arrowPath,
      Paint()
        ..color = isCurrent
            ? AppTheme.coral.withValues(alpha: 0.9)
            : const Color(0xFFC9D2E0),
    );
  }

  void _paintDoneMark(
      Canvas canvas, Rect rect, double unit, StrokeGeometry geometry) {
    final endPx = _toPx(geometry.end, rect);
    canvas.drawCircle(
      endPx,
      unit * 0.024,
      Paint()..color = const Color(0xFF63D471),
    );
    canvas.drawCircle(
      endPx,
      unit * 0.024,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
  }

  void _paintCompletedInk(Canvas canvas, Rect rect, double unit) {
    final sorted = completedInk.keys.toList()..sort();
    for (final index in sorted) {
      final points = completedInk[index];
      if (points == null || points.isEmpty) continue;
      _paintCrayonStroke(
        canvas,
        points,
        rect,
        unit,
        AppTheme.rainbow,
        alpha: 0.92,
      );
    }
  }

  void _paintCurrentInk(Canvas canvas, Rect rect, double unit) {
    if (ink.isEmpty) return;
    _paintCrayonStroke(
      canvas,
      ink,
      rect,
      unit,
      AppTheme.rainbow,
      alpha: 1,
    );
  }

  void _paintCrayonStroke(
    Canvas canvas,
    List<Offset> points,
    Rect rect,
    double unit,
    List<Color> colors, {
    required double alpha,
  }) {
    final path = _inkPath(points, rect);
    final width = unit * 0.068;
    // 그은 선의 진행 방향을 따라 무지개가 흐르도록 한다.
    final bounds = path.getBounds();
    final horizontal = bounds.width >= bounds.height;
    final shader = ui.Gradient.linear(
      horizontal
          ? Offset(bounds.left, bounds.center.dy)
          : Offset(bounds.center.dx, bounds.top),
      horizontal
          ? Offset(bounds.right, bounds.center.dy)
          : Offset(bounds.center.dx, bounds.bottom),
      colors,
      const <double>[0, 0.17, 0.33, 0.5, 0.67, 0.83, 1],
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = shader
        ..color = Colors.white.withValues(alpha: alpha),
    );

    // 크레파스 질감: 살짝 비껴 그은 밝은 선
    canvas.save();
    canvas.translate(unit * 0.006, -unit * 0.005);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 0.34
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.22 * alpha),
    );
    canvas.restore();

    // 손끝의 현재 위치
    if (identical(points, ink) && points.isNotEmpty) {
      final tip = _toPx(points.last, rect);
      canvas.drawCircle(
        tip,
        width * 0.62,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        tip,
        width * 0.42,
        Paint()..color = colors.first,
      );
    }
  }

  void _paintGuideDot(Canvas canvas, Rect rect, double unit) {
    if (strokeIndex >= geometries.length) return;
    final geometry = geometries[strokeIndex];
    final progress = guideDot.clamp(0.0, 1.0);
    for (var i = 5; i >= 1; i--) {
      final trail = (progress - i * 0.018).clamp(0.0, 1.0);
      final point = _toPx(geometry.pointAt(trail), rect);
      canvas.drawCircle(
        point,
        unit * (0.012 + 0.002 * (5 - i)),
        Paint()..color = AppTheme.teal.withValues(alpha: 0.05 * (6 - i)),
      );
    }
    final point = _toPx(geometry.pointAt(progress), rect);
    canvas.drawCircle(
      point,
      unit * 0.036,
      Paint()..color = AppTheme.teal.withValues(alpha: 0.22),
    );
    canvas.drawCircle(point, unit * 0.021, Paint()..color = AppTheme.teal);
    canvas.drawCircle(point, unit * 0.010, Paint()..color = Colors.white);
  }

  void _paintText(Canvas canvas, String text, Offset center, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  Path _pathFromGeometry(StrokeGeometry geometry, Rect rect) {
    final path = Path();
    final points = geometry.points;
    path.moveTo(_toPx(points.first, rect).dx, _toPx(points.first, rect).dy);
    for (var i = 1; i < points.length; i++) {
      final point = _toPx(points[i], rect);
      path.lineTo(point.dx, point.dy);
    }
    return path;
  }

  Path _inkPath(List<Offset> points, Rect rect) {
    final path = Path();
    if (points.isEmpty) return path;
    final first = _toPx(points.first, rect);
    path.moveTo(first.dx, first.dy);
    if (points.length == 1) {
      path.addOval(Rect.fromCircle(center: first, radius: 1));
      return path;
    }
    if (points.length == 2) {
      final last = _toPx(points[1], rect);
      path.lineTo(last.dx, last.dy);
      return path;
    }
    for (var i = 1; i < points.length - 1; i++) {
      final current = _toPx(points[i], rect);
      final next = _toPx(points[i + 1], rect);
      final middle = Offset((current.dx + next.dx) / 2, (current.dy + next.dy) / 2);
      path.quadraticBezierTo(current.dx, current.dy, middle.dx, middle.dy);
    }
    final last = _toPx(points.last, rect);
    path.lineTo(last.dx, last.dy);
    return path;
  }

  Path _dashPath(
    Path source, {
    required double dash,
    required double gap,
    required double phase,
  }) {
    final result = Path();
    final period = dash + gap;
    for (final metric in source.computeMetrics()) {
      var distance = -(phase * period);
      while (distance < metric.length) {
        final start = math.max(0.0, distance);
        final end = math.min(metric.length, distance + dash);
        if (end > start) {
          result.addPath(metric.extractPath(start, end), Offset.zero);
        }
        distance += period;
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(covariant TracingPainter oldDelegate) {
    return oldDelegate.glyph.id != glyph.id ||
        oldDelegate.strokeIndex != strokeIndex ||
        oldDelegate.ink != ink ||
        oldDelegate.completedInk != completedInk ||
        oldDelegate.phase != phase ||
        oldDelegate.guideDot != guideDot ||
        oldDelegate.pulse != pulse ||
        oldDelegate.showGuideDot != showGuideDot ||
        oldDelegate.celebrating != celebrating ||
        oldDelegate.fontFamily != fontFamily;
  }
}
