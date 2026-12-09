import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// 웹에서 브라우저 전체화면 API 로 화면을 꽉 채운다.
///
/// 사파리 아이폰처럼 기기 전체화면을 막아 둔 브라우저가 있어서, 되는지
/// 먼저 확인하고 안 되면 false 를 돌려준다(부르는 쪽이 안내를 띄운다).
///
/// 외부 라이브러리 없이 브라우저 기본 기능만 쓴다.
@JS('document')
external JSObject get _document;

class Fullscreen {
  Fullscreen._();

  static const List<String> _enterMethods = <String>[
    'requestFullscreen',
    'webkitRequestFullscreen',
    'webkitRequestFullScreen',
    'msRequestFullscreen',
  ];

  static const List<String> _exitMethods = <String>[
    'exitFullscreen',
    'webkitExitFullscreen',
    'webkitCancelFullScreen',
    'msExitFullscreen',
  ];

  static const List<String> _fullscreenKeys = <String>[
    'fullscreenElement',
    'webkitFullscreenElement',
    'webkitCurrentFullScreenElement',
    'msFullscreenElement',
  ];

  static final List<JSFunction> _listeners = <JSFunction>[];

  static JSObject? get _root {
    final element = _document['documentElement'];
    return element.isA<JSObject>() ? element as JSObject : null;
  }

  static bool get isSupported {
    final enabled = _document['fullscreenEnabled'];
    if (enabled.isA<JSBoolean>() && (enabled as JSBoolean).toDart) return true;
    final webkit = _document['webkitFullscreenEnabled'];
    return webkit.isA<JSBoolean>() && (webkit as JSBoolean).toDart;
  }

  static bool get isActive {
    for (final key in _fullscreenKeys) {
      final value = _document[key];
      if (value != null && value.isA<JSObject>()) return true;
    }
    return false;
  }

  /// 전체화면으로 들어간다. 브라우저가 거부하면 false.
  static Future<bool> enter() async {
    if (isActive) return true;
    final root = _root;
    if (root == null) return false;
    for (final method in _enterMethods) {
      try {
        final promise = root.callMethod<JSAny?>(method.toJS);
        await _settle(promise);
        return isActive;
      } catch (_) {
        // 이 브라우저에 없는 이름이면 다음 이름으로 넘어간다.
      }
    }
    return false;
  }

  /// 전체화면에서 나온다. 이미 나와 있으면 true.
  static Future<bool> exit() async {
    if (!isActive) return true;
    for (final method in _exitMethods) {
      try {
        final promise = _document.callMethod<JSAny?>(method.toJS);
        await _settle(promise);
        return !isActive;
      } catch (_) {
        // 다음 이름으로 넘어간다.
      }
    }
    return !isActive;
  }

  /// 브라우저 전체화면 상태가 바뀔 때(예: Esc 키) 알려 준다.
  static void watch(void Function(bool active) onChanged) {
    final listener = ((JSAny? event) => onChanged(isActive)).toJS;
    _listeners.add(listener);
    for (final type in const <String>['fullscreenchange', 'webkitfullscreenchange']) {
      try {
        _document.callMethod<JSAny?>(
          'addEventListener'.toJS,
          type.toJS,
          listener,
        );
      } catch (_) {
        // 이벤트를 못 걸어도 전체화면 자체는 쓸 수 있다.
      }
    }
  }

  /// 브라우저가 돌려준 약속(promise)이 끝날 때까지 기다린다. 실패는 삼킨다.
  static Future<void> _settle(JSAny? result) async {
    if (!result.isA<JSPromise<JSAny?>>()) return;
    try {
      await (result as JSPromise<JSAny?>).toDart;
    } catch (_) {
      // 사용자가 거부했거나 브라우저 정책에 막힌 경우.
    }
  }
}
