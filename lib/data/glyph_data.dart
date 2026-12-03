import 'dart:math' as math;
import 'dart:ui';

import '../models/glyph.dart';

/// 획순 데이터
///
/// 국립국어원은 "자음의 획수는 어문 규범에서 정하는 사항이 아니다"라고 밝히고 있어
/// (온라인가나다, 2025-08-05), 이 앱은 초등 국어 쓰기 지도에서 쓰이는 **필획(한 번에
/// 이어 긋는 선) 기준** 획수표를 따랐다.
///
///   ㄱ1 · ㄴ1 · ㄷ2 · ㄹ3 · ㅁ3 · ㅂ4 · ㅅ2 · ㅇ1
///   ㅈ3 · ㅊ4 · ㅋ2 · ㅌ3 · ㅍ4 · ㅎ3
///
/// 모음은 초등 국어 쓰기 지도에서 쓰는 순서를 그대로 따른다 — 세로획은 위에서 아래로,
/// 가로획은 왼쪽에서 오른쪽으로, ㅗ·ㅛ은 세로획 다음에 가로획, ㅜ·ㅠ은 가로획 다음에
/// 세로획을 긋는다.
///   ㅏ2 · ㅑ3 · ㅓ2 · ㅕ3 · ㅗ2 · ㅛ3 · ㅜ2 · ㅠ3 · ㅡ1 · ㅣ1
///
/// ㅈ·ㅊ은 교재에 따라 2획·3획(ㅊ은 3획·4획)으로 갈리는데, 아이가 모양을 이해하기 쉬운
/// '가로 + 왼쪽 삐침 + 오른쪽 삐침' 3획(ㅊ은 꼭지 포함 4획)으로 그린다.
/// 좌표는 모두 0~1 정규화 공간에 직접 계산해 넣은 값이며, 어떤 외부 그림·폰트 윤곽선도
/// 복사하지 않았다. (저작권 안전: 사실인 획순 정보만 참고)
class GlyphData {
  GlyphData._();

