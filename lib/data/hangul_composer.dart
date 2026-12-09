import 'dart:ui';

import '../models/glyph.dart';
import 'glyph_data.dart';
import 'stroke_builders.dart';

/// 완성형 한글 한 글자(가~힣)를 획 목록으로 만든다.
///
/// 연습장은 아이가 직접 입력한 아무 글자나 연습해야 하므로, 자음 14자·모음 10자만
/// 있던 기존 [GlyphData]를 초성 19자·중성 21자·종성 28자 전체로 넓혀 쓴다.
///   - 겹자음(ㄲ ㄸ ㅃ ㅆ ㅉ)은 기본 자음을 나란히 두 번 놓아 만든다.
///   - 겹받침(ㄳ ㄵ ㄶ ㄺ ㄻ ㄼ ㄽ ㄾ ㄿ ㅀ ㅄ)은 두 자음을 좌우로 놓아 만든다.
///   - 겹모음(ㅐ ㅒ ㅔ ㅖ ㅘ ㅙ ㅚ ㅝ ㅞ ㅟ ㅢ)은 기본 모음의 획을 조합해 만든다.
/// 초성·중성·종성은 모음의 모양(세로모음·가로모음·겹모음)에 따라 자리를 잡는다.
/// 좌표는 모두 0~1 정규화 공간에 직접 계산한 값이며, 외부 글꼴 윤곽선·그림은
/// 전혀 쓰지 않는다. (저작권 안전: 사실인 획순 정보만으로 직접 그린다)
class HangulComposer {
  HangulComposer._();

  static const int syllableStart = 0xAC00;
  static const int syllableEnd = 0xD7A3;

  /// 초성 19자
  static const List<String> choseong = <String>[
    'ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ',
    'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
  ];

  /// 중성 21자
  static const List<String> jungseong = <String>[
    'ㅏ', 'ㅐ', 'ㅑ', 'ㅒ', 'ㅓ', 'ㅔ', 'ㅕ', 'ㅖ', 'ㅗ', 'ㅘ', 'ㅙ',
    'ㅚ', 'ㅛ', 'ㅜ', 'ㅝ', 'ㅞ', 'ㅟ', 'ㅠ', 'ㅡ', 'ㅢ', 'ㅣ',
  ];

  /// 종성 28자 (첫 칸은 받침 없음)
  static const List<String> jongseong = <String>[
    '', 'ㄱ', 'ㄲ', 'ㄳ', 'ㄴ', 'ㄵ', 'ㄶ', 'ㄷ', 'ㄹ', 'ㄺ', 'ㄻ',
    'ㄼ', 'ㄽ', 'ㄾ', 'ㄿ', 'ㅀ', 'ㅁ', 'ㅂ', 'ㅄ', 'ㅅ', 'ㅆ', 'ㅇ',
    'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
  ];

  static bool isSyllable(int code) =>
      code >= syllableStart && code <= syllableEnd;

  /// 완성형 한글을 초성·중성·종성으로 나눈다.
  static ({String cho, String jung, String? jong}) decompose(int code) {
    final offset = (code - syllableStart).clamp(0, 11171);
    final choIndex = offset ~/ 588;
    final jungIndex = (offset % 588) ~/ 28;
    final jongIndex = offset % 28;
    return (
      cho: choseong[choIndex],
      jung: jungseong[jungIndex],
      jong: jongIndex == 0 ? null : jongseong[jongIndex],
    );
  }

  /// 화면에 보여 줄 짧은 안내 (예: `ㄱ + ㅏ + ㅇ`)
  static String tipOf(int code) {
    final parts = decompose(code);
    final jong = parts.jong;
    return jong == null
        ? '${parts.cho} + ${parts.jung}'
        : '${parts.cho} + ${parts.jung} + $jong';
  }

  /// 완성형 한글 한 글자의 획 목록.
  static List<TraceStroke> strokesOf(int code) {
    if (!isSyllable(code)) return const <TraceStroke>[];
    final offset = code - syllableStart;
    final choIndex = offset ~/ 588;
    final jungIndex = (offset % 588) ~/ 28;
    final jongIndex = offset % 28;
    final cho = choseong[choIndex];
    final jung = jungseong[jungIndex];
    final jong = jongIndex == 0 ? null : jongseong[jongIndex];

    final layout = _layoutFor(jungIndex, hasJong: jong != null);
    return <TraceStroke>[
      ..._place(_consonantStrokes(cho), layout.cho),
      ..._place(_vowelStrokes(jung), layout.jung),
      if (jong != null) ..._place(_consonantStrokes(jong), layout.jong),
    ];
  }

