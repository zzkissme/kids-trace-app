import 'dart:js_interop';

import 'speech_engine.dart';

/// 웹(태블릿 브라우저)에서 브라우저 내장 음성 합성(Web Speech API)으로 글자를 읽는다.
///
/// 음원 파일을 내려받거나 재생하지 않고, 기기에 설치된 한국어 음성을 그때그때
/// 불러 쓰므로 저작권 걱정이 없다.
class WebSpeechEngine implements SpeechEngine {
  const WebSpeechEngine();

  @override
  void speak(
    String text, {
    String language = 'ko-KR',
    double rate = 0.88,
  }) {
    try {
      final synthesis = _speechSynthesis;
      if (synthesis == null || text.trim().isEmpty) return;
      // 아이가 글자를 연달아 눌러도 목소리가 밀리지 않게 앞의 읽기를 끊는다.
      synthesis.cancel();
      final utterance = _Utterance(text)
        ..lang = language
        ..rate = rate
        ..pitch = 1.05
        ..volume = 1.0;
      final voice = _koreanVoice(synthesis);
      if (voice != null) utterance.voice = voice;
      synthesis.speak(utterance);
    } catch (_) {
      // 자동재생 정책·음성 미지원 브라우저에서는 조용히 넘어간다.
    }
  }

  @override
  void stop() {
    try {
      _speechSynthesis?.cancel();
    } catch (_) {
      // 무시
    }
  }

  /// 설치된 음성 중 한국어 음성을 고른다. 없으면 브라우저 기본 음성에 맡긴다.
  _Voice? _koreanVoice(_SpeechSynthesis synthesis) {
    try {
      for (final voice in synthesis.getVoices().toDart) {
        if (voice.lang.toLowerCase().startsWith('ko')) return voice;
      }
    } catch (_) {
      // 음성 목록을 아직 못 읽었을 때(voiceschanged 전)는 기본 음성으로 읽는다.
    }
    return null;
  }
}

SpeechEngine createPlatformSpeechEngine() => const WebSpeechEngine();

@JS('window.speechSynthesis')
external _SpeechSynthesis? get _speechSynthesis;

extension type _SpeechSynthesis._(JSObject _) implements JSObject {
  external void speak(JSObject utterance);
  external void cancel();
  external JSArray<_Voice> getVoices();
}

extension type _Voice._(JSObject _) implements JSObject {
  external String get lang;
}

@JS('SpeechSynthesisUtterance')
extension type _Utterance._(JSObject _) implements JSObject {
  external _Utterance(String text);
  external set lang(String value);
  external set rate(double value);
  external set pitch(double value);
  external set volume(double value);
  external set voice(_Voice value);
}