  static final List<GlyphDefinition> consonants = <GlyphDefinition>[
    _glyph('c_giyeok', 'ㄱ', '기역', GlyphCategory.consonant, '가로로 쭉, 아래로 쭉!', [
      _polyline(const [
        Offset(0.24, 0.26),
        Offset(0.76, 0.26),
        Offset(0.76, 0.78),
      ], hint: '가로로 긋고 아래로!'),
    ]),
    _glyph('c_nieun', 'ㄴ', '니은', GlyphCategory.consonant, '아래로 쭉, 오른쪽으로 쭉!', [
      _polyline(const [
        Offset(0.26, 0.22),
        Offset(0.26, 0.76),
        Offset(0.76, 0.76),
      ], hint: '아래로 긋고 오른쪽으로!'),
    ]),
    _glyph(
      'c_digeut',
      'ㄷ',
      '디귿',
      GlyphCategory.consonant,
      '위 가로 먼저, 그다음 ㄴ 모양!',
      [
        _polyline(const [
          Offset(0.24, 0.24),
          Offset(0.78, 0.24),
        ], hint: '위 가로로 쭉!'),
        _polyline(const [
          Offset(0.24, 0.24),
          Offset(0.24, 0.78),
          Offset(0.78, 0.78),
        ], hint: '아래로 긋고 오른쪽으로!'),
      ],
    ),
    _glyph(
      'c_rieul',
      'ㄹ',
      '리을',
      GlyphCategory.consonant,
      'ㄱ 모양, 가운데 가로, ㄴ 모양!',
      [
        _polyline(const [
          Offset(0.22, 0.22),
          Offset(0.78, 0.22),
          Offset(0.78, 0.5),
        ], hint: 'ㄱ 모양으로!'),
        _polyline(const [
          Offset(0.22, 0.5),
          Offset(0.78, 0.5),
        ], hint: '가운데 가로, 왼쪽에서 오른쪽으로!'),
        _polyline(const [
          Offset(0.22, 0.5),
          Offset(0.22, 0.78),
          Offset(0.78, 0.78),
        ], hint: 'ㄴ 모양으로!'),
      ],
    ),
    _glyph(
      'c_mieum',
      'ㅁ',
      '미음',
      GlyphCategory.consonant,
      '왼쪽 세로, ㄱ 모양, 아래 가로!',
      [
        _polyline(const [
          Offset(0.24, 0.22),
          Offset(0.24, 0.78),
        ], hint: '왼쪽 세로로!'),
        _polyline(const [
          Offset(0.24, 0.22),
          Offset(0.78, 0.22),
          Offset(0.78, 0.78),
        ], hint: '가로로 긋고 아래로!'),
        _polyline(const [
          Offset(0.24, 0.78),
          Offset(0.78, 0.78),
        ], hint: '아래 가로, 왼쪽에서 오른쪽으로!'),
      ],
    ),
    _glyph(
      'c_bieup',
      'ㅂ',
      '비읍',
      GlyphCategory.consonant,
      '두 세로, 가운데 가로, 아래 가로!',
      [
        _polyline(const [
          Offset(0.24, 0.22),
          Offset(0.24, 0.8),
        ], hint: '왼쪽 세로로!'),
        _polyline(const [
          Offset(0.78, 0.22),
          Offset(0.78, 0.8),
        ], hint: '오른쪽 세로로!'),
        _polyline(const [
          Offset(0.24, 0.52),
          Offset(0.78, 0.52),
        ], hint: '가운데 가로로!'),
        _polyline(const [
          Offset(0.24, 0.8),
          Offset(0.78, 0.8),
        ], hint: '아래 가로로!'),
      ],
    ),
    _glyph('c_siot', 'ㅅ', '시옷', GlyphCategory.consonant, '왼쪽 삐침, 오른쪽 삐침!', [
      _curve(const [
        Offset(0.5, 0.22),
        Offset(0.43, 0.45),
        Offset(0.3, 0.66),
        Offset(0.22, 0.8),
      ], hint: '왼쪽으로 삐침!'),
      _curve(const [
        Offset(0.5, 0.22),
        Offset(0.57, 0.45),
        Offset(0.7, 0.66),
        Offset(0.78, 0.8),
      ], hint: '오른쪽으로 삐침!'),
    ]),
    _glyph('c_ieung', 'ㅇ', '이응', GlyphCategory.consonant, '위에서 시작해 동그랗게!', [
      _circle(const Offset(0.5, 0.5), 0.27, 0.28, hint: '동그라미를 빙글!'),
    ]),
    _glyph(
      'c_jieut',
      'ㅈ',
      '지읒',
      GlyphCategory.consonant,
      '가로, 왼쪽 삐침, 오른쪽 삐침!',
      [
        _polyline(const [Offset(0.2, 0.24), Offset(0.8, 0.24)], hint: '가로로 쭉!'),
        _polyline(const [
          Offset(0.5, 0.24),
          Offset(0.24, 0.8),
        ], hint: '왼쪽으로 삐침!'),
        _polyline(const [
          Offset(0.5, 0.24),
          Offset(0.76, 0.8),
        ], hint: '오른쪽으로 삐침!'),
      ],
    ),
    _glyph('c_chieut', 'ㅊ', '치읓', GlyphCategory.consonant, '꼭지, 가로, 두 삐침!', [
      _polyline(const [
        Offset(0.5, 0.12),
        Offset(0.5, 0.22),
      ], hint: '꼭지를 위에서 아래로!'),
      _polyline(const [Offset(0.2, 0.26), Offset(0.8, 0.26)], hint: '가로로 쭉!'),
      _polyline(const [Offset(0.5, 0.26), Offset(0.24, 0.8)], hint: '왼쪽으로 삐침!'),
      _polyline(const [
        Offset(0.5, 0.26),
        Offset(0.76, 0.8),
      ], hint: '오른쪽으로 삐침!'),
    ]),
    _glyph('c_kieuk', 'ㅋ', '키읔', GlyphCategory.consonant, 'ㄱ 모양, 가운데 가로!', [
      _polyline(const [
        Offset(0.24, 0.24),
        Offset(0.78, 0.24),
        Offset(0.78, 0.8),
      ], hint: 'ㄱ 모양으로!'),
      _polyline(const [
        Offset(0.24, 0.52),
        Offset(0.78, 0.52),
      ], hint: '가운데 가로로!'),
    ]),
    _glyph(
      'c_tieut',
      'ㅌ',
      '티읕',
      GlyphCategory.consonant,
      '위 가로, 가운데 가로, ㄴ 모양!',
      [
        _polyline(const [
          Offset(0.24, 0.24),
          Offset(0.78, 0.24),
        ], hint: '위 가로로 쭉!'),
        _polyline(const [
          Offset(0.24, 0.52),
          Offset(0.78, 0.52),
        ], hint: '가운데 가로로!'),
        _polyline(const [
          Offset(0.24, 0.24),
          Offset(0.24, 0.8),
          Offset(0.78, 0.8),
        ], hint: '아래로 긋고 오른쪽으로!'),
      ],
    ),
    _glyph(
      'c_pieup',
      'ㅍ',
      '피읖',
      GlyphCategory.consonant,
      '위 가로, 두 세로, 아래 가로!',
      [
        _polyline(const [
          Offset(0.22, 0.26),
          Offset(0.78, 0.26),
        ], hint: '위 가로로 쭉!'),
        _polyline(const [
          Offset(0.34, 0.26),
          Offset(0.34, 0.8),
        ], hint: '왼쪽 세로로!'),
        _polyline(const [
          Offset(0.66, 0.26),
          Offset(0.66, 0.8),
        ], hint: '오른쪽 세로로!'),
        _polyline(const [
          Offset(0.22, 0.8),
          Offset(0.78, 0.8),
        ], hint: '아래 가로로!'),
      ],
    ),
    _glyph('c_hieut', 'ㅎ', '히읗', GlyphCategory.consonant, '꼭지, 가로, 동그라미!', [
      _polyline(const [
        Offset(0.5, 0.12),
        Offset(0.5, 0.22),
      ], hint: '꼭지를 위에서 아래로!'),
      _polyline(const [Offset(0.24, 0.3), Offset(0.76, 0.3)], hint: '가로로 쭉!'),
      _circle(const Offset(0.5, 0.58), 0.24, 0.22, hint: '동그라미를 빙글!'),
    ]),
  ];

