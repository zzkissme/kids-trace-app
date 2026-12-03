import 'dart:math' as math;
import 'dart:ui';

import '../models/glyph.dart';
import 'stroke_builders.dart';

/// 기본 도형 네 가지의 획순.
///
/// 네모는 윗변 → 오른변 → 아랫변 → 왼변 순서로 시계 방향으로 긋고,
/// 세모는 꼭짓점에서 시작해 왼쪽 아래 → 오른쪽 아래 → 제자리로 돌아온다.
/// 별은 꼭짓점 열 개를 한 번에 이어 긋는다.
class ShapeData {
  ShapeData._();

  static final List<GlyphDefinition> shapes = <GlyphDefinition>[
    _shape(
      'sh_circle',
      '○',
      '동그라미',
      '위에서 시작해 동그랗게!',
      <TraceStroke>[
        StrokeBuilder.ellipse(
          const Offset(0.5, 0.5),
          0.34,
          0.36,
          hint: '동그라미를 빙글!',
        ),
      ],
    ),
    _shape(
      'sh_triangle',
      '△',
      '세모',
      '꼭짓점에서 왼쪽 아래로, 오른쪽으로, 다시 위로!',
      <TraceStroke>[
        StrokeBuilder.polyline(
          const <Offset>[
            Offset(0.5, 0.12),
            Offset(0.14, 0.88),
            Offset(0.86, 0.88),
            Offset(0.5, 0.12),
          ],
          radius: 0.02,
          hint: '왼쪽 아래로, 오른쪽으로, 다시 위로!',
        ),
      ],
    ),
    _shape(
      'sh_square',
      '□',
      '네모',
      '위 가로부터 시계 방향으로 네 변!',
      <TraceStroke>[
        StrokeBuilder.polyline(
          const <Offset>[Offset(0.2, 0.18), Offset(0.8, 0.18)],
          hint: '위 가로로!',
        ),
        StrokeBuilder.polyline(
          const <Offset>[Offset(0.8, 0.18), Offset(0.8, 0.82)],
          hint: '오른쪽 세로로!',
        ),
        StrokeBuilder.polyline(
          const <Offset>[Offset(0.8, 0.82), Offset(0.2, 0.82)],
          hint: '아래 가로, 오른쪽에서 왼쪽으로!',
        ),
        StrokeBuilder.polyline(
          const <Offset>[Offset(0.2, 0.82), Offset(0.2, 0.18)],
          hint: '왼쪽 세로, 아래에서 위로!',
        ),
      ],
    ),
    _shape(
      'sh_star',
      '☆',
      '별',
      '꼭짓점 열 개를 한 번에 이어요!',
      <TraceStroke>[_starStroke()],
    ),
  ];

  static GlyphDefinition? byId(String id) {
    for (final shape in shapes) {
      if (shape.id == id) return shape;
    }
    return null;
  }

  /// 꼭짓점 열 개를 이어 긋는 별.
  static TraceStroke _starStroke() {
    const center = Offset(0.5, 0.53);
    const outer = 0.4;
    const inner = 0.17;
    final points = <Offset>[
      for (var i = 0; i < 10; i++)
        () {
          final angle = (-90 + 36 * i) * math.pi / 180;
          final radius = i.isEven ? outer : inner;
          return Offset(
            center.dx + radius * math.cos(angle),
            center.dy + radius * math.sin(angle),
          );
        }(),
    ];
    return StrokeBuilder.polyline(
      <Offset>[...points, points.first],
      radius: 0.015,
      hint: '꼭짓점을 따라 한 번에!',
    );
  }

  static GlyphDefinition _shape(
    String id,
    String symbol,
    String name,
    String tip,
    List<TraceStroke> strokes,
  ) {
    return GlyphDefinition(
      id: id,
      symbol: symbol,
      name: name,
      category: GlyphCategory.shape,
      strokes: strokes,
      tip: tip,
    );
  }
}
