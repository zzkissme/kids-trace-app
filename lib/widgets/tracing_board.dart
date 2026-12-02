import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/tracing_engine.dart';
import '../models/glyph.dart';
import '../theme/app_theme.dart';
import 'celebration_overlay.dart';
import 'tracing_painter.dart';

/// 손가락으로 따라 쓰는 판.
/// 획 판정, 다음 획 안내, 축하 애니메이션까지 이 위젯 안에서 끝난다.
class TracingBoard extends StatefulWidget {
  const TracingBoard({
    super.key,
    required this.glyph,
    required this.restartToken,
    required this.onTraceStart,
    required this.onStrokeCompleted,
    required this.onStrokeIndexChanged,
    required this.onLetterCompleted,
    required this.onNextLetter,
    required this.onRetryLetter,
  });

  final GlyphDefinition glyph;

  /// 이 값이 바뀌면 판을 처음부터 다시 시작한다.
  final int restartToken;

  final VoidCallback onTraceStart;
  final ValueChanged<int> onStrokeCompleted;
  final ValueChanged<int> onStrokeIndexChanged;
  final VoidCallback onLetterCompleted;
  final VoidCallback onNextLetter;
  final VoidCallback onRetryLetter;

  @override
  State<TracingBoard> createState() => _TracingBoardState();
}

class _TracingBoardState extends State<TracingBoard>
    with TickerProviderStateMixin {
  static const TracingEngine _engine = TracingEngine();

  late final AnimationController _dashController;
  late final AnimationController _dotController;
  late final AnimationController _pulseController;

  int _strokeIndex = 0;
  List<Offset> _ink = <Offset>[];
  final Map<int, List<Offset>> _completedInk = <int, List<Offset>>{};
  bool _isDrawing = false;
  bool _celebrating = false;
  String? _feedback;
  Timer? _feedbackTimer;

  List<TraceStroke> get _strokes => widget.glyph.strokes;
  TraceStroke get _currentStroke => _strokes[_strokeIndex];

  @override
  void initState() {
    super.initState();
    _dashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant TracingBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.glyph.id != widget.glyph.id ||
        oldWidget.restartToken != widget.restartToken) {
      _reset();
    }
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _dashController.dispose();
    _dotController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _reset() {
    _feedbackTimer?.cancel();
    setState(() {
      _strokeIndex = 0;
      _ink = <Offset>[];
      _completedInk.clear();
      _isDrawing = false;
      _celebrating = false;
      _feedback = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onStrokeIndexChanged(0);
    });
  }

  Offset _normalize(Offset local, Size size) {
    final side = math.min(size.width, size.height);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    ).deflate(side * 0.07);
    return Offset(
      ((local.dx - rect.left) / rect.width).clamp(0.0, 1.0),
      ((local.dy - rect.top) / rect.height).clamp(0.0, 1.0),
    );
  }

  void _handleDown(Offset local, Size size) {
    if (_celebrating) return;
    final point = _normalize(local, size);
    if (!_engine.isNearStart(_currentStroke, point)) {
      _showFeedback('반짝이는 점에서 시작해 볼까?');
      HapticFeedback.selectionClick();
      return;
    }
    widget.onTraceStart();
    HapticFeedback.lightImpact();
    setState(() {
      _isDrawing = true;
      _ink = <Offset>[point];
      _feedback = null;
    });
  }

  void _handleMove(Offset local, Size size) {
    if (!_isDrawing || _celebrating) return;
    final point = _normalize(local, size);
    if (_ink.isNotEmpty && (point - _ink.last).distance < 0.002) return;
    setState(() {
      _ink = <Offset>[..._ink, point];
    });

    // 손가락이 획 끝에 닿으면 손을 떼기 전이라도 완성으로 인정해 준다.
    if (_ink.length >= 5) {
      final judgement = _engine.evaluate(_currentStroke, _ink);
      if (judgement.completed &&
          (point - _currentStroke.end).distance < 0.1) {
        _completeStroke();
      }
    }
  }

  void _handleUp() {
    if (!_isDrawing || _celebrating) return;
    _isDrawing = false;
    if (_ink.isEmpty) return;
    final judgement = _engine.evaluate(_currentStroke, _ink);
    if (judgement.completed) {
      _completeStroke();
      return;
    }

    _showFeedback(judgement.feedback);
    HapticFeedback.selectionClick();
    setState(() {
      _ink = <Offset>[];
    });
  }

  void _completeStroke() {
    final judgement = _engine.evaluate(_currentStroke, _ink);
    if (!judgement.completed) return;
    final finishedIndex = _strokeIndex;
    HapticFeedback.mediumImpact();

    setState(() {
      _completedInk[finishedIndex] = List<Offset>.of(_ink);
      _ink = <Offset>[];
      _isDrawing = false;
      _feedback = '좋아요!';
    });
    widget.onStrokeCompleted(finishedIndex);
    _clearFeedbackLater();

    if (finishedIndex >= _strokes.length - 1) {
      widget.onLetterCompleted();
      setState(() {
        _celebrating = true;
        _feedback = null;
      });
    } else {
      setState(() {
        _strokeIndex = finishedIndex + 1;
      });
      widget.onStrokeIndexChanged(_strokeIndex);
    }
  }

  void _showFeedback(String message) {
    _feedbackTimer?.cancel();
    setState(() => _feedback = message);
    _clearFeedbackLater();
  }

  void _clearFeedbackLater() {
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() => _feedback = null);
    });
  }

  void _restart() {
    _reset();
    widget.onRetryLetter();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) => _handleDown(event.localPosition, size),
                onPointerMove: (event) => _handleMove(event.localPosition, size),
                onPointerUp: (_) => _handleUp(),
                onPointerCancel: (_) => _handleUp(),
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge(<Listenable>[
                      _dashController,
                      _dotController,
                      _pulseController,
                    ]),
                    builder: (context, _) => CustomPaint(
                      size: size,
                      painter: TracingPainter(
                        glyph: widget.glyph,
                        strokeIndex: _strokeIndex,
                        ink: _ink,
                        completedInk: _completedInk,
                        phase: _dashController.value,
                        guideDot: _dotController.value,
                        pulse: _pulseController.value,
                        showGuideDot: !_isDrawing &&
                            !_celebrating &&
                            _ink.isEmpty,
                        celebrating: _celebrating,
                        fontFamily:
                            Theme.of(context).textTheme.bodyMedium?.fontFamily,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ..._buildBadges(),
            if (_celebrating)
              CelebrationOverlay(
                symbol: widget.glyph.symbol,
                name: widget.glyph.name,
                stars: 3,
                strokeCount: widget.glyph.strokeCount,
                onNext: widget.onNextLetter,
                onRetry: _restart,
              ),
          ],
        );
      },
    );
  }

  List<Widget> _buildBadges() {
    final badges = <Widget>[];
    if (_feedback != null && !_celebrating) {
      badges.add(
        Positioned(
          left: 0,
          right: 0,
          bottom: 18,
          child: Center(
            child: AnimatedOpacity(
              opacity: 1,
              duration: const Duration(milliseconds: 180),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.navy.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(Icons.lightbulb_rounded,
                        color: AppTheme.sun, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      _feedback!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return badges;
  }
}