  /// 한글 기본 모음 10자. 읽는 이름은 그 모음이 단독으로 날 때의 소리(아·야·어·여·오·요·우·유·으·이)다.
  static final List<GlyphDefinition> vowels = <GlyphDefinition>[
    _glyph('v_a', 'ㅏ', '아', GlyphCategory.vowel, '세로로 쭉, 오른쪽으로 짧게!', [
      _polyline(const [
        Offset(0.6, 0.16),
        Offset(0.6, 0.84),
      ], hint: '위에서 아래로 쭉!'),
      _polyline(const [Offset(0.6, 0.5), Offset(0.86, 0.5)], hint: '오른쪽으로 짧게!'),
    ]),
    _glyph('v_ya', 'ㅑ', '야', GlyphCategory.vowel, '세로로 쭉, 오른쪽으로 두 번!', [
      _polyline(const [
        Offset(0.56, 0.14),
        Offset(0.56, 0.86),
      ], hint: '위에서 아래로 쭉!'),
      _polyline(const [
        Offset(0.56, 0.36),
        Offset(0.84, 0.36),
      ], hint: '위쪽으로 짧게!'),
      _polyline(const [
        Offset(0.56, 0.64),
        Offset(0.84, 0.64),
      ], hint: '아래쪽으로 짧게!'),
    ]),
    _glyph('v_eo', 'ㅓ', '어', GlyphCategory.vowel, '왼쪽에서 오른쪽, 그다음 아래로 쭉!', [
      _polyline(const [
        Offset(0.34, 0.5),
        Offset(0.6, 0.5),
      ], hint: '왼쪽에서 오른쪽으로!'),
      _polyline(const [
        Offset(0.6, 0.16),
        Offset(0.6, 0.84),
      ], hint: '위에서 아래로 쭉!'),
    ]),
    _glyph('v_yeo', 'ㅕ', '여', GlyphCategory.vowel, '짧은 가로 두 번, 그다음 아래로 쭉!', [
      _polyline(const [
        Offset(0.34, 0.36),
        Offset(0.6, 0.36),
      ], hint: '위쪽으로 짧게!'),
      _polyline(const [
        Offset(0.34, 0.64),
        Offset(0.6, 0.64),
      ], hint: '아래쪽으로 짧게!'),
      _polyline(const [
        Offset(0.6, 0.14),
        Offset(0.6, 0.86),
      ], hint: '위에서 아래로 쭉!'),
    ]),
    _glyph('v_o', 'ㅗ', '오', GlyphCategory.vowel, '아래로 짧게, 가로로 쭉!', [
      _polyline(const [Offset(0.5, 0.3), Offset(0.5, 0.62)], hint: '아래로 짧게!'),
      _polyline(const [
        Offset(0.2, 0.62),
        Offset(0.8, 0.62),
      ], hint: '왼쪽에서 오른쪽으로 쭉!'),
    ]),
    _glyph('v_yo', 'ㅛ', '요', GlyphCategory.vowel, '두 번 아래로, 가로로 쭉!', [
      _polyline(const [
        Offset(0.36, 0.28),
        Offset(0.36, 0.64),
      ], hint: '왼쪽은 아래로!'),
      _polyline(const [
        Offset(0.64, 0.28),
        Offset(0.64, 0.64),
      ], hint: '오른쪽은 아래로!'),
      _polyline(const [
        Offset(0.18, 0.64),
        Offset(0.82, 0.64),
      ], hint: '왼쪽에서 오른쪽으로 쭉!'),
    ]),
    _glyph('v_u', 'ㅜ', '우', GlyphCategory.vowel, '가로로 쭉, 아래로 짧게!', [
      _polyline(const [
        Offset(0.2, 0.42),
        Offset(0.8, 0.42),
      ], hint: '왼쪽에서 오른쪽으로 쭉!'),
      _polyline(const [Offset(0.5, 0.42), Offset(0.5, 0.82)], hint: '아래로 짧게!'),
    ]),
    _glyph('v_yu', 'ㅠ', '유', GlyphCategory.vowel, '가로로 쭉, 두 번 아래로!', [
      _polyline(const [
        Offset(0.18, 0.4),
        Offset(0.82, 0.4),
      ], hint: '왼쪽에서 오른쪽으로 쭉!'),
      _polyline(const [
        Offset(0.36, 0.4),
        Offset(0.36, 0.82),
      ], hint: '왼쪽은 아래로!'),
      _polyline(const [
        Offset(0.64, 0.4),
        Offset(0.64, 0.82),
      ], hint: '오른쪽은 아래로!'),
    ]),
    _glyph('v_eu', 'ㅡ', '으', GlyphCategory.vowel, '가로로 한 번에 쭉!', [
      _polyline(const [
        Offset(0.18, 0.5),
        Offset(0.82, 0.5),
      ], hint: '왼쪽에서 오른쪽으로 쭉!'),
    ]),
    _glyph('v_i', 'ㅣ', '이', GlyphCategory.vowel, '위에서 아래로 한 번에 쭉!', [
      _polyline(const [
        Offset(0.5, 0.12),
        Offset(0.5, 0.88),
      ], hint: '위에서 아래로 쭉!'),
    ]),
  ];

