import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/practice_input.dart';
import '../engine/tracing_engine.dart';
import '../services/practice_ink_book.dart';
import '../theme/app_theme.dart';
import 'pen_stroke_listener.dart';

/// 연습장 한 칸.
///
/// 가이드 칸은 연한 글자와 획순 점선·번호를 깔아 주고, 빈칸은 십자 점선만 둔다.
/// 두 칸 모두 손가락으로 자유롭게 쓸 수 있다. (획을 채점하지 않는 연습장이다)
class PracticeCell extends StatefulWidget {
  const PracticeCell({
    super.key,
    required this.char,
    required this.isGuide,
    required this.penColor,
    required this.showStrokeGuide,
    required this.clearToken,
    required this.size,
    this.index = 0,
    this.inkBook,
    this.slotId,
  });

  final PracticeChar char;

  /// true 면 따라쓰기(가이드) 칸, false 면 혼자 쓰는 빈칸.
  final bool isGuide;

  final Color penColor;
  final bool showStrokeGuide;

  /// 이 값이 바뀌면 그은 선을 지운다.
  final int clearToken;

  /// 한 칸의 한 변 길이
  final double size;

  /// 같은 글자 안에서 몇 번째 칸인지 (열쇠·안내용)
  final int index;

  /// 이 칸에 그은 획을 모아 두는 곳 (연습장 전체를 그림으로 만들 때 쓴다).
  final PracticeInkBook? inkBook;

  /// [inkBook] 안에서 이 칸을 가리키는 이름
  final String? slotId;

  @override
  State<PracticeCell> createState() => PracticeCellState();
}

class PracticeCellState extends State<PracticeCell> {
  /// 칸에 그은 획들. 손을 뗀 획도 여기에 남겨 두고, 다음 획은 새 목록으로
  /// 덧붙인다. (예전에는 한 획만 들고 있어서 다음 획을 그을 때 앞획이 지워졌다)
  final List<List<Offset>> _strokes = <List<Offset>>[];

  /// 지금 그리고 있는 획 (손을 떼면 `null`)
  List<Offset>? _current;
  bool _drawing = false;

  @override
  void initState() {
    super.initState();
    _publishInk();
  }

  bool get hasInk => _strokes.isNotEmpty;

  /// 테스트·디버깅용: 지금까지 남아 있는 획 수
  int get strokeCount => _strokes.length;

  /// 테스트·디버깅용: 남아 있는 획들의 점 개수 합
  int get inkPointCount =>
      _strokes.fold<int>(0, (sum, stroke) => sum + stroke.length);

