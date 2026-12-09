import '../models/glyph.dart';
import 'alphabet_data.dart';
import 'glyph_data.dart';
import 'hangul_composer.dart';

/// 연습장 한 칸에 올 글자 하나.
class PracticeChar {
  const PracticeChar({
    required this.symbol,
    required this.name,
    required this.speakText,
    required this.language,
    required this.strokes,
    required this.tip,
  });

  /// 화면에 크게 보여 줄 글자 (가, A, 1 …)
  final String symbol;

  /// 읽는 이름 (가, 에이, 일 …)
  final String name;

  /// 소리로 읽을 말
  final String speakText;

  /// 읽어 줄 말의 언어
  final String language;

  /// 획 목록 (0~1 정규화 좌표). 비어 있으면 글자 모양만 보여 준다.
  final List<TraceStroke> strokes;

  /// 획 안내 한 줄 (예: `ㄱ + ㅏ`)
  final String tip;

  int get strokeCount => strokes.length;

  bool get isEnglish => language == GlyphDefinition.englishLanguage;
}

/// 연습장에 넣을 글자를 만든다.
///
/// 부모가 입력한 아무 글자나 받아 한 글자씩 [PracticeChar] 로 바꾼다.
///   - 완성형 한글(가~힣)은 초성·중성·종성으로 나눠 획을 조합한다.
///   - 낱자(ㄱ, ㅏ, ㄲ, ㅘ …)는 자모 획 그대로 쓴다.
///   - 숫자(0~9)와 영문(A~Z)은 기존 획 데이터를 쓴다.
///   - 영문 소문자는 대문자로 바꿔 연습한다(앱의 다른 놀이와 같은 대문자 획).
class PracticeInput {
  PracticeInput._();

  /// 한 번에 연습할 수 있는 글자 수 (칸이 너무 많아지지 않게)
  static const int maxLength = 12;

  /// 입력창 아래에 두는 예시
  static const List<String> samples = <String>[
    '가나다',
    '사과',
    '고양이',
    '지우',
    'ABC',
    '123',
  ];

  /// 지난번에 입력한 글자 (앱을 닫으면 사라진다)
  static String lastInput = samples.first;

  /// 받아들일 수 있는 글자만 남기고 다듬는다.
  ///
  /// 소문자는 대문자로, 여러 칸 띄어쓰기는 한 칸으로, 앞뒤 공백은 지운다.
  static String clean(String raw) {
    final buffer = StringBuffer();
    var pendingSpace = false;
    for (final rune in raw.runes) {
      final char = String.fromCharCode(rune);
      if (char.trim().isEmpty) {
        pendingSpace = buffer.isNotEmpty;
        continue;
      }
      final normalized = _normalizeChar(char);
      if (normalized == null) continue;
      if (pendingSpace && buffer.isNotEmpty) buffer.write(' ');
      pendingSpace = false;
      buffer.write(normalized);
      if (buffer.length >= maxLength) break;
    }
    return buffer.toString();
  }

  static String? _normalizeChar(String char) {
    final code = char.runes.first;
    if (HangulComposer.isSyllable(code)) return char;
    // 낱자 (ㄱ~ㅎ, ㅏ~ㅣ, 겹자음·겹모음)
    if (code >= 0x3131 && code <= 0x3163) return char;
    if (code >= 0x30 && code <= 0x39) return char; // 0~9
    if (code >= 0x41 && code <= 0x5A) return char; // A~Z
    if (code >= 0x61 && code <= 0x7A) return char.toUpperCase(); // a~z → A~Z
    return null;
  }

  /// 다듬은 글자를 한 글자씩 연습 카드로 바꾼다.
  static List<PracticeChar> parse(String raw) {
    final cleaned = clean(raw);
    final result = <PracticeChar>[];
    for (final rune in cleaned.runes) {
      final char = String.fromCharCode(rune);
      if (char == ' ') continue;
      final item = _build(char);
      if (item != null) result.add(item);
    }
    return result;
  }

  /// 입력한 글자의 소리를 읽을 때 쓸 언어 (영문만 있으면 영어)
  static String languageOf(String raw) {
    final chars = parse(raw);
    if (chars.isNotEmpty && chars.every((char) => char.isEnglish)) {
      return GlyphDefinition.englishLanguage;
    }
    return GlyphDefinition.koreanLanguage;
  }

  static PracticeChar? _build(String char) {
    final code = char.runes.first;

    if (HangulComposer.isSyllable(code)) {
      final strokes = HangulComposer.strokesOf(code);
      if (strokes.isEmpty) return null;
      return PracticeChar(
        symbol: char,
        name: char,
        speakText: char,
        language: GlyphDefinition.koreanLanguage,
        strokes: strokes,
        tip: HangulComposer.tipOf(code),
      );
    }

    if (code >= 0x3131 && code <= 0x3163) {
      final strokes = HangulComposer.jamoStrokes(char);
      final glyph = _glyphBySymbol(char);
      if (strokes.isEmpty) return null;
      return PracticeChar(
        symbol: char,
        name: glyph?.name ?? char,
        speakText: glyph?.spokenText ?? char,
        language: GlyphDefinition.koreanLanguage,
        strokes: strokes,
        tip: glyph == null ? char : '${glyph.name}(${glyph.strokeCount}획)',
      );
    }

    if (code >= 0x30 && code <= 0x39) {
      final digit = code - 0x30;
      final glyph = GlyphData.numbers.firstWhere(
        (item) => item.symbol == '$digit',
      );
      return PracticeChar(
        symbol: glyph.symbol,
        name: glyph.name,
        speakText: glyph.spokenText,
        language: GlyphDefinition.koreanLanguage,
        strokes: glyph.strokes,
        tip: glyph.tip,
      );
    }

    final upper = char.toUpperCase();
    for (final letter in AlphabetData.letters) {
      if (letter.symbol == upper) {
        return PracticeChar(
          symbol: letter.symbol,
          name: letter.name,
          speakText: letter.spokenText,
          language: letter.language,
          strokes: letter.strokes,
          tip: letter.tip,
        );
      }
    }
    return null;
  }

  static GlyphDefinition? _glyphBySymbol(String symbol) {
    for (final glyph in GlyphData.consonants) {
      if (glyph.symbol == symbol) return glyph;
    }
    for (final glyph in GlyphData.vowels) {
      if (glyph.symbol == symbol) return glyph;
    }
    return null;
  }
}