  /// '가나다' 14자 — 자음 + 모음 ㅏ. 자음 획을 순서대로 다 쓴 뒤
  /// ㅏ 세로획 → ㅏ 가로획을 긋는다. 자음은 왼쪽(x 0.14~0.50)에 조금 줄여 놓고,
  /// ㅏ는 오른쪽(x 0.72~0.98)에 세로로 길게 놓아 한글 글자 비율처럼 보이게 한다.
  static final List<GlyphDefinition> syllables = _buildSyllables();

  static List<GlyphDefinition> _buildSyllables() {
    const rows = <({String id, String consonantId, String symbol})>[
      (id: 's_ga', consonantId: 'c_giyeok', symbol: '가'),
      (id: 's_na', consonantId: 'c_nieun', symbol: '나'),
      (id: 's_da', consonantId: 'c_digeut', symbol: '다'),
      (id: 's_ra', consonantId: 'c_rieul', symbol: '라'),
      (id: 's_ma', consonantId: 'c_mieum', symbol: '마'),
      (id: 's_ba', consonantId: 'c_bieup', symbol: '바'),
      (id: 's_sa', consonantId: 'c_siot', symbol: '사'),
      (id: 's_a', consonantId: 'c_ieung', symbol: '아'),
      (id: 's_ja', consonantId: 'c_jieut', symbol: '자'),
      (id: 's_cha', consonantId: 'c_chieut', symbol: '차'),
      (id: 's_ka', consonantId: 'c_kieuk', symbol: '카'),
      (id: 's_ta', consonantId: 'c_tieut', symbol: '타'),
      (id: 's_pa', consonantId: 'c_pieup', symbol: '파'),
      (id: 's_ha', consonantId: 'c_hieut', symbol: '하'),
    ];
    final consonantById = <String, GlyphDefinition>{
      for (final glyph in consonants) glyph.id: glyph,
    };
    final vowelA = vowels.firstWhere((glyph) => glyph.symbol == 'ㅏ');
    return <GlyphDefinition>[
      for (final row in rows)
        _syllableGlyph(
          row.id,
          consonantById[row.consonantId]!,
          vowelA,
          row.symbol,
        ),
    ];
  }