  @override
  void didUpdateWidget(covariant PracticeCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clearToken != widget.clearToken ||
        oldWidget.char.symbol != widget.char.symbol) {
      _strokes.clear();
      _current = null;
      _drawing = false;
      _publishInk();
    }
  }

  void clear() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.clear();
      _current = null;
      _drawing = false;
    });
    _publishInk();
  }

  /// 그은 획을 연습장 기록([PracticeCell.inkBook])에 알려 준다.
  /// 손을 뗄 때마다 한 번씩만 부르면 충분하다.
  void _publishInk() {
    final book = widget.inkBook;
    final slot = widget.slotId;
    if (book == null || slot == null) return;
    book.update(slot, _strokes);
  }

  Offset _normalize(Offset local, Size size) {
    final inset = size.shortestSide * 0.045;
    final rect = (Offset.zero & size).deflate(inset);
    return Offset(
      ((local.dx - rect.left) / rect.width).clamp(0.0, 1.0),
      ((local.dy - rect.top) / rect.height).clamp(0.0, 1.0),
    );
  }

  void _down(Offset local, Size size) {
    HapticFeedback.selectionClick();
    final stroke = <Offset>[_normalize(local, size)];
    setState(() {
      _drawing = true;
      // 앞서 그은 획은 그대로 두고 새 획을 하나 더한다.
      _strokes.add(stroke);
      _current = stroke;
    });
    _publishInk();
  }

  void _move(Offset local, Size size) {
    if (!_drawing) return;
    final stroke = _current;
    if (stroke == null) return;
    final point = _normalize(local, size);
    if (stroke.isNotEmpty && (point - stroke.last).distance < 0.004) return;
    setState(() => stroke.add(point));
  }

  void _up() {
    if (!_drawing) return;
    setState(() {
      _drawing = false;
      _current = null;
    });
    _publishInk();
  }

  /// 펜이 손가락 획 위로 내려왔을 때 — 방금 시작한 획만 지우고 펜 획으로 넘긴다.
  void _cancel() {
    final stroke = _current;
    if (!_drawing || stroke == null) return;
    setState(() {
      _strokes.removeWhere((existing) => identical(existing, stroke));
      _drawing = false;
      _current = null;
    });
    _publishInk();
  }

  @override
  Widget build(BuildContext context) {
    final side = widget.size;
    return SizedBox(
      width: side,
      height: side,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            // 칸 안에서 그을 때는 연습장 스크롤이 따라 움직이지 않게 한다.
            // (칸 사이 여백에서 밀면 스크롤된다)
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: (_) {},
              onVerticalDragUpdate: (_) {},
              onVerticalDragEnd: (_) {},
              onHorizontalDragStart: (_) {},
              onHorizontalDragUpdate: (_) {},
              onHorizontalDragEnd: (_) {},
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);
                  return PenStrokeListener(
                    onDown: (local) => _down(local, size),
                    onMove: (local) => _move(local, size),
                    onUp: _up,
                    onCancel: _cancel,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: size,
                        painter: PracticeCellPainter(
                          char: widget.char,
                          isGuide: widget.isGuide,
                          showStrokeGuide: widget.showStrokeGuide,
                          ink: <List<Offset>>[
                            for (final stroke in _strokes)
                              List<Offset>.of(stroke),
                          ],
                          penColor: widget.penColor,
                          fontFamily:
                              Theme.of(context).textTheme.bodyMedium?.fontFamily,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (hasInk)
            Positioned(
              top: 2,
              right: 2,
              child: Semantics(
                button: true,
                label: '이 칸 지우기',
                child: Material(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: clear,
                    child: Padding(
                      padding: EdgeInsets.all(side * 0.035),
                      child: Icon(
                        Icons.close_rounded,
                        size: side * 0.11,
                        color: AppTheme.softNavy,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 연습장 한 칸을 그리는 화가.
class PracticeCellPainter extends CustomPainter {
  PracticeCellPainter({
    required this.char,
    required this.isGuide,
    required this.showStrokeGuide,
    required this.ink,
    required this.penColor,
    this.fontFamily,
  }) : geometries = char.strokes
            .map((stroke) => StrokeGeometry.fromStroke(stroke))
            .toList(growable: false);

  final PracticeChar char;
  final bool isGuide;
  final bool showStrokeGuide;
  /// 획마다 따로 담은 점 목록. 획끼리 이어지지 않게 각각 그린다.
  final List<List<Offset>> ink;
  final Color penColor;
  final String? fontFamily;
  final List<StrokeGeometry> geometries;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final rect = Offset.zero & size;
    final radius = Radius.circular(side * 0.16);

    // 종이
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()..color = Colors.white.withValues(alpha: isGuide ? 0.96 : 0.9),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(1), radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isGuide ? 2.4 : 1.6
        ..color = isGuide
            ? AppTheme.coral.withValues(alpha: 0.55)
            : const Color(0xFFDCE5F1),
    );

    final inner = rect.deflate(side * 0.055);
    _paintCross(canvas, inner, side);

    if (isGuide) {
      // 점선 획 가이드를 보여 줄 때는 연한 글자를 같이 깔지 않는다
      // (점선과 글자 크기가 달라 보이면 오히려 헷갈리기 때문).
      if (showStrokeGuide) {
        _paintStrokeGuides(canvas, inner, side);
      } else {
        _paintGuideText(canvas, inner, side);
      }
    } else {
      _paintCornerMark(canvas, rect, side);
    }

    _paintInk(canvas, inner, side);
  }

  /// 연습장 느낌의 십자 점선
  void _paintCross(Canvas canvas, Rect inner, double side) {
    final paint = Paint()
      ..color = const Color(0xFFD7E1EE).withValues(alpha: 0.9)
      ..strokeWidth = math.max(1.0, side * 0.008)
      ..strokeCap = StrokeCap.round;
    _dashedLine(
      canvas,
      Offset(inner.center.dx, inner.top),
      Offset(inner.center.dx, inner.bottom),
      paint,
      side * 0.05,
      side * 0.045,
    );
    _dashedLine(
      canvas,
      Offset(inner.left, inner.center.dy),
      Offset(inner.right, inner.center.dy),
      paint,
      side * 0.05,
      side * 0.045,
    );
  }

  void _paintGuideText(Canvas canvas, Rect inner, double side) {
    final painter = TextPainter(
      text: TextSpan(
        text: char.symbol,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: 100,
          height: 1.0,
          fontWeight: FontWeight.w900,
          color: AppTheme.navy.withValues(alpha: 0.17),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    if (painter.width <= 0 || painter.height <= 0) return;
    // 획 가이드와 같은 크기가 되도록 칸 안에 꽉 차게 키운다.
    final scale = math.min(
      inner.width * 0.98 / painter.width,
      inner.height * 0.98 / painter.height,
    );
    final origin = inner.center -
        Offset(painter.width * scale / 2, painter.height * scale / 2);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
  }

  void _paintStrokeGuides(Canvas canvas, Rect inner, double side) {
    final badgeCenters = <Offset>[];
    for (var i = 0; i < geometries.length; i++) {
      final geometry = geometries[i];
      final path = Path();
      final first = _toPx(geometry.points.first, inner);
      path.moveTo(first.dx, first.dy);
      for (final point in geometry.points.skip(1)) {
        final px = _toPx(point, inner);
        path.lineTo(px.dx, px.dy);
      }
      canvas.drawPath(
        _dashPath(path, dash: side * 0.035, gap: side * 0.028),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = side * (i == 0 ? 0.018 : 0.014)
          ..strokeCap = StrokeCap.round
          ..color = AppTheme.coral.withValues(alpha: i == 0 ? 0.75 : 0.55),
      );

      // 획 시작 번호
      final radius = side * 0.05;
      var center = _toPx(geometry.start, inner) + Offset(-radius * 0.4, -radius * 0.4);
      center = Offset(
        center.dx.clamp(inner.left + radius, inner.right - radius),
        center.dy.clamp(inner.top + radius, inner.bottom - radius),
      );
      var tries = 0;
      while (tries < 4 &&
          badgeCenters.any((placed) => (placed - center).distance < radius * 1.9)) {
        center = center + Offset(radius * 1.2, radius * 0.9);
        center = Offset(
          center.dx.clamp(inner.left + radius, inner.right - radius),
          center.dy.clamp(inner.top + radius, inner.bottom - radius),
        );
        tries++;
      }
      badgeCenters.add(center);
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = i == 0 ? AppTheme.coral : Colors.white,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = i == 0 ? Colors.white : const Color(0xFFC9D2E0),
      );
      _paintText(
        canvas,
        '${i + 1}',
        center,
        TextStyle(
          fontFamily: fontFamily,
          fontSize: radius * 1.2,
          height: 1.0,
          fontWeight: FontWeight.w900,
          color: i == 0 ? Colors.white : AppTheme.softNavy,
        ),
      );
    }
  }

  /// 빈칸에는 아주 작은 글자를 오른쪽 아래에 두어 무엇을 쓰는 칸인지 알려 준다.
  void _paintCornerMark(Canvas canvas, Rect rect, double side) {
    final painter = TextPainter(
      text: TextSpan(
        text: char.symbol,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: side * 0.17,
          height: 1.0,
          fontWeight: FontWeight.w900,
          color: AppTheme.navy.withValues(alpha: 0.28),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(
        rect.right - painter.width - side * 0.09,
        rect.bottom - painter.height - side * 0.08,
      ),
    );
  }

  void _paintInk(Canvas canvas, Rect inner, double side) {
    if (ink.isEmpty) return;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = penColor;
    final dot = Paint()..color = penColor;

    for (final stroke in ink) {
      if (stroke.isEmpty) continue;
      final points = <Offset>[for (final point in stroke) _toPx(point, inner)];
      if (points.length == 1) {
        canvas.drawCircle(points.first, side * 0.028, dot);
        continue;
      }
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      if (points.length == 2) {
        path.lineTo(points[1].dx, points[1].dy);
      } else {
        for (var i = 1; i < points.length - 1; i++) {
          final current = points[i];
          final next = points[i + 1];
          final middle = Offset(
            (current.dx + next.dx) / 2,
            (current.dy + next.dy) / 2,
          );
          path.quadraticBezierTo(current.dx, current.dy, middle.dx, middle.dy);
        }
        path.lineTo(points.last.dx, points.last.dy);
      }
      canvas.drawPath(path, pen);
    }
  }

  Offset _toPx(Offset normalized, Rect rect) => Offset(
        rect.left + normalized.dx * rect.width,
        rect.top + normalized.dy * rect.height,
      );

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

  void _dashedLine(
    Canvas canvas,
    Offset from,
    Offset to,
    Paint paint,
    double dash,
    double gap,
  ) {
    final delta = to - from;
    final length = delta.distance;
    if (length <= 0) return;
    final direction = delta / length;
    var distance = 0.0;
    while (distance < length) {
      final start = from + direction * distance;
      final end = from + direction * math.min(distance + dash, length);
      canvas.drawLine(start, end, paint);
      distance += dash + gap;
    }
  }

  Path _dashPath(Path source, {required double dash, required double gap}) {
    final result = Path();
    final period = dash + gap;
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(metric.length, distance + dash);
        if (end > distance) {
          result.addPath(metric.extractPath(distance, end), Offset.zero);
        }
        distance += period;
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(covariant PracticeCellPainter oldDelegate) =>
      oldDelegate.char.symbol != char.symbol ||
      oldDelegate.isGuide != isGuide ||
      oldDelegate.showStrokeGuide != showStrokeGuide ||
      oldDelegate.ink != ink ||
      oldDelegate.penColor != penColor ||
      oldDelegate.fontFamily != fontFamily;
}
