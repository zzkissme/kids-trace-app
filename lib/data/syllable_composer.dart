import '../models/glyph.dart';
import 'glyph_data.dart';
import 'stroke_builders.dart';

/// 자음과 모음을 골라 한 글자를 만든다 (자모 조립).
///
/// 한글은 자음과 모음의 자리에 따라 모양이 달라진다.
///   - ㅏ ㅑ ㅓ ㅕ ㅣ 처럼 세로로 선 모음은 자음 **오른쪽**에 놓는다.
///   - ㅗ ㅛ ㅜ ㅠ ㅡ 처럼 가로로 눕은 모음은 자음 **아래**에 놓는다.
/// 자음은 그 자리에 맞게 줄이고 옮겨, 완성된 글자가 한 칸 안에 들어오게 한다.
class SyllableComposer {
  SyllableComposer._();

  /// 세로로 선 모음 (자음 오른쪽에 놓는 모음)
  static const Set<String> _verticalVowels = <String>{
    'ㅏ',
    'ㅑ',
    'ㅓ',
    'ㅕ',
    'ㅣ',
  };

  static bool isVerticalVowel(String symbol) =>
      _verticalVowels.contains(symbol);

  /// 자음 + 모음 → 완성 글자.
  static GlyphDefinition compose(
    GlyphDefinition consonant,
    GlyphDefinition vowel,
  ) {
    final vertical = isVerticalVowel(vowel.symbol);
    final strokes = <TraceStroke>[
      if (vertical)
        for (final stroke in consonant.strokes)
          StrokeBuilder.map(
            stroke,
            sx: 0.6,
            sy: 0.9,
            xOffset: 0.02,
            yOffset: 0.05,
          )
      else
        for (final stroke in consonant.strokes)
          StrokeBuilder.map(
            stroke,
            sx: 0.62,
            sy: 0.5,
            xOffset: 0.19,
            yOffset: 0.04,
          ),
      if (vertical)
        for (final stroke in vowel.strokes)
          StrokeBuilder.map(
            stroke,
            sy: 0.95,
            xOffset: 0.12,
            yOffset: 0.03,
          )
      else
        for (final stroke in vowel.strokes)
          StrokeBuilder.map(
            stroke,
            sx: 0.8,
            sy: 0.55,
            xOffset: 0.1,
            yOffset: 0.38,
          ),
    ];

    final symbol = _symbolOf(consonant.symbol, vowel.symbol);
    return GlyphDefinition(
      id: 'syl_${consonant.id.replaceFirst('c_', '')}_'
          '${vowel.id.replaceFirst('v_', '')}',
      symbol: symbol,
      name: symbol,
      category: GlyphCategory.composed,
      strokes: strokes,
      tip: '${consonant.symbol} + ${vowel.symbol} = $symbol!',
    );
  }

  /// 자음·모음 글자에서 완성 글자를 만든다.
  ///
  /// 초성 14자와 기본 모음 10자의 유니코드 조합 규칙을 그대로 쓴다.
  static String _symbolOf(String consonantSymbol, String vowelSymbol) {
    const consonants = <String>[
      'ㄱ',
      'ㄲ',
      'ㄴ',
      'ㄷ',
      'ㄸ',
      'ㄹ',
      'ㅁ',
      'ㅂ',
      'ㅃ',
      'ㅅ',
      'ㅆ',
      'ㅇ',
      'ㅈ',
      'ㅉ',
      'ㅊ',
      'ㅋ',
      'ㅌ',
      'ㅍ',
      'ㅎ',
    ];
    const vowels = <String>[
      'ㅏ',
      'ㅐ',
      'ㅑ',
      'ㅒ',
      'ㅓ',
      'ㅔ',
      'ㅕ',
      'ㅖ',
      'ㅗ',
      'ㅘ',
      'ㅙ',
      'ㅚ',
      'ㅛ',
      'ㅜ',
      'ㅝ',
      'ㅞ',
      'ㅟ',
      'ㅠ',
      'ㅡ',
      'ㅢ',
      'ㅣ',
    ];
    final consonantIndex = consonants.indexOf(consonantSymbol);
    final vowelIndex = vowels.indexOf(vowelSymbol);
    if (consonantIndex < 0 || vowelIndex < 0) return consonantSymbol;
    const syllableStart = 0xAC00;
    return String.fromCharCode(
      syllableStart + (consonantIndex * 21 + vowelIndex) * 28,
    );
  }

  /// 조립에 쓸 자음 14자 (기존 획 데이터 그대로)
  static List<GlyphDefinition> get consonants => GlyphData.consonants;

  /// 조립에 쓸 기본 모음 10자
  static List<GlyphDefinition> get vowels => GlyphData.vowels;

  /// 고른 자음·모음으로 만들 수 있는 글자 하나 (기본값 ㄱ + ㅏ = 가)
  static GlyphDefinition defaultSyllable() => compose(
        GlyphData.consonants.first,
        GlyphData.vowels.first,
      );
}