  static GlyphDefinition _syllableGlyph(
    String id,
    GlyphDefinition consonant,
    GlyphDefinition vowelA,
    String symbol,
  ) {
    return _glyph(
      id,
      symbol,
      symbol,
      GlyphCategory.syllable,
      '${consonant.symbol} 쓰고 ㅏ 쓰면 $symbol!',
      <TraceStroke>[
        for (final stroke in consonant.strokes)
          _mapStroke(stroke, sx: 0.6, sy: 0.9, xOffset: 0.02, yOffset: 0.05),
        for (var i = 0; i < vowelA.strokes.length; i++)
          _mapStroke(
            vowelA.strokes[i],
            sy: 0.95,
            xOffset: 0.12,
            yOffset: 0.03,
            hint: i == 0 ? 'ㅏ 세로로 쭉!' : 'ㅏ 오른쪽으로 짧게!',
          ),
      ],
    );
  }

  /// 숫자 1~99. 한 자리 숫자는 초1 수학 '9까지의 수' 쓰기 지도 관행을 따랐다.
  /// (0·6·8·9는 위에서 왼쪽으로 한 번에, 4·5는 두 획, 7은 가로 + 삐침)
  ///
  /// 두 자리 숫자는 같은 한 자리 모양을 가로 0.55배·세로 0.85배로 줄여, 십의 자리를
  /// 왼쪽(x 0.14~0.46), 일의 자리를 오른쪽(x 0.64~0.96)에 나란히 놓는다. 두 자리도
  /// 글자 비율을 지키면서 한 화면에서 여유 있게 따라 쓸 수 있는 크기다.
  static final List<GlyphDefinition> numbers = _buildNumbers();

  /// 두 자리 숫자에서 한 자리 숫자를 줄이는 비율 (가로·세로).
  static const double _twoDigitScaleX = 0.55;
  static const double _twoDigitScaleY = 0.85;

  static List<GlyphDefinition> _buildNumbers() {
    return <GlyphDefinition>[
      for (var value = 1; value <= 99; value++) _numberGlyph(value),
    ];
  }