  /// 낱자(ㄱ, ㅏ, ㄲ, ㅘ …) 한 글자의 획. 연습장에서 자모를 따로 입력했을 때 쓴다.
  static List<TraceStroke> jamoStrokes(String symbol) {
    final consonant = _consonantStrokes(symbol);
    if (consonant.isNotEmpty) return consonant;
    final vowel = _vowelStrokes(symbol);
    if (vowel.isNotEmpty) return vowel;
    return const <TraceStroke>[];
  }

  // ------------------------------------------------------------ 자리 잡기

  /// 모음이 세로로 선 모양 — 자음을 왼쪽에, 모음을 오른쪽에 둔다.
  static const Set<int> _verticalVowels = <int>{0, 1, 2, 3, 4, 5, 6, 7, 20};

  /// 모음이 가로로 눕은 모양 — 자음을 위에, 모음을 아래에 둔다.
  static const Set<int> _horizontalVowels = <int>{8, 12, 13, 17, 18};

  static _GlyphLayout _layoutFor(int jungIndex, {required bool hasJong}) {
    if (_verticalVowels.contains(jungIndex)) {
      return hasJong
          ? const _GlyphLayout(
              cho: _Box(0.02, 0.03, 0.60, 0.56),
              jung: _Box(0.10, 0.02, 1.00, 0.58),
              jong: _Box(0.18, 0.62, 0.64, 0.36),
            )
          : const _GlyphLayout(
              cho: _Box(0.02, 0.04, 0.60, 0.92),
              jung: _Box(0.10, 0.03, 1.00, 0.94),
              jong: _Box(0, 0, 0, 0),
            );
    }
    if (_horizontalVowels.contains(jungIndex)) {
      return hasJong
          ? const _GlyphLayout(
              cho: _Box(0.18, 0.03, 0.64, 0.42),
              jung: _Box(0.10, 0.30, 0.80, 0.40),
              jong: _Box(0.18, 0.62, 0.64, 0.34),
            )
          : const _GlyphLayout(
              cho: _Box(0.18, 0.04, 0.64, 0.50),
              jung: _Box(0.10, 0.36, 0.80, 0.56),
              jong: _Box(0, 0, 0, 0),
            );
    }
    // 겹모음(ㅘ ㅙ ㅚ ㅝ ㅞ ㅟ ㅢ) — 자음은 왼쪽 위, 모음은 오른쪽 아래까지 넓게.
    return hasJong
        ? const _GlyphLayout(
            cho: _Box(0.02, 0.03, 0.54, 0.42),
            jung: _Box(0.00, 0.03, 1.00, 0.64),
            jong: _Box(0.18, 0.66, 0.64, 0.30),
          )
        : const _GlyphLayout(
            cho: _Box(0.02, 0.04, 0.54, 0.56),
            jung: _Box(0.00, 0.03, 1.00, 0.95),
            jong: _Box(0, 0, 0, 0),
          );
  }

  /// 낱자 좌표(0~1)를 자리(박스)에 그대로 옮겨 넣는다.
  ///
  /// 각 낱자 획은 이미 자기 여백을 가진 좌표로 그려져 있어(ㄱ은 x 0.24~0.76 등),
  /// 박스 크기만큼 늘이고 옮기면 글자 안의 비율이 그대로 유지된다.
  static List<TraceStroke> _place(List<TraceStroke> strokes, _Box box) {
    if (strokes.isEmpty) return const <TraceStroke>[];
    return <TraceStroke>[
      for (final stroke in strokes)
        StrokeBuilder.map(
          stroke,
          sx: box.w,
          sy: box.h,
          xOffset: box.x,
          yOffset: box.y,
        ),
    ];
  }

  // ------------------------------------------------------------ 자음

  /// 겹자음을 이루는 두 자음
  static const Map<String, List<String>> _consonantPairs =
      <String, List<String>>{
    'ㄲ': <String>['ㄱ', 'ㄱ'],
    'ㄸ': <String>['ㄷ', 'ㄷ'],
    'ㅃ': <String>['ㅂ', 'ㅂ'],
    'ㅆ': <String>['ㅅ', 'ㅅ'],
    'ㅉ': <String>['ㅈ', 'ㅈ'],
    'ㄳ': <String>['ㄱ', 'ㅅ'],
    'ㄵ': <String>['ㄴ', 'ㅈ'],
    'ㄶ': <String>['ㄴ', 'ㅎ'],
    'ㄺ': <String>['ㄹ', 'ㄱ'],
    'ㄻ': <String>['ㄹ', 'ㅁ'],
    'ㄼ': <String>['ㄹ', 'ㅂ'],
    'ㄽ': <String>['ㄹ', 'ㅅ'],
    'ㄾ': <String>['ㄹ', 'ㅌ'],
    'ㄿ': <String>['ㄹ', 'ㅍ'],
    'ㅀ': <String>['ㄹ', 'ㅎ'],
    'ㅄ': <String>['ㅂ', 'ㅅ'],
  };

