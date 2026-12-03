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
      _polyline(const [Offset(0.24, 0.26), Offset(0.76, 0.26), Offset(0.76, 0.78)],
          hint: '가로로 긋고 아래로!'),
    ]),
    _glyph('c_nieun', 'ㄴ', '니은', GlyphCategory.consonant, '아래로 쭉, 오른쪽으로 쭉!', [
      _polyline(const [Offset(0.26, 0.22), Offset(0.26, 0.76), Offset(0.76, 0.76)],
          hint: '아래로 긋고 오른쪽으로!'),
    ]),
    _glyph('c_digeut', 'ㄷ', '디귿', GlyphCategory.consonant, '위 가로 먼저, 그다음 ㄴ 모양!', [
      _polyline(const [Offset(0.24, 0.24), Offset(0.78, 0.24)], hint: '위 가로로 쭉!'),
      _polyline(const [Offset(0.24, 0.24), Offset(0.24, 0.78), Offset(0.78, 0.78)],
          hint: '아래로 긋고 오른쪽으로!'),
    ]),
    _glyph('c_rieul', 'ㄹ', '리을', GlyphCategory.consonant, 'ㄱ 모양, 가운데 가로, ㄴ 모양!', [
      _polyline(const [Offset(0.22, 0.22), Offset(0.78, 0.22), Offset(0.78, 0.5)],
          hint: 'ㄱ 모양으로!'),
      _polyline(const [Offset(0.22, 0.5), Offset(0.78, 0.5)],
          hint: '가운데 가로, 왼쪽에서 오른쪽으로!'),
      _polyline(const [Offset(0.22, 0.5), Offset(0.22, 0.78), Offset(0.78, 0.78)],
          hint: 'ㄴ 모양으로!'),
    ]),
    _glyph('c_mieum', 'ㅁ', '미음', GlyphCategory.consonant, '왼쪽 세로, ㄱ 모양, 아래 가로!', [
      _polyline(const [Offset(0.24, 0.22), Offset(0.24, 0.78)], hint: '왼쪽 세로로!'),
      _polyline(const [Offset(0.24, 0.22), Offset(0.78, 0.22), Offset(0.78, 0.78)],
          hint: '가로로 긋고 아래로!'),
      _polyline(const [Offset(0.24, 0.78), Offset(0.78, 0.78)],
          hint: '아래 가로, 왼쪽에서 오른쪽으로!'),
    ]),
    _glyph('c_bieup', 'ㅂ', '비읍', GlyphCategory.consonant, '두 세로, 가운데 가로, 아래 가로!', [
      _polyline(const [Offset(0.24, 0.22), Offset(0.24, 0.8)], hint: '왼쪽 세로로!'),
      _polyline(const [Offset(0.78, 0.22), Offset(0.78, 0.8)], hint: '오른쪽 세로로!'),
      _polyline(const [Offset(0.24, 0.52), Offset(0.78, 0.52)], hint: '가운데 가로로!'),
      _polyline(const [Offset(0.24, 0.8), Offset(0.78, 0.8)], hint: '아래 가로로!'),
    ]),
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
    _glyph('c_jieut', 'ㅈ', '지읒', GlyphCategory.consonant, '가로, 왼쪽 삐침, 오른쪽 삐침!', [
      _polyline(const [Offset(0.2, 0.24), Offset(0.8, 0.24)], hint: '가로로 쭉!'),
      _polyline(const [Offset(0.5, 0.24), Offset(0.24, 0.8)], hint: '왼쪽으로 삐침!'),
      _polyline(const [Offset(0.5, 0.24), Offset(0.76, 0.8)], hint: '오른쪽으로 삐침!'),
    ]),
    _glyph('c_chieut', 'ㅊ', '치읓', GlyphCategory.consonant, '꼭지, 가로, 두 삐침!', [
      _polyline(const [Offset(0.5, 0.12), Offset(0.5, 0.22)], hint: '꼭지를 위에서 아래로!'),
      _polyline(const [Offset(0.2, 0.26), Offset(0.8, 0.26)], hint: '가로로 쭉!'),
      _polyline(const [Offset(0.5, 0.26), Offset(0.24, 0.8)], hint: '왼쪽으로 삐침!'),
      _polyline(const [Offset(0.5, 0.26), Offset(0.76, 0.8)], hint: '오른쪽으로 삐침!'),
    ]),
    _glyph('c_kieuk', 'ㅋ', '키읔', GlyphCategory.consonant, 'ㄱ 모양, 가운데 가로!', [
      _polyline(const [Offset(0.24, 0.24), Offset(0.78, 0.24), Offset(0.78, 0.8)],
          hint: 'ㄱ 모양으로!'),
      _polyline(const [Offset(0.24, 0.52), Offset(0.78, 0.52)], hint: '가운데 가로로!'),
    ]),
    _glyph('c_tieut', 'ㅌ', '티읕', GlyphCategory.consonant, '위 가로, 가운데 가로, ㄴ 모양!', [
      _polyline(const [Offset(0.24, 0.24), Offset(0.78, 0.24)], hint: '위 가로로 쭉!'),
      _polyline(const [Offset(0.24, 0.52), Offset(0.78, 0.52)], hint: '가운데 가로로!'),
      _polyline(const [Offset(0.24, 0.24), Offset(0.24, 0.8), Offset(0.78, 0.8)],
          hint: '아래로 긋고 오른쪽으로!'),
    ]),
    _glyph('c_pieup', 'ㅍ', '피읖', GlyphCategory.consonant, '위 가로, 두 세로, 아래 가로!', [
      _polyline(const [Offset(0.22, 0.26), Offset(0.78, 0.26)], hint: '위 가로로 쭉!'),
      _polyline(const [Offset(0.34, 0.26), Offset(0.34, 0.8)], hint: '왼쪽 세로로!'),
      _polyline(const [Offset(0.66, 0.26), Offset(0.66, 0.8)], hint: '오른쪽 세로로!'),
      _polyline(const [Offset(0.22, 0.8), Offset(0.78, 0.8)], hint: '아래 가로로!'),
    ]),
    _glyph('c_hieut', 'ㅎ', '히읗', GlyphCategory.consonant, '꼭지, 가로, 동그라미!', [
      _polyline(const [Offset(0.5, 0.12), Offset(0.5, 0.22)], hint: '꼭지를 위에서 아래로!'),
      _polyline(const [Offset(0.24, 0.3), Offset(0.76, 0.3)], hint: '가로로 쭉!'),
      _circle(const Offset(0.5, 0.58), 0.24, 0.22, hint: '동그라미를 빙글!'),
    ]),
  ];

  /// 한글 기본 모음 10자. 읽는 이름은 그 모음이 단독으로 날 때의 소리(아·야·어·여·오·요·우·유·으·이)다.
  static final List<GlyphDefinition> vowels = <GlyphDefinition>[
    _glyph('v_a', 'ㅏ', '아', GlyphCategory.vowel, '세로로 쭉, 오른쪽으로 짧게!', [
      _polyline(const [Offset(0.6, 0.16), Offset(0.6, 0.84)], hint: '위에서 아래로 쭉!'),
      _polyline(const [Offset(0.6, 0.5), Offset(0.86, 0.5)], hint: '오른쪽으로 짧게!'),
    ]),
    _glyph('v_ya', 'ㅑ', '야', GlyphCategory.vowel, '세로로 쭉, 오른쪽으로 두 번!', [
      _polyline(const [Offset(0.56, 0.14), Offset(0.56, 0.86)], hint: '위에서 아래로 쭉!'),
      _polyline(const [Offset(0.56, 0.36), Offset(0.84, 0.36)], hint: '위쪽으로 짧게!'),
      _polyline(const [Offset(0.56, 0.64), Offset(0.84, 0.64)], hint: '아래쪽으로 짧게!'),
    ]),
    _glyph('v_eo', 'ㅓ', '어', GlyphCategory.vowel, '왼쪽에서 오른쪽, 그다음 아래로 쭉!', [
      _polyline(const [Offset(0.34, 0.5), Offset(0.6, 0.5)], hint: '왼쪽에서 오른쪽으로!'),
      _polyline(const [Offset(0.6, 0.16), Offset(0.6, 0.84)], hint: '위에서 아래로 쭉!'),
    ]),
    _glyph('v_yeo', 'ㅕ', '여', GlyphCategory.vowel, '짧은 가로 두 번, 그다음 아래로 쭉!', [
      _polyline(const [Offset(0.34, 0.36), Offset(0.6, 0.36)], hint: '위쪽으로 짧게!'),
      _polyline(const [Offset(0.34, 0.64), Offset(0.6, 0.64)], hint: '아래쪽으로 짧게!'),
      _polyline(const [Offset(0.6, 0.14), Offset(0.6, 0.86)], hint: '위에서 아래로 쭉!'),
    ]),
    _glyph('v_o', 'ㅗ', '오', GlyphCategory.vowel, '아래로 짧게, 가로로 쭉!', [
      _polyline(const [Offset(0.5, 0.3), Offset(0.5, 0.62)], hint: '아래로 짧게!'),
      _polyline(const [Offset(0.2, 0.62), Offset(0.8, 0.62)], hint: '왼쪽에서 오른쪽으로 쭉!'),
    ]),
    _glyph('v_yo', 'ㅛ', '요', GlyphCategory.vowel, '두 번 아래로, 가로로 쭉!', [
      _polyline(const [Offset(0.36, 0.28), Offset(0.36, 0.64)], hint: '왼쪽은 아래로!'),
      _polyline(const [Offset(0.64, 0.28), Offset(0.64, 0.64)], hint: '오른쪽은 아래로!'),
      _polyline(const [Offset(0.18, 0.64), Offset(0.82, 0.64)], hint: '왼쪽에서 오른쪽으로 쭉!'),
    ]),
    _glyph('v_u', 'ㅜ', '우', GlyphCategory.vowel, '가로로 쭉, 아래로 짧게!', [
      _polyline(const [Offset(0.2, 0.42), Offset(0.8, 0.42)], hint: '왼쪽에서 오른쪽으로 쭉!'),
      _polyline(const [Offset(0.5, 0.42), Offset(0.5, 0.82)], hint: '아래로 짧게!'),
    ]),
    _glyph('v_yu', 'ㅠ', '유', GlyphCategory.vowel, '가로로 쭉, 두 번 아래로!', [
      _polyline(const [Offset(0.18, 0.4), Offset(0.82, 0.4)], hint: '왼쪽에서 오른쪽으로 쭉!'),
      _polyline(const [Offset(0.36, 0.4), Offset(0.36, 0.82)], hint: '왼쪽은 아래로!'),
      _polyline(const [Offset(0.64, 0.4), Offset(0.64, 0.82)], hint: '오른쪽은 아래로!'),
    ]),
    _glyph('v_eu', 'ㅡ', '으', GlyphCategory.vowel, '가로로 한 번에 쭉!', [
      _polyline(const [Offset(0.18, 0.5), Offset(0.82, 0.5)], hint: '왼쪽에서 오른쪽으로 쭉!'),
    ]),
    _glyph('v_i', 'ㅣ', '이', GlyphCategory.vowel, '위에서 아래로 한 번에 쭉!', [
      _polyline(const [Offset(0.5, 0.12), Offset(0.5, 0.88)], hint: '위에서 아래로 쭉!'),
    ]),
  ];

  /// 숫자 1~10. 초1 수학 '9까지의 수' 쓰기 지도 관행을 따랐다.
  /// (0·6·8·9는 위에서 왼쪽으로 한 번에, 4·5는 두 획, 7은 가로 + 삐침)
  static final List<GlyphDefinition> numbers = <GlyphDefinition>[
    _glyph('n_1', '1', '일', GlyphCategory.number, '위에서 아래로 곧게!', [
      _polyline(const [Offset(0.5, 0.2), Offset(0.5, 0.82)], hint: '위에서 아래로!'),
    ]),
    _glyph('n_2', '2', '이', GlyphCategory.number, '위에서 돌아 내려와 옆으로!', [
      _curve(const [
        Offset(0.28, 0.36),
        Offset(0.26, 0.16),
        Offset(0.74, 0.14),
        Offset(0.72, 0.4),
      ], hint: '위에서 돌아서!', then: const [
        CubicCommand(Offset(0.71, 0.56), Offset(0.46, 0.68), Offset(0.28, 0.8)),
        LineCommand(Offset(0.76, 0.8)),
      ]),
    ]),
    _glyph('n_3', '3', '삼', GlyphCategory.number, '위 동그라미, 아래 동그라미!', [
      TraceStroke(const [
        MoveCommand(Offset(0.28, 0.26)),
        CubicCommand(Offset(0.36, 0.13), Offset(0.74, 0.15), Offset(0.72, 0.34)),
        CubicCommand(Offset(0.7, 0.46), Offset(0.52, 0.48), Offset(0.46, 0.48)),
        CubicCommand(Offset(0.56, 0.48), Offset(0.75, 0.53), Offset(0.73, 0.66)),
        CubicCommand(Offset(0.71, 0.83), Offset(0.4, 0.87), Offset(0.27, 0.76)),
      ], hint: '빙글빙글 두 번!'),
    ]),
    _glyph('n_4', '4', '사', GlyphCategory.number, '비스듬히 내려와 가로, 그다음 세로!', [
      _polyline(const [Offset(0.6, 0.18), Offset(0.28, 0.56), Offset(0.8, 0.56)],
          hint: '비스듬히 내려와 가로로!'),
      _polyline(const [Offset(0.6, 0.18), Offset(0.6, 0.84)], hint: '세로로 쭉!'),
    ]),
    _glyph('n_5', '5', '오', GlyphCategory.number, '위 가로와 세로, 그다음 동그라미!', [
      _polyline(const [Offset(0.7, 0.2), Offset(0.32, 0.2), Offset(0.32, 0.48)],
          hint: '위 가로 그리고 아래로!'),
      TraceStroke(const [
        MoveCommand(Offset(0.32, 0.48)),
        CubicCommand(Offset(0.54, 0.4), Offset(0.78, 0.5), Offset(0.75, 0.66)),
        CubicCommand(Offset(0.72, 0.82), Offset(0.44, 0.87), Offset(0.28, 0.76)),
      ], hint: '동그라미를 빙글!'),
    ]),
    _glyph('n_6', '6', '육', GlyphCategory.number, '위에서 왼쪽으로 돌아 동그라미!', [
      TraceStroke(const [
        MoveCommand(Offset(0.68, 0.2)),
        CubicCommand(Offset(0.4, 0.23), Offset(0.27, 0.44), Offset(0.28, 0.62)),
        CubicCommand(Offset(0.29, 0.81), Offset(0.5, 0.86), Offset(0.64, 0.78)),
        CubicCommand(Offset(0.77, 0.7), Offset(0.75, 0.47), Offset(0.57, 0.45)),
        CubicCommand(Offset(0.43, 0.43), Offset(0.31, 0.52), Offset(0.28, 0.62)),
      ], hint: '위에서 왼쪽으로 빙글!'),
    ]),
    _glyph('n_7', '7', '칠', GlyphCategory.number, '가로로 쭉, 비스듬히 내려가기!', [
      _polyline(const [Offset(0.26, 0.22), Offset(0.74, 0.22)], hint: '가로로 쭉!'),
      _polyline(const [Offset(0.74, 0.22), Offset(0.44, 0.84)], hint: '비스듬히 내려가기!'),
    ]),
    _glyph('n_8', '8', '팔', GlyphCategory.number, '한 번에 S자로 빙글!', [
      TraceStroke(const [
        MoveCommand(Offset(0.62, 0.24)),
        CubicCommand(Offset(0.36, 0.15), Offset(0.27, 0.34), Offset(0.42, 0.44)),
        CubicCommand(Offset(0.57, 0.54), Offset(0.73, 0.6), Offset(0.7, 0.72)),
        CubicCommand(Offset(0.67, 0.85), Offset(0.42, 0.87), Offset(0.34, 0.78)),
        CubicCommand(Offset(0.26, 0.69), Offset(0.4, 0.55), Offset(0.56, 0.48)),
        CubicCommand(Offset(0.69, 0.42), Offset(0.74, 0.33), Offset(0.62, 0.24)),
      ], hint: 'S자로 한 번에!'),
    ]),
    _glyph('n_9', '9', '구', GlyphCategory.number, '동그라미 먼저, 오른쪽으로 내려가기!', [
      _circle(const Offset(0.5, 0.42), 0.21, 0.22, hint: '동그라미를 빙글!'),
      _curve(const [
        Offset(0.71, 0.42),
        Offset(0.7, 0.55),
        Offset(0.64, 0.7),
        Offset(0.62, 0.84),
      ], hint: '오른쪽에서 아래로!'),
    ]),
    _glyph('n_10', '10', '십', GlyphCategory.number, '왼쪽에 1, 오른쪽에 0!', [
      _polyline(const [Offset(0.3, 0.24), Offset(0.3, 0.8)], hint: '1을 위에서 아래로!'),
      _circle(const Offset(0.68, 0.52), 0.17, 0.28, hint: '0을 동그랗게!'),
    ]),
  ];

  static final List<GlyphDefinition> all = <GlyphDefinition>[
    ...consonants,
    ...vowels,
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
      return TraceStroke(
        [MoveCommand(points.first), LineCommand(points.last)],
        hint: hint,
      );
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
    return TraceStroke(
      [
        MoveCommand(points[0]),
        CubicCommand(points[1], points[2], points[3]),
        ...then,
      ],
      hint: hint,
    );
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
    return TraceStroke(
      [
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
      ],
      hint: hint,
    );
  }
}