  static GlyphDefinition _numberGlyph(int value) {
    final tens = value ~/ 10;
    final ones = value % 10;
    final strokes = <TraceStroke>[];
    if (tens == 0) {
      strokes.addAll(_digitStrokes(ones));
    } else {
      strokes.addAll(
        _digitStrokes(
          tens,
          scaleX: _twoDigitScaleX,
          scaleY: _twoDigitScaleY,
          xOffset: 0.03,
          yOffset: 0.06,
          hintPrefix: '십의 자리 $tens, ',
        ),
      );
      strokes.addAll(
        _digitStrokes(
          ones,
          scaleX: _twoDigitScaleX,
          scaleY: _twoDigitScaleY,
          xOffset: 0.53,
          yOffset: 0.06,
          hintPrefix: '일의 자리 $ones, ',
        ),
      );
    }
    final tip = tens == 0 ? _digitTip(ones) : '십의 자리 $tens, 일의 자리 $ones!';
    return _glyph(
      'n_$value',
      '$value',
      _koreanNumber(value),
      GlyphCategory.number,
      tip,
      strokes,
    );
  }

  /// 한 자리 숫자의 획을 필요하면 가로로 줄이고 옮겨서 돌려준다.
  static List<TraceStroke> _digitStrokes(
    int digit, {
    double scaleX = 1,
    double scaleY = 1,
    double xOffset = 0,
    double yOffset = 0,
    String hintPrefix = '',
  }) {
    return <TraceStroke>[
      for (final stroke in _digitBase(digit))
        _mapStroke(
          stroke,
          sx: scaleX,
          sy: scaleY,
          xOffset: xOffset,
          yOffset: yOffset,
          hint: '$hintPrefix${stroke.hint}',
        ),
    ];
  }

  /// 좌표를 가로 sx 배·세로 sy 배로 줄이고 (xOffset, yOffset) 만큼 옮긴 새 획.
  static TraceStroke _mapStroke(
    TraceStroke stroke, {
    double sx = 1,
    double sy = 1,
    double xOffset = 0,
    double yOffset = 0,
    String? hint,
  }) {
    final newHint = hint ?? stroke.hint;
    if (sx == 1 && sy == 1 && xOffset == 0 && yOffset == 0) {
      return TraceStroke(stroke.commands, hint: newHint);
    }
    Offset map(Offset point) =>
        Offset(point.dx * sx + xOffset, point.dy * sy + yOffset);
    return TraceStroke(<PathCommand>[
      for (final command in stroke.commands)
        switch (command) {
          MoveCommand(:final to) => MoveCommand(map(to)),
          LineCommand(:final to) => LineCommand(map(to)),
          CubicCommand(:final control1, :final control2, :final to) =>
            CubicCommand(map(control1), map(control2), map(to)),
        },
    ], hint: newHint);
  }