  static List<TraceStroke> _consonantStrokes(String symbol) {
    final base = _baseConsonant(symbol);
    if (base != null) return base;
    final pair = _consonantPairs[symbol];
    if (pair == null) return const <TraceStroke>[];
    final left = _baseConsonant(pair[0]) ?? const <TraceStroke>[];
    final right = _baseConsonant(pair[1]) ?? const <TraceStroke>[];
    return <TraceStroke>[
      ..._place(left, const _Box(0.02, 0.02, 0.46, 0.96)),
      ..._place(right, const _Box(0.52, 0.02, 0.46, 0.96)),
    ];
  }

  static List<TraceStroke>? _baseConsonant(String symbol) {
    for (final glyph in GlyphData.consonants) {
      if (glyph.symbol == symbol) return glyph.strokes;
    }
    return null;
  }

  // ------------------------------------------------------------ 모음

  static List<TraceStroke> _vowelStrokes(String symbol) {
    for (final glyph in GlyphData.vowels) {
      if (glyph.symbol == symbol) return glyph.strokes;
    }
    final compound = _compoundVowel(symbol);
    if (compound != null) return compound;
    return const <TraceStroke>[];
  }

  static TraceStroke _line(Offset from, Offset to, String hint) =>
      StrokeBuilder.polyline(<Offset>[from, to], hint: hint);

