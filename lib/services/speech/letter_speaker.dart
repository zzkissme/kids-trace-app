import '../../models/glyph.dart';
import 'speech_engine.dart';
import 'speech_engine_stub.dart'
    if (dart.library.js_interop) 'speech_engine_web.dart' as platform;

export 'speech_engine.dart';

/// 따라쓰기 글자를 소리 내어 읽어 주는 도우미.
///
/// 글자 이름(`기역`, `아`, `일` ...)을 그대로 읽으므로 화면 표기와 들리는 소리가 같다.
/// 테스트에서는 [engine] 에 기록용 엔진을 넣어 어떤 글자를 읽었는지 확인한다.
class LetterSpeaker {
  LetterSpeaker({SpeechEngine? engine})
      : _engine = engine ?? platform.createPlatformSpeechEngine();

  final SpeechEngine _engine;

  /// 한국어로 읽는다.
  static const String language = 'ko-KR';

  /// 5살 아이가 따라 말하기 좋은 속도(1.0 이 보통).
  static const double rate = 0.88;

  /// 이 글자를 읽을 때 소리 낼 말. (`기역`, `아`, `일`, `십` ...)
  String textFor(GlyphDefinition glyph) => glyph.name;

  void speakGlyph(GlyphDefinition glyph) => speakText(textFor(glyph));

  void speakText(String text) {
    final spoken = text.trim();
    if (spoken.isEmpty) return;
    _engine.speak(spoken, language: language, rate: rate);
  }

  void stop() => _engine.stop();
}
