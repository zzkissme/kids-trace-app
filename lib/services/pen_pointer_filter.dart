import 'package:flutter/gestures.dart';

/// 그리는 판이 이 포인터 사건을 어떻게 다룰지 알려 주는 답.
enum PenPointerAction {
  /// 쓰지 않는다 (손바닥·손가락, 또는 이미 다른 포인터가 쓰는 중)
  ignore,

  /// 새 획을 시작한다
  start,

  /// 그리던 손가락 획을 버리고 펜 획으로 넘어간다
  takeOver,

  /// 그리던 획에 점을 잇는다
  move,

  /// 획을 끝낸다
  end,
}

/// 그리는 판에 들어오는 손가락·펜 입력을 골라내는 문지기.
///
/// 1. 펜 전용이 켜지면 `touch`(손가락·일반 터치펜)는 모두 무시하고
///    `stylus`·`invertedStylus`(S펜·애플펜슬 지우개 끝)·`mouse` 만 받는다.
/// 2. 펜 전용이 꺼져 있어도 손바닥을 걸러 낸다.
///    - 펜이 판에 닿아 있는 동안에는 손가락이 와도 무시한다. (손바닥이 펜을 막지 않게)
///    - 브라우저가 알려 주는 접촉 반지름이 [palmRadius] 보다 넓으면 손바닥으로 본다.
/// 3. 한 번에 한 포인터만 획을 긋는다. 그리던 손가락 위로 펜이 내려오면
///    손가락 획은 버리고 펜 획을 새로 시작한다.
class PenPointerFilter {
  PenPointerFilter({this.penOnly = false});

  /// 손바닥으로 볼 접촉 반지름 (논리 픽셀). 손가락 끝은 보통 0~20 이다.
  static const double palmRadius = 26.0;

  /// 펜 전용 모드 — 손가락 터치를 모두 무시한다.
  bool penOnly;

  int? _owner;
  PointerDeviceKind? _ownerKind;

  /// 지금 획을 긋고 있는 포인터 번호 (없으면 null)
  int? get ownerPointer => _owner;

  /// 지금 획을 긋고 있는 포인터의 종류
  PointerDeviceKind? get ownerKind => _ownerKind;

  bool get isDrawing => _owner != null;

  /// 펜(스타일러스)인지 — 애플펜슬·S펜과 그 지우개 끝
  static bool isStylus(PointerDeviceKind kind) =>
      kind == PointerDeviceKind.stylus ||
      kind == PointerDeviceKind.invertedStylus;

  /// 손가락처럼 넓게 닿는 입력인지
  static bool isFingerLike(PointerDeviceKind kind) =>
      kind == PointerDeviceKind.touch || kind == PointerDeviceKind.unknown;

  /// 펜 전용일 때 받아 주는 종류인지
  static bool isPenOnlyKind(PointerDeviceKind kind) =>
      isStylus(kind) || kind == PointerDeviceKind.mouse;

  /// 손바닥처럼 넓게 닿았는지 (브라우저가 반지름을 알려 줄 때만)
  static bool isPalmContact(PointerEvent event) =>
      isFingerLike(event.kind) && event.radiusMajor > palmRadius;

  PenPointerAction down(PointerDownEvent event) {
    if (penOnly) {
      // 손가락·일반 터치펜은 아예 받지 않는다.
      if (!isPenOnlyKind(event.kind)) return PenPointerAction.ignore;
      // 펜끼리 겹치면 먼저 닿은 펜이 이어서 쓴다.
      if (_owner != null && _owner != event.pointer) {
        return PenPointerAction.ignore;
      }
      _own(event.pointer, event.kind);
      return PenPointerAction.start;
    }

    // 손바닥처럼 넓게 닿은 손가락은 시작도 하지 않는다.
    if (isPalmContact(event)) return PenPointerAction.ignore;

    // 펜이 이미 그리고 있으면 손가락은 무시한다.
    if (_owner != null) {
      if (isStylus(event.kind) && !isStylus(_ownerKind!)) {
        _own(event.pointer, event.kind);
        return PenPointerAction.takeOver;
      }
      return PenPointerAction.ignore;
    }

    _own(event.pointer, event.kind);
    return PenPointerAction.start;
  }

  PenPointerAction move(PointerMoveEvent event) {
    // 이미 그리던 획은 도중에 펜 전용을 켜도 끝까지 이어 준다.
    if (_owner == null || event.pointer != _owner) {
      return PenPointerAction.ignore;
    }
    return PenPointerAction.move;
  }

  PenPointerAction up(PointerEvent event) {
    if (_owner == null || event.pointer != _owner) {
      return PenPointerAction.ignore;
    }
    _release();
    return PenPointerAction.end;
  }

  /// 화면이 바뀌어 그리던 획을 버릴 때
  void reset() => _release();

  void _own(int pointer, PointerDeviceKind kind) {
    _owner = pointer;
    _ownerKind = kind;
  }

  void _release() {
    _owner = null;
    _ownerKind = null;
  }
}
