import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../engine/trace_mask.dart';
import '../theme/app_theme.dart';
import 'guide_text_layout.dart';
import 'pen_stroke_listener.dart';

/// 낱말처럼 획순을 나누기 어려운 글자를 따라 쓰는 판.
///
/// 연한 안내 글씨 위에 손가락으로 무지개 크레파스 선을 긋고, 다 쓴 뒤
/// [다 썼어요]를 누르면 안내 글씨 모양과 견주어 판정한다.
/// 아무렇게나 갈겨쓰면 칭찬 대신 다시 써 보자는 말과 함께 못 채운 자리를
/// 짚어 준다.
class GuideTraceBoard extends StatefulWidget {
  const GuideTraceBoard({
    super.key,
    required this.text,
    this.clearToken = 0,
    this.onInkChanged,
    this.guideScale = 1,
    this.maskOverride,
  });

  /// 안내로 깔아 둘 글자 (사과, Apple …)
  final String text;

  /// 이 값이 바뀌면 그은 선을 모두 지운다.
  final int clearToken;

  /// 안내 글자 크기 배율 (1 이 기본, 1.24 면 더 크게)
  final double guideScale;

  /// 선을 그었는지 알려 준다 (완료 버튼을 켜고 끄는 데 쓴다).
  final ValueChanged<bool>? onInkChanged;

  /// 안내 글자 격자를 직접 넣어 판정을 시험할 때 쓴다 (테스트용).
  final GuideTextMask? maskOverride;

  @override
  State<GuideTraceBoard> createState() => GuideTraceBoardState();
}

class GuideTraceBoardState extends State<GuideTraceBoard> {
  static const ShapeTraceValidator _validator = ShapeTraceValidator();

  final List<List<Offset>> _strokes = <List<Offset>>[];
  List<Offset>? _current;

  /// 지금 판에 깔린 안내 글씨 배치 (build 에서 갱신)
  GuideTextLayout? _layout;
  TextPainter? _painter;
  String? _painterText;
  String? _painterFont;
  GuideTextMask? _mask;
  Future<void>? _maskFuture;
  String? _maskText;

  /// 안내 글씨가 실제로 칠해진 부분 (격자를 읽어 오면 더 정확해진다).
  /// 글자를 바꿔도 지난 값을 이어 써서 판이 갑자기 커졌다 작아지지 않게 한다.
  Rect _contentBox = GuideTextLayout.defaultContentBox;

  /// 판정에 실패했을 때 짚어 줄 자리 (안내 글자 좌표)
  List<Offset> _gaps = const <Offset>[];
  Timer? _gapTimer;

  bool get hasInk => _strokes.isNotEmpty || _current != null;

  /// 지금까지 그은 선 (안내 글자 좌표). 테스트·살펴보기용.
  List<List<Offset>> get inkStrokes => <List<Offset>>[
        ..._strokes,
        ?_current,
      ];

  /// 판정에 쓰는 안내 글자 격자 (없으면 null)
  GuideTextMask? get mask => _maskOverrideOrLoaded;

  /// 지금 글자에 맞는 격자만 쓴다 (글자를 바꾼 직후 옛 격자로 채점하지 않도록).
  GuideTextMask? get _maskOverrideOrLoaded {
    final override = widget.maskOverride;
    if (override != null) return override;
    if (_mask != null && _maskText == widget.text) return _mask;
    return null;
  }

  /// 안내 글씨가 차지하는 화면 자리 (테스트·힌트용)
  Rect? get glyphRect => _layout?.glyphRect;