  /// 0~9 한 자리 숫자의 획 (0~1 정규화 좌표).
  static List<TraceStroke> _digitBase(int digit) {
    switch (digit) {
      case 0:
        return <TraceStroke>[
          _circle(const Offset(0.5, 0.52), 0.2, 0.3, hint: '동그라미를 빙글!'),
        ];
      case 1:
        return <TraceStroke>[
          _polyline(const [
            Offset(0.5, 0.2),
            Offset(0.5, 0.82),
          ], hint: '위에서 아래로!'),
        ];
      case 2:
        return <TraceStroke>[
          _curve(
            const [
              Offset(0.28, 0.36),
              Offset(0.26, 0.16),
              Offset(0.74, 0.14),
              Offset(0.72, 0.4),
            ],
            hint: '위에서 돌아서!',
            then: const [
              CubicCommand(
                Offset(0.71, 0.56),
                Offset(0.46, 0.68),
                Offset(0.28, 0.8),
              ),
              LineCommand(Offset(0.76, 0.8)),
            ],
          ),
        ];
      case 3:
        return <TraceStroke>[
          TraceStroke(const [
            MoveCommand(Offset(0.28, 0.26)),
            CubicCommand(
              Offset(0.36, 0.13),
              Offset(0.74, 0.15),
              Offset(0.72, 0.34),
            ),
            CubicCommand(
              Offset(0.7, 0.46),
              Offset(0.52, 0.48),
              Offset(0.46, 0.48),
            ),
            CubicCommand(
              Offset(0.56, 0.48),
              Offset(0.75, 0.53),
              Offset(0.73, 0.66),
            ),
            CubicCommand(
              Offset(0.71, 0.83),
              Offset(0.4, 0.87),
              Offset(0.27, 0.76),
            ),
          ], hint: '빙글빙글 두 번!'),
        ];
      case 4:
        return <TraceStroke>[
          _polyline(const [
            Offset(0.6, 0.18),
            Offset(0.28, 0.56),
            Offset(0.8, 0.56),
          ], hint: '비스듬히 내려와 가로로!'),
          _polyline(const [
            Offset(0.6, 0.18),
            Offset(0.6, 0.84),
          ], hint: '세로로 쭉!'),
        ];
      case 5:
        return <TraceStroke>[
          _polyline(const [
            Offset(0.7, 0.2),
            Offset(0.32, 0.2),
            Offset(0.32, 0.48),
          ], hint: '위 가로 그리고 아래로!'),
          TraceStroke(const [
            MoveCommand(Offset(0.32, 0.48)),
            CubicCommand(
              Offset(0.54, 0.4),
              Offset(0.78, 0.5),
              Offset(0.75, 0.66),
            ),
            CubicCommand(
              Offset(0.72, 0.82),
              Offset(0.44, 0.87),
              Offset(0.28, 0.76),
            ),
          ], hint: '동그라미를 빙글!'),
        ];
      case 6:
        return <TraceStroke>[
          TraceStroke(const [
            MoveCommand(Offset(0.68, 0.2)),
            CubicCommand(
              Offset(0.4, 0.23),
              Offset(0.27, 0.44),
              Offset(0.28, 0.62),
            ),
            CubicCommand(
              Offset(0.29, 0.81),
              Offset(0.5, 0.86),
              Offset(0.64, 0.78),
            ),
            CubicCommand(
              Offset(0.77, 0.7),
              Offset(0.75, 0.47),
              Offset(0.57, 0.45),
            ),
            CubicCommand(
              Offset(0.43, 0.43),
              Offset(0.31, 0.52),
              Offset(0.28, 0.62),
            ),
          ], hint: '위에서 왼쪽으로 빙글!'),
        ];
      case 7:
        return <TraceStroke>[
          _polyline(const [
            Offset(0.26, 0.22),
            Offset(0.74, 0.22),
          ], hint: '가로로 쭉!'),
          _polyline(const [
            Offset(0.74, 0.22),
            Offset(0.44, 0.84),
          ], hint: '비스듬히 내려가기!'),
        ];
      case 8:
        return <TraceStroke>[
          TraceStroke(const [
            MoveCommand(Offset(0.62, 0.24)),
            CubicCommand(
              Offset(0.36, 0.15),
              Offset(0.27, 0.34),
              Offset(0.42, 0.44),
            ),
            CubicCommand(
              Offset(0.57, 0.54),
              Offset(0.73, 0.6),
              Offset(0.7, 0.72),
            ),
            CubicCommand(
              Offset(0.67, 0.85),
              Offset(0.42, 0.87),
              Offset(0.34, 0.78),
            ),
            CubicCommand(
              Offset(0.26, 0.69),
              Offset(0.4, 0.55),
              Offset(0.56, 0.48),
            ),
            CubicCommand(
              Offset(0.69, 0.42),
              Offset(0.74, 0.33),
              Offset(0.62, 0.24),
            ),
          ], hint: 'S자로 한 번에!'),
        ];
      default: // 9
        return <TraceStroke>[
          _circle(const Offset(0.5, 0.42), 0.21, 0.22, hint: '동그라미를 빙글!'),
          _curve(const [
            Offset(0.71, 0.42),
            Offset(0.7, 0.55),
            Offset(0.64, 0.7),
            Offset(0.62, 0.84),
          ], hint: '오른쪽에서 아래로!'),
        ];
    }
  }

  static String _digitTip(int digit) => switch (digit) {
    0 => '동그라미 하나!',
    1 => '위에서 아래로 곧게!',
    2 => '위에서 돌아 내려와 옆으로!',
    3 => '위 동그라미, 아래 동그라미!',
    4 => '비스듬히 내려와 가로, 그다음 세로!',
    5 => '위 가로와 세로, 그다음 동그라미!',
    6 => '위에서 왼쪽으로 돌아 동그라미!',
    7 => '가로로 쭉, 비스듬히 내려가기!',
    8 => '한 번에 S자로 빙글!',
    _ => '동그라미 먼저, 오른쪽으로 내려가기!',
  };

