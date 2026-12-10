import 'dart:ui';

import '../models/glyph.dart';
import 'stroke_builders.dart';

/// 영어 대문자 A~Z 26자의 획순.
///
/// 5살이 쓰는 인쇄체(블록체) 기준이다. 위에서 아래로, 왼쪽에서 오른쪽으로 긋고,
/// 곡선은 한 번에 이어 긋는다. 좌표는 0~1 정규화 공간에 직접 계산해 넣었고,
/// 외부 폰트 윤곽선은 쓰지 않았다.
class AlphabetData {
  AlphabetData._();

  static final List<GlyphDefinition> letters = <GlyphDefinition>[
    _letter('A', '에이', '비스듬한 두 선을 세우고 가운데 가로!', <TraceStroke>[
      _line(const Offset(0.5, 0.12), const Offset(0.16, 0.9), '왼쪽 아래로 비스듬히!'),
      _line(const Offset(0.5, 0.12), const Offset(0.84, 0.9), '오른쪽 아래로 비스듬히!'),
      _line(const Offset(0.3, 0.62), const Offset(0.7, 0.62), '가운데 가로로!'),
    ]),
    _letter('B', '비', '세로획 다음 위·아래 동그라미!', <TraceStroke>[
      _line(const Offset(0.28, 0.12), const Offset(0.28, 0.88), '곧게 아래로!'),
      StrokeBuilder.beziers(
        const Offset(0.28, 0.12),
        const <CubicCommand>[
          CubicCommand(Offset(0.6, 0.12), Offset(0.74, 0.2), Offset(0.74, 0.31)),
          CubicCommand(Offset(0.74, 0.44), Offset(0.6, 0.5), Offset(0.28, 0.5)),
        ],
        hint: '위쪽으로 동그랗게!',
      ),
      StrokeBuilder.beziers(
        const Offset(0.28, 0.5),
        const <CubicCommand>[
          CubicCommand(Offset(0.64, 0.5), Offset(0.78, 0.58), Offset(0.78, 0.69)),
          CubicCommand(Offset(0.78, 0.81), Offset(0.62, 0.88), Offset(0.28, 0.88)),
        ],
        hint: '아래쪽으로 동그랗게!',
      ),
    ]),
    _letter('C', '씨', '위에서 시작해 왼쪽으로 크게 돌아요!', <TraceStroke>[
      StrokeBuilder.arc(
        const Offset(0.52, 0.5),
        0.32,
        0.38,
        -50,
        -310,
        hint: '위에서 왼쪽으로 빙글!',
      ),
    ]),
    _letter('D', '디', '세로획 다음 오른쪽으로 크게 볼록!', <TraceStroke>[
      _line(const Offset(0.3, 0.12), const Offset(0.3, 0.88), '곧게 아래로!'),
      StrokeBuilder.beziers(
        const Offset(0.3, 0.12),
        const <CubicCommand>[
          CubicCommand(Offset(0.64, 0.12), Offset(0.82, 0.28), Offset(0.82, 0.5)),
          CubicCommand(Offset(0.82, 0.72), Offset(0.64, 0.88), Offset(0.3, 0.88)),
        ],
        hint: '오른쪽으로 볼록하게!',
      ),
    ]),
    _letter('E', '이', '세로획 다음 가로 세 번!', <TraceStroke>[
      _line(const Offset(0.3, 0.12), const Offset(0.3, 0.88), '곧게 아래로!'),
      _line(const Offset(0.3, 0.12), const Offset(0.78, 0.12), '위 가로로!'),
      _line(const Offset(0.3, 0.5), const Offset(0.7, 0.5), '가운데 가로로!'),
      _line(const Offset(0.3, 0.88), const Offset(0.78, 0.88), '아래 가로로!'),
    ]),
    _letter('F', '에프', '세로획 다음 가로 두 번!', <TraceStroke>[
      _line(const Offset(0.3, 0.12), const Offset(0.3, 0.88), '곧게 아래로!'),
      _line(const Offset(0.3, 0.12), const Offset(0.78, 0.12), '위 가로로!'),
      _line(const Offset(0.3, 0.5), const Offset(0.7, 0.5), '가운데 가로로!'),
    ]),
    _letter('G', '지', 'C를 그리고 가운데로 가로, 오른쪽 세로!', <TraceStroke>[
      StrokeBuilder.arc(
        const Offset(0.52, 0.5),
        0.32,
        0.38,
        -50,
        -310,
        hint: 'C처럼 빙글!',
      ),
      StrokeBuilder.polyline(
        const <Offset>[
          Offset(0.52, 0.5),
          Offset(0.72, 0.5),
          Offset(0.72, 0.78),
        ],
        radius: 0.02,
        hint: '가운데에서 오른쪽으로, 아래로!',
      ),
    ]),
    _letter('H', '에이치', '두 세로획을 세우고 가운데 가로!', <TraceStroke>[
      _line(const Offset(0.26, 0.12), const Offset(0.26, 0.88), '왼쪽 세로로!'),
      _line(const Offset(0.74, 0.12), const Offset(0.74, 0.88), '오른쪽 세로로!'),
      _line(const Offset(0.26, 0.5), const Offset(0.74, 0.5), '가운데 가로로!'),
    ]),
    _letter('I', '아이', '위에서 아래로 한 번에!', <TraceStroke>[
      _line(const Offset(0.5, 0.12), const Offset(0.5, 0.88), '곧게 아래로!'),
    ]),
    _letter('J', '제이', '아래로 내려가 왼쪽으로 둥글게!', <TraceStroke>[
      StrokeBuilder.beziers(
        const Offset(0.66, 0.12),
        const <CubicCommand>[
          CubicCommand(Offset(0.68, 0.5), Offset(0.7, 0.72), Offset(0.52, 0.79)),
          CubicCommand(Offset(0.38, 0.84), Offset(0.3, 0.74), Offset(0.28, 0.64)),
        ],
        hint: '아래로 갔다가 왼쪽으로!',
      ),
    ]),
    _letter('K', '케이', '세로획 다음 두 비스듬한 선!', <TraceStroke>[
      _line(const Offset(0.3, 0.12), const Offset(0.3, 0.88), '곧게 아래로!'),
      _line(const Offset(0.78, 0.12), const Offset(0.3, 0.52), '가운데로 비스듬히!'),
      _line(const Offset(0.3, 0.52), const Offset(0.8, 0.88), '아래로 비스듬히!'),
    ]),
    _letter('L', '엘', '아래로 갔다가 오른쪽으로!', <TraceStroke>[
      StrokeBuilder.polyline(
        const <Offset>[
          Offset(0.3, 0.12),
          Offset(0.3, 0.88),
          Offset(0.78, 0.88),
        ],
        radius: 0.02,
        hint: '아래로 갔다가 오른쪽으로!',
      ),
    ]),
    _letter('M', '엠', '왼쪽 세로로 내려간 뒤 산을 두 번 넘어요!', <TraceStroke>[
      _line(const Offset(0.18, 0.12), const Offset(0.18, 0.88), '왼쪽 세로로 아래로!'),
      StrokeBuilder.polyline(
        const <Offset>[
          Offset(0.18, 0.12),
          Offset(0.5, 0.52),
          Offset(0.82, 0.12),
          Offset(0.82, 0.88),
        ],
        radius: 0.02,
        hint: '비스듬히 내려가 다시 올라가 오른쪽 세로로!',
      ),
    ]),
    _letter('N', '엔', '왼쪽 세로, 비스듬한 선, 오른쪽 세로!', <TraceStroke>[
      _line(const Offset(0.24, 0.12), const Offset(0.24, 0.88), '왼쪽 세로로 아래로!'),
      _line(const Offset(0.24, 0.12), const Offset(0.76, 0.88), '비스듬히 오른쪽 아래로!'),
      _line(const Offset(0.76, 0.12), const Offset(0.76, 0.88), '오른쪽 세로로 아래로!'),
    ]),
    _letter('O', '오', '동그라미를 한 번에 빙글!', <TraceStroke>[
      StrokeBuilder.ellipse(
        const Offset(0.5, 0.5),
        0.33,
        0.38,
        hint: '동그라미를 빙글!',
      ),
    ]),
    _letter('P', '피', '세로획 다음 위쪽 동그라미!', <TraceStroke>[
      _line(const Offset(0.3, 0.12), const Offset(0.3, 0.88), '곧게 아래로!'),
      StrokeBuilder.beziers(
        const Offset(0.3, 0.12),
        const <CubicCommand>[
          CubicCommand(Offset(0.62, 0.12), Offset(0.76, 0.22), Offset(0.76, 0.34)),
          CubicCommand(Offset(0.76, 0.46), Offset(0.62, 0.56), Offset(0.3, 0.56)),
        ],
        hint: '동그랗게 감아요!',
      ),
    ]),
    _letter('Q', '큐', '동그라미 다음 짧은 꼬리!', <TraceStroke>[
      StrokeBuilder.ellipse(
        const Offset(0.5, 0.47),
        0.32,
        0.35,
        hint: '동그라미를 빙글!',
      ),
      _line(const Offset(0.61, 0.71), const Offset(0.84, 0.94), '오른쪽 아래로 꼬리!'),
    ]),
    _letter('R', '알', '세로획, 동그라미, 그다음 다리!', <TraceStroke>[
      _line(const Offset(0.3, 0.12), const Offset(0.3, 0.88), '곧게 아래로!'),
      StrokeBuilder.beziers(
        const Offset(0.3, 0.12),
        const <CubicCommand>[
          CubicCommand(Offset(0.62, 0.12), Offset(0.75, 0.22), Offset(0.75, 0.33)),
          CubicCommand(Offset(0.75, 0.45), Offset(0.62, 0.55), Offset(0.3, 0.55)),
        ],
        hint: '동그랗게 감아요!',
      ),
      _line(const Offset(0.3, 0.55), const Offset(0.78, 0.88), '오른쪽 아래로 다리!'),
    ]),
    _letter('S', '에스', '위에서 아래로 S자로 빙글!', <TraceStroke>[
      StrokeBuilder.beziers(
        const Offset(0.74, 0.2),
        const <CubicCommand>[
          CubicCommand(Offset(0.66, 0.11), Offset(0.3, 0.12), Offset(0.28, 0.32)),
          CubicCommand(Offset(0.27, 0.47), Offset(0.66, 0.48), Offset(0.7, 0.65)),
          CubicCommand(Offset(0.73, 0.84), Offset(0.38, 0.9), Offset(0.26, 0.79)),
        ],
        hint: 'S자로 한 번에!',
      ),
    ]),
    _letter('T', '티', '위 가로 다음 세로!', <TraceStroke>[
      _line(const Offset(0.2, 0.12), const Offset(0.8, 0.12), '위 가로로!'),
      _line(const Offset(0.5, 0.12), const Offset(0.5, 0.88), '가운데 세로로!'),
    ]),
    _letter('U', '유', '아래로 내려가 둥글게 돌아 올라와요!', <TraceStroke>[
      StrokeBuilder.beziers(
        const Offset(0.26, 0.12),
        const <CubicCommand>[
          CubicCommand(Offset(0.26, 0.78), Offset(0.38, 0.88), Offset(0.5, 0.88)),
          CubicCommand(Offset(0.62, 0.88), Offset(0.74, 0.78), Offset(0.74, 0.58)),
        ],
        hint: '아래로 갔다가 올라와요!',
        then: const <PathCommand>[LineCommand(Offset(0.74, 0.12))],
      ),
    ]),
    _letter('V', '브이', '위에서 아래로 뾰족하게!', <TraceStroke>[
      StrokeBuilder.polyline(
        const <Offset>[Offset(0.2, 0.12), Offset(0.5, 0.88), Offset(0.8, 0.12)],
        radius: 0.02,
        hint: '아래로 뾰족하게!',
      ),
    ]),
    _letter('W', '더블유', '지그재그로 두 번 내려가요!', <TraceStroke>[
      StrokeBuilder.polyline(
        const <Offset>[
          Offset(0.12, 0.12),
          Offset(0.3, 0.88),
          Offset(0.5, 0.42),
          Offset(0.7, 0.88),
          Offset(0.88, 0.12),
        ],
        radius: 0.02,
        hint: '지그재그로!',
      ),
    ]),
    _letter('X', '엑스', '두 비스듬한 선을 엇갈리게!', <TraceStroke>[
      _line(const Offset(0.22, 0.12), const Offset(0.78, 0.88), '오른쪽 아래로!'),
      _line(const Offset(0.78, 0.12), const Offset(0.22, 0.88), '왼쪽 아래로!'),
    ]),
    _letter('Y', '와이', '위에서 가운데로, 다시 아래로!', <TraceStroke>[
      _line(const Offset(0.26, 0.12), const Offset(0.5, 0.5), '가운데로!'),
      StrokeBuilder.polyline(
        const <Offset>[Offset(0.74, 0.12), Offset(0.5, 0.5), Offset(0.5, 0.88)],
        radius: 0.02,
        hint: '가운데로 와서 아래로!',
      ),
    ]),
    _letter('Z', '제트', '위 가로, 비스듬한 선, 아래 가로!', <TraceStroke>[
      StrokeBuilder.polyline(
        const <Offset>[
          Offset(0.24, 0.12),
          Offset(0.76, 0.12),
          Offset(0.24, 0.88),
          Offset(0.76, 0.88),
        ],
        radius: 0.02,
        hint: '가로, 비스듬히, 가로!',
      ),
    ]),
  ];

  static GlyphDefinition? byId(String id) {
    for (final letter in letters) {
      if (letter.id == id) return letter;
    }
    return null;
  }

  static TraceStroke _line(Offset from, Offset to, String hint) =>
      StrokeBuilder.polyline(<Offset>[from, to], hint: hint);

  /// 알파벳 한 글자. 화면 이름은 한국어 읽기(에이), 소리는 영어 그대로(A).
  static GlyphDefinition _letter(
    String symbol,
    String koreanName,
    String tip,
    List<TraceStroke> strokes,
  ) {
    return GlyphDefinition(
      id: 'en_${symbol.toLowerCase()}',
      symbol: symbol,
      name: koreanName,
      category: GlyphCategory.alphabet,
      strokes: strokes,
      tip: tip,
      speakAs: symbol,
      language: GlyphDefinition.englishLanguage,
    );
  }
}
