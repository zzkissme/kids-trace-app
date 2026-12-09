/// 브라우저(웹) 전체화면을 켜고 끄는 도우미.
///
/// 웹에서는 브라우저 전체화면 API 를 쓰고, 앱(안드로이드·iOS)에서는
/// 아무 일도 하지 않는 빈 구현이 쓰인다.
library;

export 'fullscreen_stub.dart' if (dart.library.js_interop) 'fullscreen_web.dart';