  /// 한국어 읽기 이름. 1~9는 낱말, 10은 '십', 21은 '이십일'처럼 읽는다.
  static String _koreanNumber(int value) {
    const digits = <String>['영', '일', '이', '삼', '사', '오', '육', '칠', '팔', '구'];
    if (value < 10) return digits[value];
    final tens = value ~/ 10;
    final ones = value % 10;
    final tensText = tens == 1 ? '십' : '${digits[tens]}십';
    return ones == 0 ? tensText : '$tensText${digits[ones]}';
  }

  static final List<GlyphDefinition> all = <GlyphDefinition>[
    ...consonants,
    ...vowels,
    ...syllables,
    ...numbers,
  ];

  static GlyphDefinition? byId(String id) {
    for (final glyph in all) {
      if (glyph.id == id) return glyph;
    }
    return null;
  }

  static GlyphDefinition _glyph(
    String id,
    String symbol,
    String name,
    GlyphCategory category,
    String tip,
    List<TraceStroke> strokes,
  ) {
    return GlyphDefinition(
      id: id,
      symbol: symbol,
      name: name,
      category: category,
      strokes: strokes,
      tip: tip,
    );
  }

  /// 꼭짓점을 부드럽게 둥글린 폴리라인 획
  static TraceStroke _polyline(
    List<Offset> points, {
    double radius = 0.06,
    String hint = '',
  }) {
    assert(points.length >= 2);
    if (points.length == 2) {
      return TraceStroke([
        MoveCommand(points.first),
        LineCommand(points.last),
      ], hint: hint);
    }
    final commands = <PathCommand>[MoveCommand(points.first)];
    for (var i = 1; i < points.length - 1; i++) {
      final prev = points[i - 1];
      final corner = points[i];
      final next = points[i + 1];
      final inLength = (corner - prev).distance;
      final outLength = (next - corner).distance;
      final r = math.min(radius, math.min(inLength, outLength) * 0.42);
      final inPoint = corner + (prev - corner) / inLength * r;
      final outPoint = corner + (next - corner) / outLength * r;
      commands
        ..add(LineCommand(inPoint))
        ..add(CubicCommand(corner, corner, outPoint));
    }
    commands.add(LineCommand(points.last));
    return TraceStroke(commands, hint: hint);
  }

  /// 시작점 → 곡선 → 이어지는 추가 명령
  static TraceStroke _curve(
    List<Offset> points, {
    String hint = '',
    List<PathCommand> then = const [],
  }) {
    assert(points.length == 4);
    return TraceStroke([
      MoveCommand(points[0]),
      CubicCommand(points[1], points[2], points[3]),
      ...then,
    ], hint: hint);
  }

  /// 위쪽에서 시작해 왼쪽으로 도는 동그라미 (시계 반대 방향)
  static TraceStroke _circle(
    Offset center,
    double rx,
    double ry, {
    String hint = '',
  }) {
    const k = 0.5522847498; // 원을 네 개의 3차 베지어로 근사하는 상수
    final top = Offset(center.dx, center.dy - ry);
    final left = Offset(center.dx - rx, center.dy);
    final bottom = Offset(center.dx, center.dy + ry);
    final right = Offset(center.dx + rx, center.dy);
    return TraceStroke([
      MoveCommand(top),
      CubicCommand(
        Offset(center.dx - rx * k, center.dy - ry),
        Offset(center.dx - rx, center.dy - ry * k),
        left,
      ),
      CubicCommand(
        Offset(center.dx - rx, center.dy + ry * k),
        Offset(center.dx - rx * k, center.dy + ry),
        bottom,
      ),
      CubicCommand(
        Offset(center.dx + rx * k, center.dy + ry),
        Offset(center.dx + rx, center.dy + ry * k),
        right,
      ),
      CubicCommand(
        Offset(center.dx + rx, center.dy - ry * k),
        Offset(center.dx + rx * k, center.dy - ry),
        top,
      ),
    ], hint: hint);
  }
}
