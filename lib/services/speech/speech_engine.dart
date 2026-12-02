/// 글자 읽기(음성 합성) 엔진 인터페이스.
///
/// 외부 음원 파일을 하나도 쓰지 않는다. 웹에서는 브라우저에 내장된
/// Web Speech API 가, 안드로이드 앱에서는 같은 인터페이스의 다른 구현(예: flutter_tts)이
/// 이 자리에 들어간다.
library;

/// 글자를 소리 내어 읽어 주는 최소 기능.
abstract class SpeechEngine {
  /// [text] 를 [language] 발음으로 [rate] 속도(1.0 이 보통)로 읽는다.
  ///
  /// 읽기가 막혀 있어도(자동재생 정책, 음성 미지원 브라우저) 예외를 던지지 않는다.
  void speak(String text, {String language = 'ko-KR', double rate = 0.88});

  /// 읽고 있거나 대기 중인 소리를 모두 멈춘다.
  void stop();
}

/// 소리 읽기를 지원하지 않는 환경(테스트·데스크톱)에서 쓰는 조용한 엔진.
class SilentSpeechEngine implements SpeechEngine {
  const SilentSpeechEngine();

  @override
  void speak(String text, {String language = 'ko-KR', double rate = 0.88}) {}

  @override
  void stop() {}
}
