import '../../models/glyph.dart';
import 'speech_engine.dart';
import 'speech_engine_stub.dart'
    if (dart.library.js_interop) 'speech_engine_web.dart' as platform;

export 'speech_engine.dart';

/// 따라쓰기 글자를 소리 내어 읽어 주는 도우미.
///
/// 한글·숫자는 글자 이름(`기역`, `아`, `일` ...)을 그대로 한국어로 읽고,
/// 영어 알파벳·낱말은 영어 음성으로 읽는다. 그래서 화면 표기와 들리는 소리가 같다.
/// 테스트에서는 [engine] 에 기록용 엔진을 넣어 어떤 글자를 읽었는지 확인한다.
class LetterSpeaker {
  LetterSpeaker({SpeechEngine? engine})
      : _engine = engine ?? platform.createPlatformSpeechEngine();

  final SpeechEngine _engine;

  /// 한국어로 읽는다.
  static const String language = GlyphDefinition.koreanLanguage;

  /// 영어로 읽는다.
  static const String englishLanguage = GlyphDefinition.englishLanguage;

  /// 5살 아이가 따라 말하기 좋은 속도(1.0 이 보통).
  static const double rate = 0.88;

  /// 영어는 조금 더 천천히 읽어 준다.
  static const double englishRate = 0.8;

  /// 이 글자를 읽을 때 소리 낼 말. (`기역`, `아`, `일`, `A`, `Apple` ...)
  String textFor(GlyphDefinition glyph) => glyph.spokenText;

  /// 이 글자를 읽을 언어.
  String languageFor(GlyphDefinition glyph) => glyph.language;

  void speakGlyph(GlyphDefinition glyph) => speakText(
        textFor(glyph),
        language: languageFor(glyph),
        rate: languageFor(glyph) == englishLanguage ? englishRate : rate,
      );

  void speakText(
    String text, {
    String language = language,
    double? rate,
  }) {
    final spoken = text.trim();
    if (spoken.isEmpty) return;
    _engine.speak(
      spoken,
      language: language,
      rate: rate ??
          (language == englishLanguage ? englishRate : LetterSpeaker.rate),
    );
  }

  void stop() => _engine.stop();
}
