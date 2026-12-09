/// 브라우저 전체화면 API 가 없는 곳(앱·테스트)에서 쓰는 빈 구현.
class Fullscreen {
  Fullscreen._();

  /// 이 기기에서 브라우저 전체화면을 쓸 수 있는지
  static bool get isSupported => false;

  /// 지금 브라우저 전체화면인지
  static bool get isActive => false;

  /// 전체화면으로 들어간다. 들어가지 못하면 false.
  static Future<bool> enter() async => false;

  /// 전체화면에서 나온다. 나오지 못하면 false.
  static Future<bool> exit() async => false;

  /// 브라우저 전체화면 상태가 바뀌면 알려 준다 (없는 곳에서는 아무 일도 없다).
  static void watch(void Function(bool active) onChanged) {}
}
