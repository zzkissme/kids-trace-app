import 'dart:js_interop';

import 'progress_store_base.dart';

/// 웹(태블릿 브라우저)에서 앱을 다시 열어도 진도가 남도록 localStorage 에 저장한다.
class WebProgressStore implements ProgressStore {
  WebProgressStore({this.key = defaultProgressKey});

  final String key;

  @override
  Future<String?> read() async {
    try {
      return _localStorage.getItem(key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String data) async {
    try {
      _localStorage.setItem(key, data);
    } catch (_) {
      // 저장 공간이 막혀 있어도 학습은 계속된다.
    }
  }

  @override
  Future<void> clear() async {
    try {
      _localStorage.removeItem(key);
    } catch (_) {
      // 무시
    }
  }
}

@JS('localStorage')
external _LocalStorage get _localStorage;

extension type _LocalStorage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
  external void removeItem(String key);
}

ProgressStore createPlatformProgressStore({String key = defaultProgressKey}) =>
    WebProgressStore(key: key);