  /// 기본 모음 10자에 없는 겹모음. 한 칸 좌표에 기본 모음의 획을 이어 붙여 그린다.
  static List<TraceStroke>? _compoundVowel(String symbol) {
    switch (symbol) {
      // ㅏ + ㅣ
      case 'ㅐ':
        return <TraceStroke>[
          _line(const Offset(0.50, 0.10), const Offset(0.50, 0.90), 'ㅏ 세로로 쭉!'),
          _line(const Offset(0.50, 0.50), const Offset(0.66, 0.50), 'ㅏ 오른쪽으로!'),
          _line(const Offset(0.80, 0.10), const Offset(0.80, 0.90), 'ㅣ 세로로 쭉!'),
        ];
      // ㅓ + ㅣ
      case 'ㅔ':
        return <TraceStroke>[
          _line(const Offset(0.34, 0.50), const Offset(0.50, 0.50), 'ㅓ 왼쪽에서 오른쪽!'),
          _line(const Offset(0.50, 0.10), const Offset(0.50, 0.90), 'ㅓ 세로로 쭉!'),
          _line(const Offset(0.80, 0.10), const Offset(0.80, 0.90), 'ㅣ 세로로 쭉!'),
        ];
      // ㅑ + ㅣ
      case 'ㅒ':
        return <TraceStroke>[
          _line(const Offset(0.46, 0.08), const Offset(0.46, 0.90), 'ㅑ 세로로 쭉!'),
          _line(const Offset(0.46, 0.34), const Offset(0.62, 0.34), 'ㅑ 위쪽으로!'),
          _line(const Offset(0.46, 0.66), const Offset(0.62, 0.66), 'ㅑ 아래쪽으로!'),
          _line(const Offset(0.78, 0.10), const Offset(0.78, 0.90), 'ㅣ 세로로 쭉!'),
        ];
      // ㅕ + ㅣ
      case 'ㅖ':
        return <TraceStroke>[
          _line(const Offset(0.30, 0.34), const Offset(0.46, 0.34), 'ㅕ 위쪽으로!'),
          _line(const Offset(0.30, 0.66), const Offset(0.46, 0.66), 'ㅕ 아래쪽으로!'),
          _line(const Offset(0.46, 0.08), const Offset(0.46, 0.90), 'ㅕ 세로로 쭉!'),
          _line(const Offset(0.78, 0.10), const Offset(0.78, 0.90), 'ㅣ 세로로 쭉!'),
        ];
      // ㅗ + ㅏ
      case 'ㅘ':
        return <TraceStroke>[
          _line(const Offset(0.34, 0.42), const Offset(0.34, 0.72), 'ㅗ 아래로 짧게!'),
          _line(const Offset(0.08, 0.72), const Offset(0.64, 0.72), 'ㅗ 가로로 쭉!'),
          _line(const Offset(0.82, 0.14), const Offset(0.82, 0.92), 'ㅏ 세로로 쭉!'),
          _line(const Offset(0.82, 0.52), const Offset(0.98, 0.52), 'ㅏ 오른쪽으로!'),
        ];
      // ㅗ + ㅐ
      case 'ㅙ':
        return <TraceStroke>[
          _line(const Offset(0.28, 0.42), const Offset(0.28, 0.72), 'ㅗ 아래로 짧게!'),
          _line(const Offset(0.06, 0.72), const Offset(0.56, 0.72), 'ㅗ 가로로 쭉!'),
          _line(const Offset(0.66, 0.14), const Offset(0.66, 0.92), 'ㅏ 세로로 쭉!'),
          _line(const Offset(0.66, 0.52), const Offset(0.78, 0.52), 'ㅏ 오른쪽으로!'),
          _line(const Offset(0.90, 0.14), const Offset(0.90, 0.92), 'ㅣ 세로로 쭉!'),
        ];
      // ㅗ + ㅣ
      case 'ㅚ':
        return <TraceStroke>[
          _line(const Offset(0.30, 0.42), const Offset(0.30, 0.72), 'ㅗ 아래로 짧게!'),
          _line(const Offset(0.08, 0.72), const Offset(0.62, 0.72), 'ㅗ 가로로 쭉!'),
          _line(const Offset(0.84, 0.12), const Offset(0.84, 0.92), 'ㅣ 세로로 쭉!'),
        ];
      // ㅜ + ㅓ
      case 'ㅝ':
        return <TraceStroke>[
          _line(const Offset(0.08, 0.30), const Offset(0.64, 0.30), 'ㅜ 가로로 쭉!'),
          _line(const Offset(0.36, 0.30), const Offset(0.36, 0.62), 'ㅜ 아래로 짧게!'),
          _line(const Offset(0.64, 0.52), const Offset(0.80, 0.52), 'ㅓ 왼쪽에서 오른쪽!'),
          _line(const Offset(0.80, 0.12), const Offset(0.80, 0.92), 'ㅓ 세로로 쭉!'),
        ];
      // ㅜ + ㅔ
      case 'ㅞ':
        return <TraceStroke>[
          _line(const Offset(0.06, 0.30), const Offset(0.56, 0.30), 'ㅜ 가로로 쭉!'),
          _line(const Offset(0.30, 0.30), const Offset(0.30, 0.62), 'ㅜ 아래로 짧게!'),
          _line(const Offset(0.58, 0.52), const Offset(0.70, 0.52), 'ㅓ 왼쪽에서 오른쪽!'),
          _line(const Offset(0.70, 0.12), const Offset(0.70, 0.92), 'ㅓ 세로로 쭉!'),
          _line(const Offset(0.88, 0.12), const Offset(0.88, 0.92), 'ㅣ 세로로 쭉!'),
        ];
      // ㅜ + ㅣ
      case 'ㅟ':
        return <TraceStroke>[
          _line(const Offset(0.08, 0.30), const Offset(0.64, 0.30), 'ㅜ 가로로 쭉!'),
          _line(const Offset(0.36, 0.30), const Offset(0.36, 0.62), 'ㅜ 아래로 짧게!'),
          _line(const Offset(0.84, 0.12), const Offset(0.84, 0.92), 'ㅣ 세로로 쭉!'),
        ];
      // ㅡ + ㅣ
      case 'ㅢ':
        return <TraceStroke>[
          _line(const Offset(0.08, 0.54), const Offset(0.66, 0.54), 'ㅡ 가로로 쭉!'),
          _line(const Offset(0.84, 0.12), const Offset(0.84, 0.92), 'ㅣ 세로로 쭉!'),
        ];
      default:
        return null;
    }
  }
}

/// 0~1 정규화 공간 안의 작은 사각 자리.
class _Box {
  const _Box(this.x, this.y, this.w, this.h);

  final double x;
  final double y;
  final double w;
  final double h;
}

/// 초성·중성·종성이 들어갈 자리.
class _GlyphLayout {
  const _GlyphLayout({
    required this.cho,
    required this.jung,
    required this.jong,
  });

  final _Box cho;
  final _Box jung;
  final _Box jong;
}
