import 'package:flutter/widgets.dart';

import '../services/pen_mode.dart';
import '../services/pen_pointer_filter.dart';

/// 그리는 판의 손가락·펜 입력을 [PenPointerFilter] 로 걸러서 넘겨 준다.
///
/// 쓰는 판마다 `Listener` 를 직접 달던 자리에 이 위젯을 대신 두면,
/// 펜 전용(손바닥 무시) 설정이 모든 판에 똑같이 적용된다.
class PenStrokeListener extends StatefulWidget {
  const PenStrokeListener({
    super.key,
    required this.child,
    required this.onDown,
    required this.onMove,
    required this.onUp,
    this.onCancel,
    this.penMode,
  });

  final Widget child;

  /// 획을 시작한다 (판 안의 지역 좌표)
  final ValueChanged<Offset> onDown;

  /// 획에 점을 잇는다
  final ValueChanged<Offset> onMove;

  /// 획을 끝낸다 (판정·저장은 각 판이 한다)
  final VoidCallback onUp;

  /// 그리던 획을 버린다 — 펜이 손가락 획 위로 내려왔을 때.
  /// 넣지 않으면 [onUp] 으로 끝낸다.
  final VoidCallback? onCancel;

  /// 시험에서 펜 설정을 직접 넣을 때 쓴다. 없으면 [PenModeScope] 를 본다.
  final PenMode? penMode;

  @override
  State<PenStrokeListener> createState() => _PenStrokeListenerState();
}

class _PenStrokeListenerState extends State<PenStrokeListener> {
  final PenPointerFilter _filter = PenPointerFilter();
  PenMode? _mode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mode = widget.penMode ?? PenModeScope.of(context);
  }

  void _handleDown(PointerDownEvent event) {
    _filter.penOnly = _mode?.penOnly ?? false;
    switch (_filter.down(event)) {
      case PenPointerAction.ignore:
        return;
      case PenPointerAction.start:
        widget.onDown(event.localPosition);
      case PenPointerAction.takeOver:
        _cancelStroke();
        widget.onDown(event.localPosition);
      case PenPointerAction.move:
      case PenPointerAction.end:
        return;
    }
  }

  void _handleMove(PointerMoveEvent event) {
    _filter.penOnly = _mode?.penOnly ?? false;
    if (_filter.move(event) != PenPointerAction.move) return;
    widget.onMove(event.localPosition);
  }

  void _handleUp(PointerEvent event) {
    if (_filter.up(event) != PenPointerAction.end) return;
    widget.onUp();
  }

  void _cancelStroke() {
    final cancel = widget.onCancel;
    if (cancel != null) {
      cancel();
      return;
    }
    widget.onUp();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _handleDown,
      onPointerMove: _handleMove,
      onPointerUp: _handleUp,
      onPointerCancel: _handleUp,
      child: widget.child,
    );
  }
}
