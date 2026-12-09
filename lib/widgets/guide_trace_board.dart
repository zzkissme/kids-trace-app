import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 낱말처럼 획순을 나누기 어려운 글자를 따라 쓰는 판.
///
/// 연한 안내 글씨 위에 손가락으로 무지개 크레파스 선을 긋는다.
/// 획을 채점하지 않고, 다 쓴 뒤 [다 썼어요] 버튼으로 스스로 마무리한다.
class GuideTraceBoard extends StatefulWidget {
  const GuideTraceBoard({
    super.key,
    required this.text,
    this.clearToken = 0,
    this.onInkChanged,
    this.guideScale = 1,
  });

  /// 안내로 깔아 둘 글자 (사과, Apple …)
  final String text;

  /// 이 값이 바뀌면 그은 선을 모두 지운다.
  final int clearToken;

  /// 안내 글자 크기 배율 (1 이 기본, 1.25 면 더 크게)
  final double guideScale;

  /// 선을 그었는지 알려 준다 (완료 버튼을 켜고 끄는 데 쓴다).
  final ValueChanged<bool>? onInkChanged;

  @override
  State<GuideTraceBoard> createState() => GuideTraceBoardState();
}

class GuideTraceBoardState extends State<GuideTraceBoard> {
  final List<List<Offset>> _strokes = <List<Offset>>[];
  List<Offset>? _current;

  bool get hasInk => _strokes.isNotEmpty || _current != null;

  @override
  void didUpdateWidget(covariant GuideTraceBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clearToken != widget.clearToken ||
        oldWidget.text != widget.text) {
      _strokes.clear();
      _current = null;
    }
  }

  /// 화면 좌표를 판 안의 0~1 좌표로 바꾼다.
  Offset _normalize(Offset local, Size size) {
    final side = math.min(size.width, size.height);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    ).deflate(side * 0.06);
    return Offset(
      ((local.dx - rect.left) / rect.width).clamp(0.0, 1.0),
      ((local.dy - rect.top) / rect.height).clamp(0.0, 1.0),
    );
  }

  void _down(Offset local, Size size) {
    setState(() {
      _current = <Offset>[_normalize(local, size)];
    });
    widget.onInkChanged?.call(true);
  }

  void _move(Offset local, Size size) {
    final current = _current;
    if (current == null) return;
    final point = _normalize(local, size);
    if (current.isNotEmpty && (point - current.last).distance < 0.002) return;
    setState(() {
      current.add(point);
    });
  }

  void _up() {
    final current = _current;
    if (current == null) return;
    setState(() {
      if (current.length > 1) _strokes.add(List<Offset>.of(current));
      _current = null;
    });
  }

  void clearInk() {
    setState(() {
      _strokes.clear();
      _current = null;
    });
    widget.onInkChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => _down(event.localPosition, size),
          onPointerMove: (event) => _move(event.localPosition, size),
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: GuideTracePainter(
                text: widget.text,
                guideScale: widget.guideScale,
                strokes: <List<Offset>>[
                  ..._strokes,
                  ?_current,
                ],
                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 안내 글씨와 그은 선을 그리는 화가.
class GuideTracePainter extends CustomPainter {
  GuideTracePainter({
    required this.text,
    required this.strokes,
    this.guideScale = 1,
    this.fontFamily,
  });

  final String text;
  final List<List<Offset>> strokes;

  /// 안내 글자 크기 배율
  final double guideScale;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    ).deflate(side * 0.06);
    _paintPaper(canvas, size, rect);
    _paintGuideText(canvas, rect);
    for (final stroke in strokes) {
      _paintInk(canvas, stroke, rect);
    }
  }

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
    final gridPaint = Paint()
      ..color = const Color(0xFFF2E9DA).withValues(alpha: 0.5)
      ..strokeWidth = 1;
    final step = rect.width / 8;
    for (var i = 1; i < 8; i++) {
      final x = rect.left + step * i;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), gridPaint);
      final y = rect.top + step * i;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), gridPaint);
    }
  }

  void _paintGuideText(Canvas canvas, Rect rect) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: 100,
          fontWeight: FontWeight.w900,
          letterSpacing: text.length > 3 ? 2 : 6,
          color: const Color(0xFFD5DEEA),
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    if (painter.width == 0 || painter.height == 0) return;

    final maxWidth = rect.width * 0.92 * guideScale;
    final maxHeight = rect.height * 0.66 * guideScale;
    final wanted = math.min(
      maxWidth / painter.width,
      maxHeight / painter.height,
    );
    // 배율을 올려도 판 밖으로 나가지 않게 한 번 더 막아 준다.
    final fit = math.min(
      rect.width * 0.96 / painter.width,
      rect.height * 0.92 / painter.height,
    );
    final scale = math.min(wanted, fit);
    final origin = Offset(
      rect.center.dx - painter.width * scale / 2,
      rect.center.dy - painter.height * scale / 2,
    );
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
  }

  void _paintInk(Canvas canvas, List<Offset> points, Rect rect) {
    if (points.isEmpty) return;
    Offset toPx(Offset point) => Offset(
          rect.left + point.dx * rect.width,
          rect.top + point.dy * rect.height,
        );
    final path = Path();
    final first = toPx(points.first);
    path.moveTo(first.dx, first.dy);
    if (points.length == 1) {
      canvas.drawCircle(
        first,
        rect.width * 0.032,
        Paint()..color = AppTheme.rainbow.first,
      );
      return;
    }
    for (var i = 1; i < points.length - 1; i++) {
      final current = toPx(points[i]);
      final next = toPx(points[i + 1]);
      final middle = Offset(
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
      path.quadraticBezierTo(current.dx, current.dy, middle.dx, middle.dy);
    }
    final last = toPx(points.last);
    path.lineTo(last.dx, last.dy);

    final bounds = path.getBounds();
    final horizontal = bounds.width >= bounds.height;
    final shader = ui.Gradient.linear(
      horizontal
          ? Offset(bounds.left, bounds.center.dy)
          : Offset(bounds.center.dx, bounds.top),
      horizontal
          ? Offset(bounds.right, bounds.center.dy)
          : Offset(bounds.center.dx, bounds.bottom),
      AppTheme.rainbow,
      const <double>[0, 0.17, 0.33, 0.5, 0.67, 0.83, 1],
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rect.width * 0.055
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(covariant GuideTracePainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.strokes != strokes ||
      oldDelegate.guideScale != guideScale ||
      oldDelegate.fontFamily != fontFamily;
}