  @override
  void initState() {
    super.initState();
    if (widget.maskOverride == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadMask());
    }
  }

  @override
  void didUpdateWidget(covariant GuideTraceBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clearToken != widget.clearToken ||
        oldWidget.text != widget.text) {
      _strokes.clear();
      _current = null;
      _gaps = const <Offset>[];
      _gapTimer?.cancel();
    }
    if (oldWidget.text != widget.text && widget.maskOverride == null) {
      _loadMask();
    }
  }

  @override
  void dispose() {
    _gapTimer?.cancel();
    _painter?.dispose();
    super.dispose();
  }

  /// 안내 글씨 조판은 글자·글꼴이 바뀔 때만 새로 만든다 (손가락이 움직일 때마다
  /// 다시 그리므로 여기서 아껴야 한다).
  TextPainter _painterFor(String text, String? fontFamily) {
    if (_painter != null &&
        _painterText == text &&
        _painterFont == fontFamily) {
      return _painter!;
    }
    _painter?.dispose();
    final painter = GuideTextLayout.painterFor(text, fontFamily: fontFamily);
    _painter = painter;
    _painterText = text;
    _painterFont = fontFamily;
    return painter;
  }

  /// 안내 글씨를 격자로 옮겨 둔다 (글꼴 모양 그대로).
  ///
  /// 읽는 동안 글자를 바꾸면 새 글자로 다시 읽는다.
  Future<void> _loadMask() {
    final running = _maskFuture;
    if (running != null) return running;
    final future = _runMaskLoad();
    _maskFuture = future;
    future.whenComplete(() {
      if (identical(_maskFuture, future)) _maskFuture = null;
    });
    return future;
  }

  Future<void> _runMaskLoad() async {
    if (!mounted) return;
    final fontFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    while (mounted) {
      final text = widget.text;
      if (text.trim().isEmpty || (text == _maskText && _mask != null)) return;
      final result = await buildGuideTextMask(
        text: text,
        fontFamily: fontFamily,
      );
      if (!mounted) return;
      if (widget.text != text) continue; // 그 사이 글자가 바뀌었으면 다시
      setState(() {
        _mask = result;
        _maskText = text;
        if (result != null) _contentBox = result.contentBox;
      });
      return;
    }
  }

  /// 다 썼을 때 안내 글씨 모양과 견주어 판정한다.
  ///
  /// 안내 글씨 격자를 읽지 못한 환경이면 아이를 막지 않도록 통과로 답한다.
  Future<ShapeTraceResult> validateInk() async {
    final strokes = <List<Offset>>[
      ..._strokes,
      if (_current != null && _current!.isNotEmpty) _current!,
    ];
    if (strokes.isEmpty) {
      _clearGaps();
      return const ShapeTraceResult(
        passed: false,
        coverage: 0,
        precision: 0,
        inkLength: 0,
        expectedLength: 0,
        gaps: <Offset>[],
        message: ShapeTraceResult.emptyMessage,
        reason: TraceFailReason.emptyInk,
      );
    }

    var mask = _maskOverrideOrLoaded;
    for (var attempt = 0; attempt < 2 && mask == null; attempt++) {
      await _loadMask();
      mask = _maskOverrideOrLoaded;
    }
    final layout = _layout;
    if (mask == null || layout == null) {
      _clearGaps();
      return const ShapeTraceResult.unchecked();
    }

    final maskStrokes = <List<Offset>>[
      for (final stroke in strokes)
        <Offset>[for (final point in stroke) layout.inkToMask(point)],
    ];
    final result = _validator.validate(
      mask: mask.mask,
      strokes: maskStrokes,
      textLength: widget.text.runes.length,
    );
    _showGaps(result.passed ? const <Offset>[] : result.gaps);
    return result;
  }

  void _showGaps(List<Offset> gaps) {
    _gapTimer?.cancel();
    setState(() => _gaps = gaps);
    if (gaps.isEmpty) return;
    _gapTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() => _gaps = const <Offset>[]);
    });
  }

  void _clearGaps() {
    _gapTimer?.cancel();
    if (_gaps.isNotEmpty) setState(() => _gaps = const <Offset>[]);
  }

  void _down(Offset local) {
    _clearGaps();
    final layout = _layout;
    if (layout == null) return;
    setState(() {
      _current = <Offset>[layout.fromScreen(local)];
    });
    widget.onInkChanged?.call(true);
  }

  void _move(Offset local) {
    final current = _current;
    final layout = _layout;
    if (current == null || layout == null) return;
    final point = layout.fromScreen(local);
    if (current.isNotEmpty && (point - current.last).distance < 0.002) return;
    setState(() {
      current.add(point);
    });
  }

  /// 펜이 손가락 획 위로 내려왔을 때 — 그리던 획만 버린다.
  void _cancel() {
    if (_current == null) return;
    setState(() {
      _current = null;
    });
    widget.onInkChanged?.call(_strokes.isNotEmpty);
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
      _gaps = const <Offset>[];
    });
    _gapTimer?.cancel();
    widget.onInkChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final text = widget.text;
        final fontFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;
        final painter = _painterFor(text, fontFamily);
        final layout = GuideTextLayout.fit(
          text: text,
          painter: painter,
          size: size,
          guideScale: widget.guideScale,
          contentBox: widget.maskOverride?.contentBox ?? _contentBox,
        );
        _layout = layout;
        return PenStrokeListener(
          onDown: _down,
          onMove: _move,
          onUp: _up,
          onCancel: _cancel,
          child: RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: GuideTracePainter(
                layout: layout,
                strokes: <List<Offset>>[
                  ..._strokes,
                  ?_current,
                ],
                gaps: _gaps,
                fontFamily: fontFamily,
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
    required this.layout,
    required this.strokes,
    this.gaps = const <Offset>[],
    this.fontFamily,
  });

  final GuideTextLayout layout;
  final List<List<Offset>> strokes;

  /// 아직 못 채운 안내 글자 자리 (안내 글자 좌표)
  final List<Offset> gaps;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    _paintPaper(canvas, size);
    layout.paintGuide(canvas);
    _paintGuideGaps(canvas);
    for (final stroke in strokes) {
      _paintInk(canvas, stroke);
    }
  }

  void _paintPaper(Canvas canvas, Size size) {
    final paper = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
      const Radius.circular(32),
    );
    canvas.drawRRect(
      paper,
      Paint()..color = Colors.white.withValues(alpha: 0.93),
    );
    canvas.drawRRect(
      paper,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFFFE0B2),
    );

    // 학습지 느낌의 아주 옅은 모눈 — 안내 글씨가 놓인 자리에만 그린다.
    final area = layout.glyphRect.intersect(
      Rect.fromLTWH(8, 8, size.width - 16, size.height - 16),
    );
    if (area.isEmpty) return;
    final gridPaint = Paint()
      ..color = const Color(0xFFF2E9DA).withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final x = area.left + area.width * i / 4;
      canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), gridPaint);
      final y = area.top + area.height * i / 4;
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), gridPaint);
    }
  }

  /// 아직 비어 있는 자리를 부드러운 주황 점으로 짚어 준다.
  void _paintGuideGaps(Canvas canvas) {
    if (gaps.isEmpty) return;
    final radius = math.max(4.0, layout.cellWidth * 0.45);
    final paint = Paint()..color = AppTheme.coralDeep.withValues(alpha: 0.55);
    final halo = Paint()..color = AppTheme.sun.withValues(alpha: 0.35);
    for (final gap in gaps) {
      final point = layout.maskToScreen(gap);
      canvas.drawCircle(point, radius * 1.6, halo);
      canvas.drawCircle(point, radius, paint);
    }
  }

  void _paintInk(Canvas canvas, List<Offset> points) {
    if (points.isEmpty) return;
    final width = math.max(4.0, layout.cellWidth * 0.085);
    final path = Path();
    final first = layout.toScreen(points.first);
    path.moveTo(first.dx, first.dy);
    if (points.length == 1) {
      canvas.drawCircle(
        first,
        width * 0.62,
        Paint()..color = AppTheme.rainbow.first,
      );
      return;
    }
    for (var i = 1; i < points.length - 1; i++) {
      final current = layout.toScreen(points[i]);
      final next = layout.toScreen(points[i + 1]);
      final middle = Offset(
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
      path.quadraticBezierTo(current.dx, current.dy, middle.dx, middle.dy);
    }
    final last = layout.toScreen(points.last);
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
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(covariant GuideTracePainter oldDelegate) =>
      oldDelegate.layout.text != layout.text ||
      oldDelegate.layout.glyphRect != layout.glyphRect ||
      oldDelegate.layout.scale != layout.scale ||
      oldDelegate.strokes != strokes ||
      oldDelegate.gaps != gaps ||
      oldDelegate.fontFamily != fontFamily;
}
