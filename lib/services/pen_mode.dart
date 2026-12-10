import 'package:flutter/widgets.dart';

import 'progress_store.dart';

/// 펜 전용(손바닥 무시) 모드 — 손가락 터치를 무시하고 S펜·애플펜슬만 받는다.
///
/// 일반 터치펜은 브라우저가 '손가락'과 같은 `touch` 로 알려 주기 때문에
/// 이 모드에서는 쓸 수 없다. 대신 켜 두면 손바닥이 판에 닿아도 펜을 막지 않는다.
/// 켜고 끈 값은 기기(localStorage)에 남겨 앱을 다시 열어도 그대로 쓴다.
class PenMode extends ChangeNotifier {
  PenMode({ProgressStore? store, bool penOnly = false})
      : _store = store ?? createProgressStore(key: penOnlyKey) {
    _penOnly = penOnly;
  }

  /// 펜 전용 켜짐/꺼짐을 담아 두는 저장 칸 이름
  static const String penOnlyKey = 'kids_trace_app.pen_only.v1';

  /// 앱 전체가 함께 쓰는 기본 값 (PenModeScope 가 없을 때 쓴다)
  static final PenMode instance = PenMode();

  final ProgressStore _store;

  bool _penOnly = false;

  /// true 면 손가락 터치를 무시하고 펜(스타일러스)·마우스만 받는다.
  bool get penOnly => _penOnly;

  bool _loaded = false;

  /// 기기에 저장해 둔 값을 읽어 온다. (읽기 전에는 꺼진 상태로 시작)
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final raw = await _store.read();
    if (raw == null) return;
    final value = raw.trim();
    final saved = value == '1' || value.toLowerCase() == 'true';
    if (saved == _penOnly) return;
    _penOnly = saved;
    notifyListeners();
  }

  /// 펜 전용을 켜거나 끈다. 바뀐 값은 곧바로 기기에 저장한다.
  Future<void> setPenOnly(bool value) async {
    if (_penOnly == value) return;
    _penOnly = value;
    notifyListeners();
    await _store.write(value ? '1' : '0');
  }

  Future<void> toggle() => setPenOnly(!_penOnly);
}

/// 앱 위쪽에서 [PenMode] 를 내려 주는 상자.
///
/// 쓰는 판(따라쓰기·낱말·연습장)과 위쪽 막대가 같은 값을 함께 본다.
class PenModeScope extends InheritedNotifier<PenMode> {
  const PenModeScope({
    super.key,
    required PenMode mode,
    required super.child,
  }) : super(notifier: mode);

  /// 이 화면에서 쓰는 펜 설정. 상자가 없으면 앱 기본 값을 쓴다.
  static PenMode of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PenModeScope>();
    return scope?.notifier ?? PenMode.instance;
  }
}
